import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:sensors_plus/sensors_plus.dart';

class ListenNearbyScreen extends StatefulWidget {
  const ListenNearbyScreen({super.key});

  @override
  State<ListenNearbyScreen> createState() => _ListenNearbyScreenState();
}

class _ListenNearbyScreenState extends State<ListenNearbyScreen> {
  final MapController _mapController = MapController();
  final FlutterTts _flutterTts = FlutterTts();

  LatLng _currentLatLng = LatLng(41.015137, 28.979530); // İstanbul varsayılan
  double _currentZoom = 15.0;

  LatLng? _selectedLatLng;

  StreamSubscription<Position>? _positionStream;
  StreamSubscription<BarometerEvent>? _barometerSubscription;

  List<LatLng> _sidewalkPoints = [];
  bool _sidewalkAlertGiven = false;

  final Distance _distance = Distance();

  final Map<String, int> categoryIds = {
    "Tarihî Yerler": 220, // historic (grup)
    "Müzeler": 134, // museum
    "Parklar": 280, // park
    "Kütüphaneler": 133, // library
    "Restoranlar": 570,
    "Kafeler": 435, // cafe
    "Alışveriş Merkezleri": 492, // mall (tahmini)
    "Hastaneler": 206, // hospital
    "Okullar": 156, // school
    "Camiler": 135, // place_of_worship
    "Sinema Salonları": 299, // cinema
    "Oteller": 108, // hotel
    "Toplu Taşıma Durakları": 587,
    "Spor Salonları": 271, // fitness_centre
    "Sanat Galerileri": 132, // gallery
    "Anıtlar": 240, // monument
    "Bahçeler": 272, // garden
    "Barlar": 561,
    "Gece Kulüpleri": 303, // nightclub
    "ATM'ler": 191, // atm
    "Polis Karakolları": 369, // police
    "Elektronik Mağazalar": 459,
    "Kitapçılar": 430,
    "Çocuk Oyun Alanları": 283, // playground
    "Bisiklet Kiralama Noktaları": 584,
    "İnternet Kafeler": 169, // internet_cafe
  };

  String? _selectedCategory;
  List<String> _lastAnnouncedPlaces = [];

  final String _orsApiKey =
      "eyJvcmciOiI1YjNjZTM1OTc4NTExMTAwMDFjZjYyNDgiLCJpZCI6ImM5MGRlYTdlZGYxMTRjNmU4YjE0NDliODgxMjdmNWYyIiwiaCI6Im11cm11cjY0In0=";

  @override
  void initState() {
    super.initState();
    _determinePositionAndStartListening();
    _startListeningBarometer();
    _loadSidewalkData();
    Timer.periodic(const Duration(seconds: 30), (_) {
      _fetchAndAnnounceNearbyPlaces();
    });
  }

  Future<void> _determinePositionAndStartListening() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      await _flutterTts.speak("Lütfen konum servislerini açın.");
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        await _flutterTts.speak("Konum izni verilmedi.");
        return;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      await _flutterTts.speak("Konum izni kalıcı olarak reddedildi.");
      return;
    }

    Position position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    _currentLatLng = LatLng(position.latitude, position.longitude);
    _mapController.move(_currentLatLng, _currentZoom);

    if (!mounted) return;
    setState(() {});

    _positionStream =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 10,
          ),
        ).listen((Position pos) {
          _currentLatLng = LatLng(pos.latitude, pos.longitude);
          _mapController.move(_currentLatLng, _currentZoom);
          _fetchAndAnnounceNearbyPlaces();
          _checkSidewalkProximity();
        });

    await _flutterTts.speak(
      "Konum dinleniyor. Çevrenizdeki yerleri dinleyebilirsiniz.",
    );
  }

  void _startListeningBarometer() {
    // Şimdilik boş. İleride barometre ekleyebilirsin.
  }

  Future<void> _fetchAndAnnounceNearbyPlaces() async {
    try {
      // Seçili kategori varsa ID al, yoksa null
      final int? categoryId = _selectedCategory != null
          ? categoryIds[_selectedCategory!]
          : null;

      final url = Uri.parse("https://api.openrouteservice.org/pois");

      // API body
      final Map<String, dynamic> body = {
        "request": "pois",
        "geometry": {
          "geojson": {
            "type": "Point",
            "coordinates": [_currentLatLng.longitude, _currentLatLng.latitude],
          },
          "buffer": 1000,
        },
        "limit": 20,
        // Sadece kategori seçildiyse filtre ekle
        if (categoryId != null)
          "filters": {
            "category_ids": [categoryId],
          },
      };

      final response = await http.post(
        url,
        headers: {
          "Authorization": _orsApiKey,
          "Content-Type": "application/json",
        },
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final features = data["features"] as List<dynamic>;

        if (features.isEmpty) {
          await _flutterTts.speak("Yakında herhangi bir yer bulunamadı.");
          return;
        }

        // Tüm yerlerin isimlerini al
        List<String> placeNames = features.map((f) {
          final props = f["properties"] ?? {};
          final osmTags = props["osm_tags"] ?? {};

          String? name =
              props["name:tr"] ??
              props["name"] ??
              props["name:en"] ??
              osmTags["name:tr"] ??
              osmTags["name"] ??
              osmTags["name:en"];

          String? category =
              props["category"] ??
              osmTags["amenity"] ??
              osmTags["shop"] ??
              osmTags["tourism"];

          if (name != null && name.isNotEmpty) {
            return name;
          } else if (category != null && category.isNotEmpty) {
            return category;
          } else {
            return "İsimsiz Yer";
          }
        }).toList();

        // Daha önce okunmamış yerleri seç
        final newPlaces = placeNames
            .where((p) => !_lastAnnouncedPlaces.contains(p))
            .toList();

        if (newPlaces.isNotEmpty) {
          // Her zaman tüm yeni yerleri TTS ile oku
          _lastAnnouncedPlaces = placeNames;
          final message = newPlaces.join(", ");
          final prefix = _selectedCategory == null
              ? "Yakınlarda şu yerler var: "
              : "Yakınlarda $_selectedCategory kategorisinde şu yerler var: ";
          await _flutterTts.speak(prefix + message);
        }
      } else {
        await _flutterTts.speak(
          "Yerler alınamadı, hata kodu ${response.statusCode}",
        );
      }
    } catch (e) {
      await _flutterTts.speak("Bir hata oluştu");
      print("Hata: $e");
    }
  }

  Future<void> _loadSidewalkData() async {
    try {
      final sidewalks = await fetchSidewalksFromOSM(_currentLatLng);
      setState(() {
        _sidewalkPoints = sidewalks;
      });
    } catch (e) {
      print("Kaldırım verisi alınamadı: $e");
    }
  }

  Future<void> _checkSidewalkProximity() async {
    if (_sidewalkPoints.isEmpty) return;

    double minDistance = double.infinity;

    for (final point in _sidewalkPoints) {
      final dist = _distance(_currentLatLng, point);
      if (dist < minDistance) minDistance = dist;
    }

    if (minDistance > 15.0 && !_sidewalkAlertGiven) {
      _sidewalkAlertGiven = true;
      _flutterTts.speak("Kaldırımdan çıktınız. Lütfen dikkatli olun.");
    } else if (minDistance <= 15.0 && _sidewalkAlertGiven) {
      _sidewalkAlertGiven = false;
    }
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    _barometerSubscription?.cancel();
    _flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        // Eğer başka bir ekrandan geldiyse, bir önceki ekrana dön
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
        return false; // otomatik kapanmayı engelle
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Çevredeki Yapıları Dinle"),
          backgroundColor: Colors.teal,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
            },
          ),
        ),
        body: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _currentLatLng,
                initialZoom: _currentZoom,
                onTap: (tapPosition, latlng) {},
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://api.maptiler.com/maps/streets/{z}/{x}/{y}.png?key=JoJAz3Oll7C47AdsAvRN',
                  userAgentPackageName: 'com.example.app',
                ),

                MarkerLayer(
                  markers: [
                    Marker(
                      point: _currentLatLng,
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.location_pin,
                        color: Colors.red,
                        size: 40,
                      ),
                    ),
                    if (_selectedLatLng != null)
                      Marker(
                        point: _selectedLatLng!,
                        width: 40,
                        height: 40,
                        child: const Icon(
                          Icons.location_pin,
                          color: Colors.red,
                          size: 40,
                        ),
                      ),
                  ],
                ),
              ],
            ),
            Positioned(
              top: 10,
              left: 10,
              right: 10,
              child: Card(
                color: Colors.white70,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      const Text(
                        "Kategori: ",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Expanded(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          hint: const Text("Kategori seçin"),
                          value: _selectedCategory,
                          items: categoryIds.keys
                              .map(
                                (cat) => DropdownMenuItem<String>(
                                  value: cat,
                                  child: Text(cat),
                                ),
                              )
                              .toList(),
                          onChanged: (val) async {
                            if (!mounted) return;
                            setState(() {
                              _selectedCategory = val;
                              _lastAnnouncedPlaces = [];
                            });
                            await _fetchAndAnnounceNearbyPlaces();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 80,
              right: 10,
              child: Column(
                children: [
                  FloatingActionButton(
                    heroTag: "zoomIn",
                    mini: true,
                    onPressed: () {
                      if (!mounted) return;
                      setState(() {
                        _currentZoom = (_currentZoom + 1).clamp(3, 18);
                        _mapController.move(_currentLatLng, _currentZoom);
                      });
                    },
                    child: const Icon(Icons.add),
                  ),
                  const SizedBox(height: 8),
                  FloatingActionButton(
                    heroTag: "zoomOut",
                    mini: true,
                    onPressed: () {
                      if (!mounted) return;
                      setState(() {
                        _currentZoom = (_currentZoom - 1).clamp(3, 18);
                        _mapController.move(_currentLatLng, _currentZoom);
                      });
                    },
                    child: const Icon(Icons.remove),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<List<LatLng>> fetchSidewalksFromOSM(
  LatLng center, {
  double radius = 300,
}) async {
  final overpassUrl = Uri.parse("https://overpass-api.de/api/interpreter");

  final query =
      """
  [out:json];
  (
    way["footway"="sidewalk"](around:$radius, ${center.latitude}, ${center.longitude});
  );
  out geom;
  """;

  final response = await http.post(
    overpassUrl,
    headers: {'Content-Type': 'application/x-www-form-urlencoded'},
    body: {"data": query},
  );

  if (response.statusCode == 200) {
    final data = jsonDecode(response.body);
    final elements = data['elements'] as List;

    List<LatLng> sidewalkPoints = [];

    for (var el in elements) {
      if (el['geometry'] != null) {
        for (var point in el['geometry']) {
          sidewalkPoints.add(
            LatLng(point['lat'].toDouble(), point['lon'].toDouble()),
          );
        }
      }
    }

    return sidewalkPoints;
  } else {
    throw Exception('Overpass API hatası: ${response.statusCode}');
  }
}

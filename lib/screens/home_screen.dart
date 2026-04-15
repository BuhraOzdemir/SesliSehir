// ignore_for_file: use_build_context_synchronously
import 'dart:convert';
import 'dart:async';
import 'dart:math' as Math;
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:sesli_sehir/services/favorites_service.dart';

import '../services/tts_service.dart';
import '../models/place.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';

import 'package:url_launcher/url_launcher.dart';

class LocationService {
  static Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  static Future<bool> checkAndRequestPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  static Future<Position?> getCurrentLocation() async {
    try {
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
    } catch (e) {
      print("Konum alınamadı: $e");
      return null;
    }
  }

  static Future<String?> getPlaceNameFromLatLng(double lat, double lng) async {
    final url = Uri.parse(
      'https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=$lat&lon=$lng',
    );

    try {
      final response = await http.get(
        url,
        headers: {'User-Agent': 'SesliSehirApp/1.0 (your_email@example.com)'},
      ); // User-Agent eklemek önemli, yoksa API reddedebilir

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // "display_name" alanı genelde tam adres içerir
        return data['display_name'] as String?;
      } else {
        print("Reverse geocoding başarısız: ${response.statusCode}");
        return null;
      }
    } catch (e) {
      print("Reverse geocoding hatası: $e");
      return null;
    }
  }
}

class HomeScreen extends StatefulWidget {
  final List<Place> favoritePlaces;
  final Function(Place) onToggleFavorite;
  final Place? selectedPlace;
  final Function(Place?) onSelectPlace;

  const HomeScreen({
    super.key,
    required this.favoritePlaces,
    required this.onToggleFavorite,
    this.selectedPlace,
    required this.onSelectPlace,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final MapController _mapController = MapController();
  StreamSubscription<Position>? _positionStreamSubscription;

  late LatLng _currentLatLng;
  double _currentZoom = 16.0;
  double _remainingDistance = 0.0;
  String _konumBilgisi = "Bulunduğunuz konum";
  String _varisBilgisi = "";
  bool _isFavorite = false;
  String userId = FirebaseAuth.instance.currentUser?.uid ?? '';
  late FavoritesService _favoritesService;

  LatLng? _selectedLatLng;
  List<LatLng> _routePoints = [];
  List<LatLng> _sidewalkPoints = [];
  bool _sidewalkAlertGiven = false;
  List<Place> _favoritePlaces = [];

  SpeechToText _speechToText = SpeechToText();
  bool _speechEnabled = false;
  String _lastWords = '';

  final String _apiKey =
      "eyJvcmciOiI1YjNjZTM1OTc4NTExMTAwMDFjZjYyNDgiLCJpZCI6ImM5MGRlYTdlZGYxMTRjNmU4YjE0NDliODgxMjdmNWYyIiwiaCI6Im11cm11cjY0In0=";

  final Distance _distance = Distance();

  @override
  void initState() {
    super.initState();
    _initSpeech();

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      userId = currentUser.uid;
      _favoritesService = FavoritesService(userId: userId);

      // Favorileri dinle
      _favoritesService.favoritesStream().listen((favList) {
        if (mounted) {
          setState(() {
            _favoritePlaces = favList;
            _updateIsFavorite(); // Bu satır favori durumu günceller
          });
        }
      });
    } else {
      print("Kullanıcı giriş yapmamış!");
    }

    _currentLatLng = LatLng(41.015137, 28.979530);
    _initLocationAndSelected();
  }

  /// Bu, uygulama başına yalnızca bir kez gerçekleşmelidir
  void _initSpeech() async {
    _speechEnabled = await _speechToText.initialize();
    setState(() {});
  }

  /// Each time to start a speech recognition session
  void _startListening() async {
    await _speechToText.listen(onResult: _onSpeechResult);
    setState(() {});
  }

  /// Manually stop the active speech recognition session
  /// Note that there are also timeouts that each platform enforces
  /// and the SpeechToText plugin supports setting timeouts on the
  /// listen method.
  void _stopListening() async {
    await _speechToText.stop();
    setState(() {});
  }

  /// Bu, SpeechToText eklentisinin platform tanınan kelimeleri döndürdüğünde çağırdığı geri aramadır.
  void _onSpeechResult(SpeechRecognitionResult result) async {
    setState(() {
      _lastWords = result.recognizedWords;
    });

    if (result.finalResult) {
      LatLng? destination = await _getCoordinatesFromAddress(_lastWords);
      if (destination != null) {
        _getRouteAndDraw(destination);
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Adres bulunamadı')));
      }
    }
  }

  void _updateIsFavorite() {
    if (widget.selectedPlace == null) {
      _isFavorite = false;
      return;
    }

    final sel = widget.selectedPlace!;
    _isFavorite = _favoritePlaces.any((p) => p.equalsByCoordinates(sel));
  }

  //seçilen konumun favorilerde olup olmadığını kontrol edip _isFavorite değerini günceller.
  Future<void> _initLocationAndSelected() async {
    await _getCurrentLocation();

    if (widget.selectedPlace != null) {
      final sel = widget.selectedPlace!;
      setState(() {
        _selectedLatLng = LatLng(sel.latitude, sel.longitude);
        _varisBilgisi = sel.name;
        _isFavorite = _favoritePlaces.any((p) => p.equalsByCoordinates(sel));
      });

      _mapController.move(_selectedLatLng!, _currentZoom);
      await _getAddressAndSpeak(_selectedLatLng!);
      await _getRouteAndDraw(_selectedLatLng!);
    }

    _positionStreamSubscription =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 10,
          ),
        ).listen((Position position) async {
          _checkUpcomingTurn();
          final latLng = LatLng(position.latitude, position.longitude);

          if (!mounted) return;

          setState(() {
            _currentLatLng = latLng;
          });

          try {
            _mapController.move(latLng, _currentZoom);

            if (_selectedLatLng != null) {
              await _getRouteAndDraw(_selectedLatLng!);
            }

            await _checkSidewalkProximity(); // Kaldırımdan çıkma kontrolü
          } catch (e) {
            print("❌ Harita hareket ettirilemedi: $e");
          }
        });

    await _loadSidewalkData();
    await _checkSidewalkProximity(); // Başlangıçta kontrol
  }

  // widget’ın dışarıdan aldığı selectedPlace değiştiğinde çalışır. Böylece yıldız durumu güncel tutulur.
  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedPlace != oldWidget.selectedPlace) {
      setState(() {
        if (widget.selectedPlace != null) {
          _selectedLatLng = LatLng(
            widget.selectedPlace!.latitude,
            widget.selectedPlace!.longitude,
          );
          _varisBilgisi = widget.selectedPlace!.name;
        } else {
          _selectedLatLng = null;
          _varisBilgisi = '';
        }
        _updateIsFavorite(); // Favori durumu güncellenir
      });
    }
  }

  Future<void> _checkSidewalkProximity() async {
    if (_sidewalkPoints.isEmpty) {
      // Kaldırım verisi yok, sensör bazlı uyarı yok
      return;
    }

    double minDistance = double.infinity;

    for (final point in _sidewalkPoints) {
      final dist = _distance(_currentLatLng, point);
      if (dist < minDistance) {
        minDistance = dist;
      }
    }

    if (minDistance > 15.0 && !_sidewalkAlertGiven) {
      _sidewalkAlertGiven = true;
      TTSService.speak("Kaldırımdan çıktınız. Lütfen dikkatli olun.");
    } else if (minDistance <= 15.0 && _sidewalkAlertGiven) {
      _sidewalkAlertGiven = false;
    }
  }

  bool _checkIfOffRoute(LatLng userLocation, List<LatLng> route) {
    const double maxAllowedDistanceMeters = 20.0;

    double minDistance = double.infinity;
    for (final point in route) {
      final double dist = _distance(userLocation, point);
      if (dist < minDistance) {
        minDistance = dist;
      }
    }

    return minDistance > maxAllowedDistanceMeters;
  }

  Future<void> _getCurrentLocation() async {
    final serviceEnabled = await LocationService.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() {
        _konumBilgisi = "Lütfen konum servislerini açın.";
      });
      TTSService.speak("Lütfen konum servislerini açın.");
      return;
    }

    final hasPermission = await LocationService.checkAndRequestPermission();
    if (!hasPermission) {
      setState(() {
        _konumBilgisi = "Konum izni verilmedi.";
      });
      TTSService.speak("Konum izni verilmedi.");
      return;
    }

    final position = await LocationService.getCurrentLocation();
    if (position != null) {
      final latLng = LatLng(position.latitude, position.longitude);

      final placeName = await LocationService.getPlaceNameFromLatLng(
        position.latitude,
        position.longitude,
      );

      if (!mounted) return;

      setState(() {
        _currentLatLng = latLng;
        _konumBilgisi = placeName ?? "Bulunduğunuz konum";
      });

      _mapController.move(latLng, _currentZoom);
      TTSService.speak("Konum alındı.");
    } else {
      setState(() {
        _konumBilgisi = "Konum alınamadı.";
      });
      TTSService.speak("Konum alınamadı.");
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

  Future<void> _getAddressAndSpeak(LatLng point) async {
    final placeName = await LocationService.getPlaceNameFromLatLng(
      point.latitude,
      point.longitude,
    );

    if (!mounted) return;
    setState(() {
      _varisBilgisi = placeName ?? "Bilinmeyen konum";
    });

    if (placeName != null && placeName.isNotEmpty) {
      TTSService.speak("Varış noktası: $placeName");
    } else {
      TTSService.speak("Adres bilgisi alınamadı.");
    }
  }

  void _toggleFavorite() async {
    if (_selectedLatLng == null) return;

    final place = Place(
      name: _varisBilgisi.isNotEmpty ? _varisBilgisi : "Bilinmeyen Konum",
      latitude: _selectedLatLng!.latitude,
      longitude: _selectedLatLng!.longitude,
    );

    final isFavorite = _favoritePlaces.any((p) => p.equalsByCoordinates(place));

    if (isFavorite) {
      await _favoritesService.removeFavorite(place);
      setState(() {
        _isFavorite = false;
        _favoritePlaces.removeWhere((p) => p.equalsByCoordinates(place));
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Favorilerden çıkarıldı.")));
    } else {
      await _favoritesService.addFavorite(place);
      setState(() {
        _isFavorite = true;
        _favoritePlaces.add(place);
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Favorilere eklendi.")));
    }
  }

  double _bearing(LatLng start, LatLng end) {
    final double startLat = start.latitudeInRad;
    final double startLng = start.longitudeInRad;
    final double endLat = end.latitudeInRad;
    final double endLng = end.longitudeInRad;

    final double y = sin(endLng - startLng) * cos(endLat);
    final double x =
        cos(startLat) * sin(endLat) -
        sin(startLat) * cos(endLat) * cos(endLng - startLng);
    final double brng = atan2(y, x);
    return (brng * 180 / pi + 360) % 360;
  }

  void _checkUpcomingTurn() async {
    if (_routePoints.length < 3) return;

    // En yakın rota noktasını bul
    int nearestIndex = 0;
    double minDist = double.infinity;
    final Distance distance = Distance();

    for (int i = 0; i < _routePoints.length; i++) {
      final dist = distance(_currentLatLng, _routePoints[i]);
      if (dist < minDist) {
        minDist = dist;
        nearestIndex = i;
      }
    }

    // İki sonraki noktaya bakarak dönüş yönünü hesapla
    if (nearestIndex + 2 < _routePoints.length) {
      final a = _routePoints[nearestIndex];
      final b = _routePoints[nearestIndex + 1];
      final c = _routePoints[nearestIndex + 2];

      final angle1 = _bearing(a, b);
      final angle2 = _bearing(b, c);
      final diff = (angle2 - angle1 + 360) % 360;

      final turnType = diff < 45 || diff > 315
          ? null
          : diff < 135
          ? "sağa dön"
          : diff > 225
          ? "sola dön"
          : "geri dön";

      final distToNextTurn = distance(_currentLatLng, b);

      if (turnType != null && distToNextTurn < 100) {
        TTSService.speak("100 metre sonra $turnType");
      }
    }
  }

  Future<void> _getRouteAndDraw(LatLng destination) async {
    try {
      final route = await fetchRoute(
        start: _currentLatLng,
        end: destination,
        apiKey: _apiKey,
      );
      setState(() {
        _routePoints = route;
        _remainingDistance = _calculateDistance(_routePoints);
      });

      if (_routePoints.isNotEmpty) {
        final latList = _routePoints.map((p) => p.latitude).toList();
        final lonList = _routePoints.map((p) => p.longitude).toList();
        final boundsCenter = LatLng(
          latList.reduce((a, b) => a + b) / latList.length,
          lonList.reduce((a, b) => a + b) / lonList.length,
        );
        _mapController.move(boundsCenter, _currentZoom);
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Rota alınırken hata: $e')));
    }
  }

  //Adresi koordinata çevirme fonksiyonu
  Future<LatLng?> _getCoordinatesFromAddress(String address) async {
    try {
      List<Location> locations = await locationFromAddress(address);
      if (locations.isNotEmpty) {
        final loc = locations.first;
        return LatLng(loc.latitude, loc.longitude);
      }
    } catch (e) {
      print("Adres koordinata çevrilemedi: $e");
    }
    return null;
  }

  double _calculateDistance(List<LatLng> points) {
    double total = 0.0;
    for (int i = 0; i < points.length - 1; i++) {
      total += _distance(points[i], points[i + 1]);
    }
    return total;
  }

  @override
  void dispose() {
    _positionStreamSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.pop(context); // Önceki ekrana dön
        return false; // otomatik kapanmayı engelle
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Sesli Şehir"),
          backgroundColor: Colors.teal,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              Navigator.pop(context); // Seçim ekranına geri döner
            },
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _currentLatLng,
                      initialZoom: _currentZoom,
                      onPositionChanged: (position, hasGesture) {
                        // Eğer kullanıcı haritayı kaydırdıysa sadece zoom'u güncelle
                        if (hasGesture) {
                          setState(() {
                            _currentZoom = position.zoom!;
                          });
                        }
                      },
                      onTap: (tapPosition, latlng) async {
                        setState(() {
                          _selectedLatLng = latlng;
                          _isFavorite = _favoritePlaces.any(
                            (p) =>
                                (p.latitude - latlng.latitude).abs() <
                                    0.000001 &&
                                (p.longitude - latlng.longitude).abs() <
                                    0.000001,
                          );
                        });

                        await _getAddressAndSpeak(latlng);

                        widget.onSelectPlace(
                          Place(
                            name: _varisBilgisi.isNotEmpty
                                ? _varisBilgisi
                                : "Bilinmeyen Konum",
                            latitude: latlng.latitude,
                            longitude: latlng.longitude,
                          ),
                        );
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.sesli_sehir',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point:
                                _currentLatLng, // marker her zaman güncel konum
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
                                Icons.flag,
                                color: Colors.green,
                                size: 40,
                              ),
                            ),
                        ],
                      ),
                      if (_routePoints.isNotEmpty)
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: _routePoints,
                              color: Colors.red,
                              strokeWidth: 4.0,
                            ),
                          ],
                        ),
                    ],
                  ),

                  // Algılanan metin kutusu
                  Positioned(
                    top: 20,
                    left: 20,
                    right: 20,
                    child: Card(
                      color: Colors.white,
                      elevation: 6,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          "Algılanan metin: ${_lastWords ?? "Henüz bir şey algılanmadı"}",
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Senin mevcut zoom butonların
                  Positioned(
                    top: 90,
                    right: 10,
                    child: Column(
                      children: [
                        FloatingActionButton(
                          heroTag: 'zoomIn',
                          mini: true,
                          child: const Icon(Icons.add),
                          onPressed: () {
                            setState(() {
                              _currentZoom += 1;
                            });
                            _mapController.move(_currentLatLng, _currentZoom);
                          },
                        ),
                        const SizedBox(height: 10),
                        FloatingActionButton(
                          heroTag: 'zoomOut',
                          mini: true,
                          child: const Icon(Icons.remove),
                          onPressed: () {
                            setState(() {
                              _currentZoom -= 1;
                            });
                            _mapController.move(_currentLatLng, _currentZoom);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_selectedLatLng != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.directions_walk,
                          color: Colors.teal,
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          "Kalan mesafe:",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.teal.shade700,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          "${_remainingDistance.toStringAsFixed(0)} metre",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.teal.shade900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            "Başlangıç: $_konumBilgisi",
                            style: const TextStyle(fontWeight: FontWeight.w500),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Flexible(
                          child: Text(
                            "Varış: $_varisBilgisi",
                            style: const TextStyle(fontWeight: FontWeight.w500),
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            _isFavorite ? Icons.star : Icons.star_border,
                            color: Colors.amber,
                          ),
                          onPressed: _toggleFavorite,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.directions),
                        label: const Text("Yol Tarifi"),
                        onPressed: () {
                          if (_selectedLatLng != null) {
                            _getRouteAndDraw(_selectedLatLng!);
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal,
                          padding: const EdgeInsets.symmetric(
                            vertical: 14,
                            horizontal: 20,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: _speechToText.isNotListening
              ? _startListening
              : _stopListening,
          tooltip: 'Listen',
          child: Icon(_speechToText.isNotListening ? Icons.mic_off : Icons.mic),
        ),
      ),
    );
  }
}

// Rota sorgulama fonksiyonu
Future<List<LatLng>> fetchRoute({
  required LatLng start,
  required LatLng end,
  required String apiKey,
}) async {
  final url = Uri.parse(
    'https://api.openrouteservice.org/v2/directions/foot-walking/geojson',
  );

  final body = jsonEncode({
    "coordinates": [
      [start.longitude, start.latitude],
      [end.longitude, end.latitude],
    ],
  });

  final response = await http.post(
    url,
    headers: {
      'Authorization': 'Bearer $apiKey',
      'Content-Type': 'application/json',
    },
    body: body,
  );

  if (response.statusCode == 200) {
    final data = jsonDecode(response.body);
    final coords = data['features'][0]['geometry']['coordinates'] as List;
    return coords.map((c) => LatLng(c[1] as double, c[0] as double)).toList();
  } else {
    throw Exception('Rota alınamadı: ${response.statusCode}');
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

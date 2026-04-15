import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:latlong2/latlong.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class LocationService {
  // OpenStreetMap'ten adres adı alma
  static Future<String?> getPlaceNameFromLatLng(double lat, double lon) async {
    final url = Uri.parse(
      'https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lon',
    );

    final response = await http.get(
      url,
      headers: {
        'User-Agent': 'FlutterApp', // OSM Nominatim bunu zorunlu tutar
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['name'] ?? data['display_name'];
    } else {
      return null;
    }
  }

  // Konum servisinin açık olup olmadığını kontrol et
  static Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  // Konum izni var mı yok mu kontrol et ve gerekirse iste
  static Future<bool> checkAndRequestPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false; // İzin reddedildi
      }
    }
    if (permission == LocationPermission.deniedForever) {
      return false; // İzin kalıcı olarak reddedildi
    }

    return true; // İzin var
  }

  // Konum alma işlemi (izin ve servis kontrolü yapılmalı)
  static Future<Position?> getCurrentLocation() async {
    final serviceEnabled = await isLocationServiceEnabled();
    if (!serviceEnabled) return null; // Servis kapalıysa konum alınamaz

    final hasPermission = await checkAndRequestPermission();
    if (!hasPermission) return null; // İzin yoksa konum alınamaz

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  // LatLng'den adres bilgisi al
  static Future<Placemark?> getPlacemarkFromLatLng(LatLng latLng) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        latLng.latitude,
        latLng.longitude,
      );
      if (placemarks.isNotEmpty) {
        return placemarks[0];
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}

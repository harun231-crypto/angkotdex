import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LocationService {
  static List<Map<String, dynamic>> _lokasiVIP = [];

  // ─── PENYEDOT DATA FIREBASE (ANTI-CRASH) ───
  static Future<void> loadVIPLocationsFromFirebase() async {
    try {
      print("⏳ Menyedot data Lokasi VIP dari Firebase...");
      final snapshot = await FirebaseFirestore.instance.collection('lokasi_vip').get();
      
      // Kosongkan list dulu biar nggak ada data hantu (Ghost Cache) ganda
      _lokasiVIP.clear(); 

      for (var doc in snapshot.docs) {
        final data = doc.data();
        
        // Cek aman apakah kordinat benar-benar ada dan formatnya GeoPoint
        if (data['center'] != null && data['center'] is GeoPoint) {
          final GeoPoint geoPoint = data['center'];
          
          _lokasiVIP.add({
            'name': data['name'] ?? 'Tempat Tanpa Nama',
            'address': data['address'] ?? 'Medan',
            'center': LatLng(geoPoint.latitude, geoPoint.longitude),
            // Pastikan keywords terbaca aman
            'keywords': data['keywords'] != null ? List<String>.from(data['keywords']) : <String>[]
          });
        }
      }
      
      print("✅ Berhasil memuat ${_lokasiVIP.length} lokasi VIP dari Firebase!");
    } catch (e) {
      print("❌ Gagal menyedot data Firebase: $e");
    }
  }

  static Future<LatLng?> getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }
    if (permission == LocationPermission.deniedForever) return null;

    Position position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
    return LatLng(position.latitude, position.longitude);
  }

  static Future<String> getPlaceName(LatLng position, String mapboxToken) async {
    final url = 'https://nominatim.openstreetmap.org/reverse?lat=${position.latitude}&lon=${position.longitude}&format=json';
    try {
      final response = await http.get(Uri.parse(url), headers: {'User-Agent': 'AngkotMedanApp/1.0'});
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['display_name'] != null) return data['display_name'].split(',')[0]; 
      }
    } catch (e) {
      print("Reverse Error: $e");
    }
    return "Lokasi Saat Ini"; 
  }

  // ─── MESIN PENCARI SUPER (Ngebaca Nama & Keywords Sekaligus) ───
  static Future<List<Map<String, dynamic>>> getPlaceSuggestions(String query, String mapboxToken, LatLng userLoc) async {
    final String kataKunci = query.toLowerCase().trim();
    if (kataKunci.isEmpty) return [];

    List<Map<String, dynamic>> hasilSaran = [];

    // TAHAP 1: Cari di Data Firebase (Cek Nama & Cek Keywords)
    for (var lokasi in _lokasiVIP) {
      final String namaTempat = lokasi['name'].toString().toLowerCase();
      final List<String> keywords = lokasi['keywords'];

      // Logika: Apakah ketikan user cocok sama NAMA TEMPAT atau KEYWORDS?
      bool cocokNama = namaTempat.contains(kataKunci);
      bool cocokKeyword = keywords.any((k) => k.toLowerCase().contains(kataKunci) || kataKunci.contains(k.toLowerCase()));

      if (cocokNama || cocokKeyword) {
        hasilSaran.add({
          'name': lokasi['name'],
          'address': lokasi['address'],
          'center': lokasi['center']
        });
      }
    }

    if (hasilSaran.isNotEmpty) return hasilSaran;

    // TAHAP 2: Nominatim OSM
    final searchQuery = Uri.encodeComponent("$query Medan");
    final url = 'https://nominatim.openstreetmap.org/search?q=$searchQuery&format=json&limit=5';
    
    try {
      final response = await http.get(Uri.parse(url), headers: {'User-Agent': 'AngkotMedanApp/1.0'});
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;
        hasilSaran.addAll(data.map((f) {
          final displayName = f['display_name'] as String;
          final namaPendek = f['name'] != null && f['name'].toString().isNotEmpty ? f['name'] : displayName.split(',')[0];
          return {
            'name': namaPendek, 
            'address': displayName, 
            'center': LatLng(double.parse(f['lat']), double.parse(f['lon'])) 
          };
        }));
      }
    } catch (e) {
      print("Nominatim Error: $e");
    }
    return hasilSaran;
  }

  static Future<LatLng?> getCoordinatesFromName(String placeName, String mapboxToken, LatLng userLoc) async {
    final String kataKunci = placeName.toLowerCase().trim();

    for (var lokasi in _lokasiVIP) {
      final String namaTempat = lokasi['name'].toString().toLowerCase();
      final List<String> keywords = lokasi['keywords'];

      if (namaTempat.contains(kataKunci) || keywords.any((k) => k.toLowerCase().contains(kataKunci) || kataKunci.contains(k.toLowerCase()))) {
        return lokasi['center'];
      }
    }

    final searchQuery = Uri.encodeComponent("$placeName Medan");
    final url = 'https://nominatim.openstreetmap.org/search?q=$searchQuery&format=json&limit=1';
    
    try {
      final response = await http.get(Uri.parse(url), headers: {'User-Agent': 'AngkotMedanApp/1.0'});
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;
        if (data.isNotEmpty) {
          return LatLng(double.parse(data[0]['lat']), double.parse(data[0]['lon'])); 
        }
      }
    } catch (e) {
      print("Nominatim Forward Geocoding Error: $e");
    }
    return null;
  }
}
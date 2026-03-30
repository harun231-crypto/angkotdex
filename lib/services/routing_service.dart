import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class RoutingService {
  // Menggunakan Mapbox Directions API khusus profil "walking" (jalan kaki)
  static Future<List<LatLng>> getWalkingRoute(LatLng start, LatLng end, String mapboxToken) async {
    // Mapbox menggunakan format: longitude,latitude
    final startCoords = '${start.longitude},${start.latitude}';
    final endCoords = '${end.longitude},${end.latitude}';
    
    // Endpoint Mapbox Directions API (Walking)
    final url = 'https://api.mapbox.com/directions/v5/mapbox/walking/$startCoords;$endCoords?geometries=geojson&access_token=$mapboxToken';

    try {
      final response = await http.get(Uri.parse(url));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final coords = data['routes'][0]['geometry']['coordinates'] as List;
        
        // Konversi [longitude, latitude] dari Mapbox menjadi objek LatLng Flutter Map
        return coords.map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble())).toList();
      }
    } catch (e) {
      print('Mapbox Routing Error: $e');
    }
    
    // Fallback: Jika internet gagal atau kuota API habis, gambar garis lurus saja
    return [start, end];
  }
}
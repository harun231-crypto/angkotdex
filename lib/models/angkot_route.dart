import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class NearestPointResult {
  final LatLng titik;
  final double jarakMeter;
  final int index; // 🌟 TAMBAHAN MAHAL: Menyimpan urutan titik potong

  NearestPointResult(this.titik, this.jarakMeter, this.index);
}

class AngkotRoute {
  final String idAngkot;
  final String ruteUtama;
  final int harga;
  final List<LatLng> koordinat;
  final Map<String, dynamic> ruteBerangkat; 

  AngkotRoute({
    required this.idAngkot,
    required this.ruteUtama,
    required this.harga,
    required this.koordinat,
    required this.ruteBerangkat,
  });

  factory AngkotRoute.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    List<LatLng> parsedCoords = [];
    if (data['koordinatRute'] != null) {
      for (var point in data['koordinatRute']) {
        if (point is GeoPoint) {
          parsedCoords.add(LatLng(point.latitude, point.longitude));
        } else if (point is Map) {
          parsedCoords.add(LatLng(point['lat'].toDouble(), point['lng'].toDouble()));
        }
      }
    }

    String ruteLengkap = data['ruteUtama'] ?? 'Rute Tidak Diketahui';
    List<String> splitRute = ruteLengkap.split(' - ');
    String titikAwal = splitRute.isNotEmpty ? splitRute.first : '';
    String titikAkhir = splitRute.length > 1 ? splitRute.last : '';

    return AngkotRoute(
      idAngkot: data['nomorAngkot'] ?? 'Unknown',
      ruteUtama: ruteLengkap,
      harga: data['tarifDasar'] ?? 0,
      koordinat: parsedCoords,
      ruteBerangkat: {
        'titik_awal': titikAwal,
        'titik_akhir': titikAkhir,
      },
    );
  }

  // 🌟 ALGORITMA SUPER PINTAR MENCARI TITIK & INDEX TERDEKAT
  NearestPointResult? nearestPoint(LatLng targetLoc) {
    if (koordinat.isEmpty) return null;
    
    const distance = Distance();
    LatLng terdekat = koordinat.first;
    double jarakTerdekat = distance.as(LengthUnit.Meter, targetLoc, terdekat);
    int indexTerdekat = 0;

    for (int i = 0; i < koordinat.length; i++) {
      double jrk = distance.as(LengthUnit.Meter, targetLoc, koordinat[i]);
      if (jrk < jarakTerdekat) {
        jarakTerdekat = jrk;
        terdekat = koordinat[i];
        indexTerdekat = i; // Simpan urutannya!
      }
    }
    return NearestPointResult(terdekat, jarakTerdekat, indexTerdekat);
  }
}
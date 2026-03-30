import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/angkot_route.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // FUNGSI UNTUK MENARIK SEMUA RUTE ANGKOT YANG AKTIF
  Future<List<AngkotRoute>> getAllRoutes() async {
    try {
      print("⏳ Menarik data Trayek Angkot dari Firebase...");
      
      // Hanya tarik angkot yang statusAktif = true (sesuai data Node.js)
      final snapshot = await _db.collection('rute')
                              .where('statusAktif', isEqualTo: true)
                              .get();
                              
      List<AngkotRoute> ruteList = snapshot.docs.map((doc) => AngkotRoute.fromFirestore(doc)).toList();
      
      print("✅ Berhasil memuat ${ruteList.length} trayek angkot!");
      return ruteList;
      
    } catch (e) {
      print("❌ Error menarik data rute: $e");
      return [];
    }
  }
}
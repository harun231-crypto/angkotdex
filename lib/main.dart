import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
// Ini adalah file yang di-generate otomatis saat kamu menjalankan 'flutterfire configure'
import '../firebase_options.dart'; 
import 'screens/home_screens.dart';

void main() async {
  // Wajib dipanggil sebelum inisialisasi Firebasea
  WidgetsFlutterBinding.ensureInitialized();
  
  // Menyalakan mesin Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  runApp(const AngkotDexApp());
}

class AngkotDexApp extends StatelessWidget {
  const AngkotDexApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AngkotDex',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        // Warna utama sesuai desain wireframe (Biru)
        primaryColor: const Color(0xFF5A8DEE),
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
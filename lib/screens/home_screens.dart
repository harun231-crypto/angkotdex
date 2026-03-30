import 'dart:async'; // 🌟 TAMBAHAN WAJIB UNTUK STREAMING GPS
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart'; // 🌟 TAMBAHAN GEOLOCATOR

import '../models/angkot_route.dart';
import '../services/firestore_service.dart';
import '../services/location_service.dart';
import '../services/routing_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final String mapboxToken = 'pk.eyJ1IjoicGV3MjMiLCJhIjoiY21uN2E4bDM5MGUxaTJvcHZueDRjdWd2YiJ9.0Bstwe5DlO5ibuRqLPK-HA';

  final MapController _mapController = MapController();
  final TextEditingController _lokasiAwalController = TextEditingController(text: 'Sabar ya lek...');
  final TextEditingController _tujuanController = TextEditingController();

  List<AngkotRoute> _semuaRute = [];
  List<AngkotRoute> _hasilPencarianAngkot = [];
  List<Map<String, dynamic>> _saranTempat = []; 

  LatLng? _posisiUser;
  LatLng? _posisiTujuan; 
  AngkotRoute? _ruteAktif;
  
  List<LatLng> _polylineAngkot = [];
  List<LatLng> _polylineJalanKeAngkot = [];
  List<LatLng> _polylineJalanKeTujuan = [];
  
  NearestPointResult? _titikNaik;
  NearestPointResult? _titikTurun; 
  
  bool _sedangNavigasi = false;
  bool _isTracking = false; // 🌟 STATUS APAKAH LAGI JALAN REALTIME
  bool _loadingPencarian = false;
  String _instruksi = '';

  // 🌟 PENYIMPAN STREAM GPS BIAR BISA DIMATIKAN
  StreamSubscription<Position>? _lokasiStream;

  @override
  void initState() {
    super.initState();
    _inisialisasiDataAwal();
  }

  // JANGAN LUPA BERSIHKAN MEMORI KALAU APP DITUTUP (ANTI BOCOR BATERAI)
  @override
  void dispose() {
    _lokasiStream?.cancel();
    _mapController.dispose();
    _lokasiAwalController.dispose();
    _tujuanController.dispose();
    super.dispose();
  }

  Future<void> _inisialisasiDataAwal() async {
    await LocationService.loadVIPLocationsFromFirebase();

    final loc = await LocationService.getCurrentLocation();
    if (loc != null) {
      setState(() {
        _posisiUser = loc;
        _lokasiAwalController.text = "Menerjemahkan alamatmu...";
      });
      _mapController.move(loc, 16.0); 

      final placeName = await LocationService.getPlaceName(loc, mapboxToken);
      setState(() => _lokasiAwalController.text = placeName);
    }

    final routes = await FirestoreService().getAllRoutes();
    setState(() => _semuaRute = routes);
  }

  void _onSearchChanged(String value) async {
    if (value.trim().isEmpty) {
      setState(() {
        _saranTempat = [];
        _hasilPencarianAngkot = [];
        _posisiTujuan = null; 
      });
      return;
    }
    if (_posisiUser == null) return;

    final saran = await LocationService.getPlaceSuggestions(value, mapboxToken, _posisiUser!);
    setState(() {
      _saranTempat = saran;
      _hasilPencarianAngkot = []; 
    });
  }

  void _pilihTempatTujuan(Map<String, dynamic> tempat) {
    FocusScope.of(context).unfocus(); 
    final LatLng destCoords = tempat['center'];
    
    setState(() {
      _tujuanController.text = tempat['name']; 
      _saranTempat = []; 
      _posisiTujuan = destCoords; 
      _loadingPencarian = true;
    });

    _paskanKamera(destCoords);
    _cariAngkotMenujuTujuan(destCoords);
  }

  Future<void> _cariDariTeksLangsung(String query) async {
    if (query.trim().isEmpty || _posisiUser == null) return;
    FocusScope.of(context).unfocus(); 

    setState(() {
      _saranTempat = []; 
      _loadingPencarian = true;
      _hasilPencarianAngkot = [];
    });

    final destCoords = await LocationService.getCoordinatesFromName(query, mapboxToken, _posisiUser!);

    if (destCoords == null) {
      setState(() => _loadingPencarian = false);
      _tampilSnackbar('Waduh lek, tempat "$query" gak nampak di peta.');
      return;
    }

    setState(() {
      _posisiTujuan = destCoords;
    });

    _paskanKamera(destCoords);
    _cariAngkotMenujuTujuan(destCoords);
  }

  void _paskanKamera(LatLng destCoords) {
    if (_posisiUser == null) return;
    final bounds = LatLngBounds.fromPoints([_posisiUser!, destCoords]);
    _mapController.fitCamera(CameraFit.bounds(
      bounds: bounds, 
      padding: const EdgeInsets.symmetric(horizontal: 50.0, vertical: 120.0) 
    ));
  }

  void _cariAngkotMenujuTujuan(LatLng destCoords) {
    List<AngkotRoute> ruteCocok = [];
    for (var rute in _semuaRute) {
      final dekatUser = rute.nearestPoint(_posisiUser!);
      final dekatTujuan = rute.nearestPoint(destCoords);

      if (dekatUser != null && dekatTujuan != null) {
        if (dekatUser.jarakMeter <= 2000 && dekatTujuan.jarakMeter <= 2000) {
          ruteCocok.add(rute);
        }
      }
    }

    setState(() {
      _hasilPencarianAngkot = ruteCocok;
      _loadingPencarian = false;
    });

    if (ruteCocok.isEmpty) {
      _tampilSnackbar('Maaf lek, gak ada rute angkot yang lewat dekat situ.');
    }
  }

  Future<void> _mulaiNavigasi(AngkotRoute rute) async {
    if (_posisiUser == null || _posisiTujuan == null) return;

    setState(() {
      _sedangNavigasi = true;
      _hasilPencarianAngkot = []; 
    });

    final nearestNaik = rute.nearestPoint(_posisiUser!);
    final nearestTurun = rute.nearestPoint(_posisiTujuan!);
    
    if (nearestNaik == null || nearestTurun == null) return;

    List<LatLng> segmentAngkotYangDilewati = [];
    int startIdx = nearestNaik.index;
    int endIdx = nearestTurun.index;

    if (startIdx <= endIdx) {
      segmentAngkotYangDilewati = rute.koordinat.sublist(startIdx, endIdx + 1);
    } else {
      segmentAngkotYangDilewati = rute.koordinat.sublist(endIdx, startIdx + 1).reversed.toList();
    }

    final jalanKeAngkot = await RoutingService.getWalkingRoute(_posisiUser!, nearestNaik.titik, mapboxToken);
    final jalanKeTujuan = await RoutingService.getWalkingRoute(nearestTurun.titik, _posisiTujuan!, mapboxToken);

    setState(() {
      _ruteAktif = rute;
      _titikNaik = nearestNaik;
      _titikTurun = nearestTurun;
      _polylineAngkot = segmentAngkotYangDilewati; 
      _polylineJalanKeAngkot = jalanKeAngkot;
      _polylineJalanKeTujuan = jalanKeTujuan; 
      _instruksi = 'Rute ditemukan! Tekan MULAI JALAN untuk melacak posisi.';
    });

    final bounds = LatLngBounds.fromPoints([_posisiUser!, nearestNaik.titik, nearestTurun.titik, _posisiTujuan!]);
    _mapController.fitCamera(CameraFit.bounds(
      bounds: bounds, 
      padding: const EdgeInsets.symmetric(horizontal: 50.0, vertical: 150.0) 
    ));
  }

  // 🌟 FITUR KILLER: TRACKING REALTIME & GEOFENCING ALARM
  void _mulaiTrackingRealtime() {
    setState(() {
      _isTracking = true;
      _instruksi = 'Ikuti rute ke tujuan. Aplikasi memantau posisimu...';
    });

    // Zoom-in mirip Google Maps saat navigasi mulai
    _mapController.move(_posisiUser!, 18.0);

    // Langganan sensor GPS (Update tiap 10 meter)
    _lokasiStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, 
      ),
    ).listen((Position position) {
      LatLng currentLoc = LatLng(position.latitude, position.longitude);
      
      setState(() {
        _posisiUser = currentLoc;
      });
      
      // Kamera terus ngikutin pergerakan user!
      _mapController.move(currentLoc, _mapController.camera.zoom);

      // ALGORITMA "KIRI BANG!": Cek jarak sisa ke Titik Turun
      if (_titikTurun != null) {
        const distance = Distance();
        double sisaJarak = distance.as(LengthUnit.Meter, currentLoc, _titikTurun!.titik);
        
        // KALAU JARAK < 100 METER, BUNYIKAN ALARM!
        if (sisaJarak <= 100) {
          _tampilkanNotifKiriBang();
        }
      }
    });
  }

  void _tampilkanNotifKiriBang() {
    // Matikan sensor biar gak spam notif terus-terusan
    _lokasiStream?.cancel();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('📢 KIRI BANG!', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFFE63946))),
        content: const Text('Siap-siap bayar angkot lek! Kau udah mau sampai di titik turun. Lanjut jalan kaki sikit lagi ke tujuan.', style: TextStyle(fontSize: 16)),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF023047)),
            onPressed: () {
              Navigator.pop(ctx);
              _hentikanNavigasi(); // Reset aplikasi
            },
            child: const Text('Oke Mantap!', style: TextStyle(color: Colors.white)),
          )
        ],
      )
    );
  }

  void _hentikanNavigasi() {
    // Matikan stream GPS
    _lokasiStream?.cancel();
    
    setState(() {
      _sedangNavigasi = false;
      _isTracking = false;
      _ruteAktif = null;
      _polylineAngkot = [];
      _polylineJalanKeAngkot = [];
      _polylineJalanKeTujuan = [];
      _titikNaik = null;
      _titikTurun = null;
      _posisiTujuan = null; 
      _instruksi = '';
      _tujuanController.clear();
    });
    if (_posisiUser != null) _mapController.move(_posisiUser!, 16.0);
  }

  String _formatJarak(double meter) {
    if (meter < 1000) return '${meter.toStringAsFixed(0)} m';
    return '${(meter / 1000).toStringAsFixed(1)} km';
  }

  void _tampilSnackbar(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 600;

    return Scaffold(
      body: Stack(
        children: [
          // ── 1. MAPBOX CANVAS ──────────
          FlutterMap(
            mapController: _mapController,
            options: const MapOptions(initialCenter: LatLng(3.5952, 98.6722), initialZoom: 16.0),
            children: [
              TileLayer(urlTemplate: 'https://api.mapbox.com/styles/v1/mapbox/streets-v12/tiles/{z}/{x}/{y}?access_token=$mapboxToken'),

              if (_polylineJalanKeAngkot.isNotEmpty)
                PolylineLayer(polylines: [Polyline<Object>(points: _polylineJalanKeAngkot, strokeWidth: 3.0, color: const Color(0xFFFFB703), pattern: StrokePattern.dashed(segments: [8.0, 5.0]))]),

              if (_polylineJalanKeTujuan.isNotEmpty)
                PolylineLayer(polylines: [Polyline<Object>(points: _polylineJalanKeTujuan, strokeWidth: 3.0, color: const Color(0xFFFFB703), pattern: StrokePattern.dashed(segments: [8.0, 5.0]))]),

              if (_polylineAngkot.isNotEmpty)
                PolylineLayer(polylines: [Polyline<Object>(points: _polylineAngkot, strokeWidth: 5.0, color: Colors.blueAccent)]),

              if (_titikNaik != null)
                MarkerLayer(markers: [Marker(point: _titikNaik!.titik, width: 24, height: 24, child: Container(decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: Colors.blueAccent, width: 3))))]),

              if (_titikTurun != null)
                MarkerLayer(markers: [Marker(point: _titikTurun!.titik, width: 24, height: 24, child: Container(decoration: BoxDecoration(color: Colors.red, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3))))]),

              // Ikon posisi user (Dibuat lebih modern ala Google Maps pas lagi tracking)
              if (_posisiUser != null)
                MarkerLayer(markers: [
                  Marker(
                    point: _posisiUser!, 
                    width: _isTracking ? 80 : 50, 
                    height: _isTracking ? 80 : 50, 
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle, 
                        color: _isTracking ? Colors.blue.withOpacity(0.2) : Colors.transparent, // Efek radar pas jalan
                        boxShadow: _isTracking ? [] : [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))]
                      ), 
                      child: Center(
                        child: Icon(
                          _isTracking ? Icons.navigation : Icons.person_pin_circle, 
                          color: const Color(0xFF5A8DEE), 
                          size: _isTracking ? 36 : 42
                        )
                      )
                    )
                  )
                ]),

              if (_posisiTujuan != null)
                MarkerLayer(markers: [
                  Marker(
                    point: _posisiTujuan!, 
                    width: 60, height: 60, 
                    alignment: Alignment.topCenter, 
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(8), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0,4))]),
                          child: const Icon(Icons.flag, color: Colors.white, size: 24),
                        ),
                        Container(width: 3, height: 16, color: Colors.black87), 
                      ],
                    )
                  )
                ]),
            ],
          ),

          // ── 2. SEARCH BOX ───────────────
          if (!_sedangNavigasi)
            SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: Container(
                  width: isDesktop ? 500 : double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28), boxShadow: [BoxShadow(color: const Color(0xFF023047).withOpacity(0.1), blurRadius: 24, offset: const Offset(0, 10))]),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Horas! 👋', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.orange.shade700)),
                              const SizedBox(height: 2),
                              const Text('Mau ke mana kita hari ini?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF023047))),
                            ],
                          ),
                          Container(width: 44, height: 44, decoration: BoxDecoration(color: Colors.yellow.shade100, shape: BoxShape.circle), child: const Icon(Icons.directions_bus, color: Colors.orange, size: 24))
                        ],
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
                        child: Row(
                          children: [
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.my_location, color: Color(0xFF5A8DEE), size: 20),
                                Container(width: 2, height: 24, color: Colors.grey.shade300, margin: const EdgeInsets.symmetric(vertical: 4)),
                                const Icon(Icons.flag, color: Colors.redAccent, size: 20),
                              ],
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextField(controller: _lokasiAwalController, readOnly: true, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF023047)), decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.symmetric(vertical: 4))),
                                  Divider(height: 16, thickness: 1, color: Colors.grey.shade200),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: _tujuanController,
                                          onChanged: _onSearchChanged, 
                                          onSubmitted: (value) => _cariDariTeksLangsung(value), 
                                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF023047)),
                                          decoration: InputDecoration(hintText: 'Ketik tujuan (misal: Gacoan)...', hintStyle: TextStyle(color: Colors.grey.shade400, fontWeight: FontWeight.normal), border: InputBorder.none, isDense: true, contentPadding: const EdgeInsets.symmetric(vertical: 4)),
                                        ),
                                      ),
                                      GestureDetector(
                                        onTap: () => _cariDariTeksLangsung(_tujuanController.text),
                                        child: Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(color: const Color(0xFF5A8DEE), borderRadius: BorderRadius.circular(8)),
                                          child: const Icon(Icons.search, color: Colors.white, size: 18),
                                        ),
                                      )
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // ── 3. AUTOCOMPLETE LIST ───────────────
          if (_saranTempat.isNotEmpty && !_sedangNavigasi)
            SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: Container(
                  width: isDesktop ? 500 : double.infinity,
                  margin: const EdgeInsets.only(top: 200, left: 16, right: 16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 5))]),
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    itemCount: _saranTempat.length,
                    separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey.shade200),
                    itemBuilder: (context, index) {
                      final tempat = _saranTempat[index];
                      return ListTile(
                        leading: const Icon(Icons.location_on, color: Colors.redAccent),
                        title: Text(tempat['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        subtitle: Text(tempat['address'], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                        onTap: () => _pilihTempatTujuan(tempat),
                      );
                    },
                  ),
                ),
              ),
            ),

          // ── 4. ROUTE RESULTS CARD ───────────────
          if (_hasilPencarianAngkot.isNotEmpty && !_sedangNavigasi)
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                child: Container(
                  width: isDesktop ? 500 : double.infinity,
                  margin: const EdgeInsets.only(bottom: 16, left: 16, right: 16), 
                  constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.4),
                  child: ListView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: _hasilPencarianAngkot.length,
                    itemBuilder: (context, index) {
                      return RouteCardMinimalist(
                        route: _hasilPencarianAngkot[index],
                        onTap: () => _mulaiNavigasi(_hasilPencarianAngkot[index]),
                      );
                    },
                  ),
                ),
              ),
            ),

          // ── 5. NAVIGATION ACTIVE PANEL ───────────────
          if (_sedangNavigasi && _ruteAktif != null)
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: isDesktop ? 500 : double.infinity,
                decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32)), boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 20, offset: Offset(0, -5))]),
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(child: Container(width: 48, height: 6, margin: const EdgeInsets.only(bottom: 20), decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(3)))),
                    Text(_isTracking ? 'LAGI DI JALAN NIH' : 'RUTE DITEMUKAN', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey.shade500, letterSpacing: 1.2)),
                    const SizedBox(height: 12),
                    RouteCardMinimalist(route: _ruteAktif!, onTap: () {}), 
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: _isTracking ? Colors.green.shade50 : Colors.blue.shade50, borderRadius: BorderRadius.circular(16)),
                      child: Row(
                        children: [
                          Icon(_isTracking ? Icons.radar : Icons.directions_walk, color: _isTracking ? Colors.green : const Color(0xFF5A8DEE), size: 28),
                          const SizedBox(width: 16),
                          Expanded(child: Text(_instruksi, style: const TextStyle(fontSize: 14, color: Colors.black87, fontWeight: FontWeight.w600, height: 1.4))),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // 🌟 TOMBOL DINAMIS (MULAI JALAN vs BERHENTI)
                    Row(
                      children: [
                        if (!_isTracking)
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _mulaiTrackingRealtime,
                              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5A8DEE), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), padding: const EdgeInsets.symmetric(vertical: 16), elevation: 0),
                              child: const Text('Mulai Jalan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                            ),
                          ),
                        if (!_isTracking) const SizedBox(width: 12),
                        
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _hentikanNavigasi,
                            style: ElevatedButton.styleFrom(backgroundColor: _isTracking ? const Color(0xFFE63946) : Colors.grey.shade200, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), padding: const EdgeInsets.symmetric(vertical: 16), elevation: 0),
                            child: Text(_isTracking ? 'Hentikan Navigasi' : 'Batal', style: TextStyle(color: _isTracking ? Colors.white : Colors.black87, fontWeight: FontWeight.bold, fontSize: 16)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

          if (_loadingPencarian)
            const Center(child: CircularProgressIndicator(color: Colors.orange)),
        ],
      ),
    );
  }
}

class RouteCardMinimalist extends StatelessWidget {
  final AngkotRoute route;
  final VoidCallback onTap;

  const RouteCardMinimalist({Key? key, required this.route, required this.onTap}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [const BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 4))]),
        child: Row(
          children: [
            Container(padding: const EdgeInsets.all(12), decoration: const BoxDecoration(color: Color(0xFFFFD166), shape: BoxShape.circle), child: Text(route.idAngkot.length > 3 ? route.idAngkot.substring(0,2) : route.idAngkot, style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF023047), fontSize: 16))),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${route.ruteBerangkat['titik_awal']} ➔ ${route.ruteBerangkat['titik_akhir']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF023047)), maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text('Ongkos Rp ${route.harga}', style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.blue.shade50, shape: BoxShape.circle), child: const Icon(Icons.navigation_rounded, color: Color(0xFF5A8DEE), size: 20)),
          ],
        ),
      ),
    );
  }
}
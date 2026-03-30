<h1 align="center">
  <img src="assets/icon.png" alt="Angkot Medan Logo" width="120">
  <br>
  🚐 Angkot Medan (ANGKOT dex)
</h1>

<h4 align="center">Solusi Navigasi Hiperlokal Transportasi Informal Kota Medan</h4>

<p align="center">
  <a href="#fitur-unggulan">Fitur</a> •
  <a href="#arsitektur-teknologi">Teknologi</a> •
  <a href="#tim-pengembang">Tim</a> •
  <a href="#cara-menjalankan">Instalasi</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter">
  <img src="https://img.shields.io/badge/Mapbox-000000?style=for-the-badge&logo=mapbox&logoColor=white" alt="Mapbox">
  <img src="https://img.shields.io/badge/Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black" alt="Firebase">
</p>

---

## 🎯 Latar Belakang
Transportasi angkutan kota (Angkot) di Medan telah beroperasi selama puluhan tahun membawa jutaan penumpang. Namun, sistem transportasi informal ini tidak terpetakan dengan baik di platform navigasi global. Tidak ada rute terpusat, tidak ada halte resmi, dan tidak ada panduan waktu. 

**Angkot Medan** hadir untuk mendigitalisasi pengetahuan kolektif (*tacit knowledge*) warga Medan, mengubah kerumitan rute angkot menjadi sistem navigasi yang terstruktur, cerdas, dan hiperlokal.

## ✨ Fitur Unggulan (Senjata Rahasia)

* 🗺️ **Navigasi Rute Hiperlokal (Mapbox Powered)** Visualisasi rute angkot yang mulus dan interaktif dengan mesin *rendering* tingkat tinggi dari Mapbox.
* 🛑 **Geofencing "Kiri Bang!" (Smart Alert)** Sistem pintar yang melacak lokasi GPS pengguna secara *real-time* dan memberikan notifikasi presisi kapan penumpang harus bersiap dan berteriak "Kiri, Bang!" kepada supir angkot.
* 📍 **Titik Naik Informal (Crowdsourced Data)** Aplikasi pertama yang memetakan titik naik angkot tidak resmi (warung kopi, persimpangan khusus, atau pohon besar) berdasarkan kesepakatan kultural warga Medan.
* 🏢 **Mode Pendatang (Landmark Navigation)** Menerjemahkan nama jalan formal yang membingungkan menjadi referensi bangunan/landmark lokal yang mudah dikenali secara visual oleh pendatang atau mahasiswa baru.

## ⚙️ Arsitektur Teknologi

Kami membangun aplikasi ini dengan pendekatan pragmatis yang mengutamakan performa dan efisiensi ruang:
* **Frontend:** Flutter (Dart) untuk UI yang responsif dan *native-compiled*.
* **Pemetaan:** Mapbox Maps SDK for Flutter untuk kustomisasi peta yang ringan dan presisi tinggi.
* **Backend & Database:** Firebase Firestore untuk penyimpanan rute dan titik koordinat GeoPoint.

## 🚀 Cara Menjalankan (Untuk Dewan Juri)

1. Pastikan Flutter SDK sudah terpasang di perangkat Anda.
2. *Clone* repositori ini:
   ```bash
   git clone [https://github.com/harun231-crypto/angkotdex.git](https://github.com/harun231-crypto/angkotdex.git)

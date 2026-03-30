const admin = require('firebase-admin');
const fs = require('fs');
const { XMLParser } = require('fast-xml-parser');

// 1. Inisialisasi Firebase Admin
// Pastikan file serviceAccountKey.json dan landmark tes.kml ada di folder yang sama
const serviceAccount = require('./serviceAccountKey.json');
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});
const db = admin.firestore();

// 2. Setup XML Parser
const parser = new XMLParser({ ignoreAttributes: false, attributeNamePrefix: '@_' });

// 3. Baca dan Parse File KML
const kmlData = fs.readFileSync('./landmark.kml', 'utf8');
const json = parser.parse(kmlData);

// Ambil data Placemark dari KML
const placemarks = json.kml.Document.Placemark;
// Pastikan bentuknya array (berjaga-jaga kalau isinya cuma 1 titik)
const placemarksArray = Array.isArray(placemarks) ? placemarks : [placemarks];

async function uploadData() {
  console.log('🚀 Memulai injeksi data KML ke Firestore...');
  
  // Kita pakai Batch Write biar efisien, 1 kali tembak langsung masuk semua
  const batch = db.batch(); 
  const collectionRef = db.collection('lokasi_vip');

  for (const p of placemarksArray) {
    if (p.Point && p.Point.coordinates) {
      const name = p.name;
      
      // KML formatnya: Longitude, Latitude, Altitude
      const coordsStr = p.Point.coordinates.trim();
      const [lng, lat] = coordsStr.split(',').map(Number);

      // Bikin keyword otomatis (dipecah per kata + nama lengkap)
      const keywords = name.toLowerCase().split(' ').filter(k => k.length > 2);
      keywords.push(name.toLowerCase());

      const data = {
        name: name,
        address: 'Medan', // Default address karena KML hanya punya nama dan kordinat
        center: new admin.firestore.GeoPoint(lat, lng), // Konversi ke GeoPoint Firestore!
        keywords: keywords
      };

      // Kita set ID dokumennya pakai nama tempatnya langsung, biar anti-duplikat
      const docRef = collectionRef.doc(name); 
      batch.set(docRef, data);
      
      console.log(`Menyiapkan: ${name} (${lat}, ${lng})`);
    }
  }

  try {
    // Eksekusi tembakan batch ke Firebase
    await batch.commit();
    console.log('🎯 BOOM! Semua data landmark berhasil mendarat di Firebase, lek!');
    process.exit(0);
  } catch (error) {
    console.error('❌ Waduh, error saat injeksi:', error);
    process.exit(1);
  }
}

// Jalankan fungsi
uploadData();
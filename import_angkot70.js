const admin = require('firebase-admin');
const fs = require('fs');
const parser = require('fast-xml-parser');

// Inisialisasi Firebase Admin (gunakan path ke service account)
const serviceAccount = require('./serviceAccountKey.json.json');
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});
const db = admin.firestore();

// Baca file KML
const kmlData = fs.readFileSync('./map.kml', 'utf8');
const json = parser.parse(kmlData, { ignoreAttributes: false, attributeNamePrefix: '@_' });

const document = json.kml.Document;
const placemarks = document.Placemark;

// Pisahkan LineString dan Point
const lines = placemarks.filter(p => p.LineString);
const points = placemarks.filter(p => p.Point);

// Cari garis "Garis 13" (asumsi ini rute angkot 70)
const targetLine = lines.find(p => p.name === 'Garis 13');
if (!targetLine) {
  console.log('Garis 13 tidak ditemukan');
  process.exit(1);
}

// Ekstrak koordinat
const coordinatesStr = targetLine.LineString.coordinates;
const pointsArray = coordinatesStr.trim().split(/\s+/).map(coord => {
  const [lng, lat, alt] = coord.split(',').map(Number);
  return { lat, lng };
});

// Kumpulkan landmark dari semua Point
const landmarks = points.map(p => p.name).filter(name => name);

// Data untuk angkot 70
const routeData = {
  nomorAngkot: '70',
  warnaAngkot: 'Hijau',
  operator: 'PT. Medan Raya',
  ruteUtama: 'Andansari - PDAM Tirtanadi',
  tarifDasar: 5000,
  jamOperasional: {
    mulai: '06:00',
    selesai: '22:00',
    jamSibuk: '07:00-08:00, 16:00-18:00'
  },
  jalurBerangkat: {
    rute: landmarks
  },
  jalurPulang: {
    rute: [...landmarks].reverse()
  },
  landmarkUtama: landmarks,
  keywords: [...landmarks, 'angkot', 'medan', '70'],
  statusAktif: true,
  koordinatRute: pointsArray
};

// Upload ke Firestore
db.collection('rute').add(routeData)
  .then(docRef => console.log(`Angkot 70 ditambahkan dengan ID: ${docRef.id}`))
  .catch(err => console.error('Error:', err));
  
const fs = require('fs');
const admin = require('firebase-admin');
const serviceAccount = require('./serviceAccountKey.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

function parseMyMapsKML(filePath) {
  const content = fs.readFileSync(filePath, 'utf8');
  
  const allPoints = [];
  
  // Ambil semua LineString dan gabungkan koordinatnya
  const lineRegex = /<LineString>[\s\S]*?<coordinates>([\s\S]*?)<\/coordinates>[\s\S]*?<\/LineString>/g;
  let match;
  
  while ((match = lineRegex.exec(content)) !== null) {
    const coordString = match[1].trim();
    const points = coordString
      .split('\n')
      .map(line => line.trim())
      .filter(line => line.length > 0)
      .map(line => {
        const parts = line.split(',');
        const lng = parseFloat(parts[0]);
        const lat = parseFloat(parts[1]);
        return { lat, lng };
      })
      // Filter koordinat yang tidak di Medan (lat sekitar 3.4-3.8, lng sekitar 98.5-98.8)
      .filter(p => p.lat >= 3.4 && p.lat <= 3.8 && p.lng >= 98.5 && p.lng <= 98.9);
    
    allPoints.push(...points);
  }
  
  console.log(`Total titik koordinat ditemukan: ${allPoints.length}`);
  return allPoints;
}

async function uploadKML(filePath, nomorAngkot) {
  console.log(`Parsing ${filePath} untuk Angkot ${nomorAngkot}...`);
  
  const koordinatRute = parseMyMapsKML(filePath);
  
  if (koordinatRute.length === 0) {
    console.log('Tidak ada koordinat valid ditemukan!');
    process.exit(1);
  }

  // Update dokumen angkot di Firestore
  const snapshot = await db.collection('rute')
    .where('nomorAngkot', '==', nomorAngkot)
    .get();

  if (snapshot.empty) {
    console.log(`Angkot ${nomorAngkot} tidak ditemukan di database!`);
    process.exit(1);
  }

  for (const doc of snapshot.docs) {
    await doc.ref.update({ koordinatRute });
    console.log(`✓ ${koordinatRute.length} titik koordinat berhasil diupdate untuk Angkot ${nomorAngkot}`);
  }

  console.log('Selesai!');
  process.exit(0);
}

uploadKML('./lib/map.kml', '70');

// Jalankan — ganti nomorAngkot sesuai data Fahri

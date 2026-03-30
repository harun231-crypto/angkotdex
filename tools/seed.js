const admin = require('firebase-admin');
const serviceAccount = require('./serviceAccountKey.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function clearCollection(collectionName) {
  const snapshot = await db.collection(collectionName).get();
  const batch = db.batch();
  snapshot.docs.forEach(doc => batch.delete(doc.ref));
  await batch.commit();
  console.log(`Koleksi '${collectionName}' berhasil dikosongkan.`);
}

const rutes = [
  {
    nomorAngkot: '70',
    warnaAngkot: 'Hijau',
    operator: 'KPUM',
    ruteUtama: 'Marelan - PDAM Tirtanadi',
    tarifDasar: 5000,
    jamOperasional: {
      mulai: '06:00',
      selesai: '21:00',
      jamSibuk: '07:00-09:00, 16:00-18:00'
    },
    jalurBerangkat: {
      titikAwal: 'Marelan',
      titikAkhir: 'PDAM Tirtanadi',
      rute: ['Jl. Andansari', 'Jl. Kapten Rahmad Buddin', 'Jl. Marelan Raya', 'Simpang Zipur Helvetia', 'SMP Methodist 8', 'Pasar Sambu', 'PDAM Tirtanadi']
    },
    jalurPulang: {
      titikAwal: 'PDAM Tirtanadi',
      titikAkhir: 'Marelan',
      rute: ['PDAM Tirtanadi', 'Pasar Sambu', 'SMP Methodist 8', 'Simpang Zipur Helvetia', 'Jl. Marelan Raya', 'Jl. Andansari']
    },
    landmarkUtama: ['Pasar Sambu', 'Simpang Zipur Helvetia', 'PDAM Tirtanadi'],
    keywords: ['marelan', 'jl andansari', 'kapten rahmad buddin', 'marelan raya', 'zipur helvetia', 'helvetia', 'smp methodist', 'pasar sambu', 'pdam', 'tirtanadi', '70', 'hijau'],
    statusAktif: true
  }
];

async function seed() {
  await clearCollection('rute');

  for (const rute of rutes) {
    await db.collection('rute').add(rute);
    console.log(`Berhasil input: Angkot ${rute.nomorAngkot}`);
  }

  console.log('Semua data berhasil diinput!');
  process.exit(0);
}

seed();
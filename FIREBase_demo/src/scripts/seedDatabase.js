/**
 * Script pour initialiser les données dans Firestore
 * 
 * INSTRUCTIONS:
 * 1. Ouvrir la console Firebase: https://console.firebase.google.com
 * 2. Aller dans Firestore Database
 * 3. Créer les collections manuellement OU utiliser ce script
 * 
 * Pour exécuter ce script dans le navigateur:
 * 1. Importer cette fonction dans App.vue ou une page
 * 2. Appeler seedDatabase() une seule fois
 */

import { 
  collection, 
  addDoc, 
  setDoc,
  doc,
  Timestamp 
} from 'firebase/firestore';
import { db } from '../firebase';

// ============================================
// DONNÉES DE DÉMONSTRATION
// ============================================

// Types de panne (à créer en premier)
const TYPES_PANNE_DATA = [
  {
    nom: 'Vidange huile moteur',
    description: 'Changement de l\'huile moteur et du filtre',
    dureeReparationParSeconde: 1800, // 30 minutes
    prix_reparation: 50000
  },
  {
    nom: 'Changement pneus',
    description: 'Remplacement des pneus usés',
    dureeReparationParSeconde: 3600, // 1 heure
    prix_reparation: 200000
  },
  {
    nom: 'Freins',
    description: 'Remplacement des plaquettes de frein',
    dureeReparationParSeconde: 5400, // 1h30
    prix_reparation: 150000
  },
  {
    nom: 'Batterie',
    description: 'Remplacement de la batterie',
    dureeReparationParSeconde: 900, // 15 minutes
    prix_reparation: 180000
  },
  {
    nom: 'Climatisation',
    description: 'Recharge et réparation climatisation',
    dureeReparationParSeconde: 7200, // 2 heures
    prix_reparation: 120000
  },
  {
    nom: 'Embrayage',
    description: 'Remplacement du kit embrayage',
    dureeReparationParSeconde: 14400, // 4 heures
    prix_reparation: 450000
  }
];

// Valeurs ENUM pour les statuts
export const STATUS_PANNE_ENUM = {
  EN_FILE_ATTENTE: 'En file d\'attente',
  EN_COURS: 'En cours de traitement',
  REPARE: 'Réparé',
  PAYE: 'payer'
};

export const STATUS_DETAILLE_ENUM = {
  EN_PANNE: 'en panne',
  REPARE: 'Réparé'
};

// ============================================
// FONCTIONS D'INSERTION
// ============================================

/**
 * Créer les types de panne de démonstration
 */
export async function seedTypesPanne() {
  console.log('📦 Création des types de panne...');
  const results = [];
  
  for (const typePanne of TYPES_PANNE_DATA) {
    try {
      const docRef = await addDoc(collection(db, 'types_panne'), {
        ...typePanne,
        created_at: Timestamp.now()
      });
      console.log(`✅ Type panne créé: ${typePanne.nom} (ID: ${docRef.id})`);
      results.push({ id: docRef.id, ...typePanne });
    } catch (error) {
      console.error(`❌ Erreur création ${typePanne.nom}:`, error);
    }
  }
  
  return results;
}

/**
 * Créer une voiture de démonstration
 */
export async function seedVoiture(userId) {
  console.log('🚗 Création d\'une voiture de démonstration...');
  
  const voitureData = {
    marque: 'Toyota',
    modele: 'Corolla',
    immatriculation: '1234 TAN',
    id_user: userId,
    en_reparation: false,
    created_at: Timestamp.now()
  };
  
  try {
    const docRef = await addDoc(collection(db, 'voitures'), voitureData);
    console.log(`✅ Voiture créée: ${voitureData.marque} ${voitureData.modele} (ID: ${docRef.id})`);
    return { id: docRef.id, ...voitureData };
  } catch (error) {
    console.error('❌ Erreur création voiture:', error);
    return null;
  }
}

/**
 * Créer une panne avec ses détails
 */
export async function seedPanne(userId, voitureId, typesPanneIds) {
  console.log('🔧 Création d\'une panne de démonstration...');
  
  // 1. Créer la panne principale
  const panneData = {
    id_user: userId,
    id_voiture: voitureId,
    status: STATUS_PANNE_ENUM.EN_FILE_ATTENTE,
    createdAt: Timestamp.now()
  };
  
  try {
    const panneRef = await addDoc(collection(db, 'pannes'), panneData);
    console.log(`✅ Panne créée (ID: ${panneRef.id})`);
    
    // 2. Créer les détails de panne
    for (const typePanneId of typesPanneIds) {
      const detailData = {
        id_pannes: panneRef.id,
        id_typePanne: typePanneId,
        status: STATUS_DETAILLE_ENUM.EN_PANNE
      };
      
      const detailRef = await addDoc(collection(db, 'pannes_detaille'), detailData);
      console.log(`✅ Détail panne créé (ID: ${detailRef.id})`);
    }
    
    return { id: panneRef.id, ...panneData };
  } catch (error) {
    console.error('❌ Erreur création panne:', error);
    return null;
  }
}

/**
 * Initialisation complète de la base de données
 * À appeler UNE SEULE FOIS pour créer les données de démo
 */
export async function seedDatabase(userId) {
  console.log('🚀 Démarrage de l\'initialisation de la base de données...');
  console.log('================================================');
  
  if (!userId) {
    console.error('❌ userId requis! Connectez-vous d\'abord.');
    return;
  }
  
  // 1. Créer les types de panne
  const typesPanne = await seedTypesPanne();
  
  // 2. Créer une voiture de démo
  const voiture = await seedVoiture(userId);
  
  // 3. Créer une panne de démo avec 2 types de panne
  if (voiture && typesPanne.length >= 2) {
    await seedPanne(userId, voiture.id, [typesPanne[0].id, typesPanne[1].id]);
  }
  
  console.log('================================================');
  console.log('✅ Initialisation terminée!');
  console.log('');
  console.log('📋 Résumé:');
  console.log(`   - ${typesPanne.length} types de panne créés`);
  console.log(`   - 1 voiture créée`);
  console.log(`   - 1 panne avec 2 détails créée`);
}

export default seedDatabase;

import { ref } from 'vue';
import { 
  collection, 
  addDoc, 
  getDocs, 
  doc, 
  updateDoc, 
  deleteDoc,
  query,
  where,
  orderBy,
  Timestamp
} from 'firebase/firestore';
import { db } from '../firebase';

// ========================================
// Composable pour les TYPES DE PANNE
// ========================================
export function useTypesPanne() {
  const typesPanne = ref([]);
  const loading = ref(false);
  const error = ref(null);

  // Récupérer tous les types de panne actifs
  const getAllTypesPanne = async () => {
    loading.value = true;
    error.value = null;
    
    try {
      const typesRef = collection(db, 'types_panne');
      const q = query(typesRef, where('actif', '==', true));
      const querySnapshot = await getDocs(q);
      
      typesPanne.value = querySnapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data()
      }));
      
      // Trier par nom
      typesPanne.value.sort((a, b) => a.nom.localeCompare(b.nom));
      
      return typesPanne.value;
    } catch (err) {
      console.error('Erreur récupération types panne:', err);
      error.value = err.message;
      throw err;
    } finally {
      loading.value = false;
    }
  };

  // Ajouter un type de panne
  const addTypePanne = async (data) => {
    loading.value = true;
    error.value = null;
    
    try {
      const docRef = await addDoc(collection(db, 'types_panne'), {
        nom: data.nom,
        description: data.description || '',
        dureeSeconde: parseInt(data.dureeSeconde) || 0,
        prix: parseInt(data.prix) || 0,
        actif: true,
        createdAt: Timestamp.now()
      });
      
      const newType = {
        id: docRef.id,
        nom: data.nom,
        description: data.description || '',
        dureeSeconde: parseInt(data.dureeSeconde) || 0,
        prix: parseInt(data.prix) || 0,
        actif: true
      };
      
      typesPanne.value.push(newType);
      typesPanne.value.sort((a, b) => a.nom.localeCompare(b.nom));
      
      return newType;
    } catch (err) {
      console.error('Erreur ajout type panne:', err);
      error.value = err.message;
      throw err;
    } finally {
      loading.value = false;
    }
  };

  // Modifier un type de panne
  const updateTypePanne = async (id, data) => {
    loading.value = true;
    error.value = null;
    
    try {
      const docRef = doc(db, 'types_panne', id);
      await updateDoc(docRef, {
        nom: data.nom,
        description: data.description || '',
        dureeSeconde: parseInt(data.dureeSeconde) || 0,
        prix: parseInt(data.prix) || 0,
        updatedAt: Timestamp.now()
      });
      
      const index = typesPanne.value.findIndex(t => t.id === id);
      if (index !== -1) {
        typesPanne.value[index] = { 
          ...typesPanne.value[index], 
          nom: data.nom,
          description: data.description || '',
          dureeSeconde: parseInt(data.dureeSeconde) || 0,
          prix: parseInt(data.prix) || 0
        };
      }
      
      return typesPanne.value[index];
    } catch (err) {
      console.error('Erreur modification type panne:', err);
      error.value = err.message;
      throw err;
    } finally {
      loading.value = false;
    }
  };

  // Supprimer (désactiver) un type de panne
  const deleteTypePanne = async (id) => {
    loading.value = true;
    error.value = null;
    
    try {
      const docRef = doc(db, 'types_panne', id);
      await updateDoc(docRef, { 
        actif: false,
        deletedAt: Timestamp.now()
      });
      
      typesPanne.value = typesPanne.value.filter(t => t.id !== id);
    } catch (err) {
      console.error('Erreur suppression type panne:', err);
      error.value = err.message;
      throw err;
    } finally {
      loading.value = false;
    }
  };

  return {
    typesPanne,
    loading,
    error,
    getAllTypesPanne,
    addTypePanne,
    updateTypePanne,
    deleteTypePanne
  };
}

// ========================================
// Composable pour les STATUS DE PANNE
// ========================================
export function useStatusPanne() {
  const statusPanne = ref([]);
  const loading = ref(false);
  const error = ref(null);

  // Récupérer tous les status actifs
  const getAllStatusPanne = async () => {
    loading.value = true;
    error.value = null;
    
    try {
      const statusRef = collection(db, 'status_panne');
      const q = query(statusRef, where('actif', '==', true));
      const querySnapshot = await getDocs(q);
      
      statusPanne.value = querySnapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data()
      }));
      
      // Trier par ordre
      statusPanne.value.sort((a, b) => (a.ordre || 0) - (b.ordre || 0));
      
      return statusPanne.value;
    } catch (err) {
      console.error('Erreur récupération status panne:', err);
      error.value = err.message;
      throw err;
    } finally {
      loading.value = false;
    }
  };

  // Ajouter un status
  const addStatusPanne = async (data) => {
    loading.value = true;
    error.value = null;
    
    try {
      const docRef = await addDoc(collection(db, 'status_panne'), {
        nom: data.nom,
        code: data.code,
        color: data.color || 'medium',
        ordre: parseInt(data.ordre) || 0,
        actif: true,
        createdAt: Timestamp.now()
      });
      
      const newStatus = {
        id: docRef.id,
        nom: data.nom,
        code: data.code,
        color: data.color || 'medium',
        ordre: parseInt(data.ordre) || 0,
        actif: true
      };
      
      statusPanne.value.push(newStatus);
      statusPanne.value.sort((a, b) => (a.ordre || 0) - (b.ordre || 0));
      
      return newStatus;
    } catch (err) {
      console.error('Erreur ajout status panne:', err);
      error.value = err.message;
      throw err;
    } finally {
      loading.value = false;
    }
  };

  // Modifier un status
  const updateStatusPanne = async (id, data) => {
    loading.value = true;
    error.value = null;
    
    try {
      const docRef = doc(db, 'status_panne', id);
      await updateDoc(docRef, {
        nom: data.nom,
        code: data.code,
        color: data.color || 'medium',
        ordre: parseInt(data.ordre) || 0,
        updatedAt: Timestamp.now()
      });
      
      const index = statusPanne.value.findIndex(s => s.id === id);
      if (index !== -1) {
        statusPanne.value[index] = { 
          ...statusPanne.value[index], 
          nom: data.nom,
          code: data.code,
          color: data.color || 'medium',
          ordre: parseInt(data.ordre) || 0
        };
      }
      
      return statusPanne.value[index];
    } catch (err) {
      console.error('Erreur modification status panne:', err);
      error.value = err.message;
      throw err;
    } finally {
      loading.value = false;
    }
  };

  // Supprimer (désactiver) un status
  const deleteStatusPanne = async (id) => {
    loading.value = true;
    error.value = null;
    
    try {
      const docRef = doc(db, 'status_panne', id);
      await updateDoc(docRef, { 
        actif: false,
        deletedAt: Timestamp.now()
      });
      
      statusPanne.value = statusPanne.value.filter(s => s.id !== id);
    } catch (err) {
      console.error('Erreur suppression status panne:', err);
      error.value = err.message;
      throw err;
    } finally {
      loading.value = false;
    }
  };

  // Obtenir un status par son ID
  const getStatusById = (id) => {
    return statusPanne.value.find(s => s.id === id);
  };

  // Obtenir un status par son code
  const getStatusByCode = (code) => {
    return statusPanne.value.find(s => s.code === code);
  };

  return {
    statusPanne,
    loading,
    error,
    getAllStatusPanne,
    addStatusPanne,
    updateStatusPanne,
    deleteStatusPanne,
    getStatusById,
    getStatusByCode
  };
}

// ========================================
// Composable pour les PANNES (principal)
// ========================================
export function usePannes() {
  const pannes = ref([]);
  const loading = ref(false);
  const error = ref(null);

  // Récupérer les pannes d'une voiture
  const getPannesByVoiture = async (voitureId) => {
    loading.value = true;
    error.value = null;
    
    try {
      const pannesRef = collection(db, 'pannes');
      const q = query(pannesRef, where('voitureId', '==', voitureId));
      const querySnapshot = await getDocs(q);
      
      pannes.value = querySnapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data()
      }));
      
      // Trier par date de création (plus récent d'abord)
      pannes.value.sort((a, b) => {
        const dateA = a.createdAt?.toMillis?.() || 0;
        const dateB = b.createdAt?.toMillis?.() || 0;
        return dateB - dateA;
      });
      
      return pannes.value;
    } catch (err) {
      console.error('Erreur récupération pannes:', err);
      error.value = err.message;
      throw err;
    } finally {
      loading.value = false;
    }
  };

  // Ajouter des pannes pour une voiture
  const addPannesForVoiture = async (voitureId, userId, typesPanneIds, statusPanneId, typesPanneData) => {
    loading.value = true;
    error.value = null;
    
    try {
      const newPannes = [];
      const pannesRef = collection(db, 'pannes');
      
      for (const typePanneId of typesPanneIds) {
        // Trouver les infos du type de panne
        const typePanne = typesPanneData.find(t => t.id === typePanneId);
        
        const panneData = {
          voitureId,
          userId,
          typePanneId,
          typePanneNom: typePanne?.nom || 'Inconnu',
          statusPanneId,
          prix: typePanne?.prix || 0,
          dureeSeconde: typePanne?.dureeSeconde || 0,
          createdAt: Timestamp.now(),
          updatedAt: Timestamp.now()
        };
        
        const docRef = await addDoc(pannesRef, panneData);
        
        newPannes.push({
          id: docRef.id,
          ...panneData
        });
      }
      
      pannes.value.push(...newPannes);
      return newPannes;
    } catch (err) {
      console.error('Erreur ajout pannes:', err);
      error.value = err.message;
      throw err;
    } finally {
      loading.value = false;
    }
  };

  // Mettre à jour le statut d'une panne
  const updatePanneStatus = async (panneId, newStatusId) => {
    loading.value = true;
    error.value = null;
    
    try {
      const docRef = doc(db, 'pannes', panneId);
      await updateDoc(docRef, {
        statusPanneId: newStatusId,
        updatedAt: Timestamp.now()
      });
      
      // Mettre à jour localement
      const index = pannes.value.findIndex(p => p.id === panneId);
      if (index !== -1) {
        pannes.value[index].statusPanneId = newStatusId;
      }
      
      return true;
    } catch (err) {
      console.error('Erreur mise à jour statut:', err);
      error.value = err.message;
      throw err;
    } finally {
      loading.value = false;
    }
  };

  // Supprimer une panne
  const deletePanne = async (panneId) => {
    loading.value = true;
    error.value = null;
    
    try {
      await deleteDoc(doc(db, 'pannes', panneId));
      pannes.value = pannes.value.filter(p => p.id !== panneId);
      return true;
    } catch (err) {
      console.error('Erreur suppression panne:', err);
      error.value = err.message;
      throw err;
    } finally {
      loading.value = false;
    }
  };

  // Calculer le total des pannes
  const getTotalPrix = () => {
    return pannes.value.reduce((total, panne) => total + (panne.prix || 0), 0);
  };

  return {
    pannes,
    loading,
    error,
    getPannesByVoiture,
    addPannesForVoiture,
    updatePanneStatus,
    deletePanne,
    getTotalPrix
  };
}

// ========================================
// Fonctions utilitaires (exportées)
// ========================================
export const formatPrix = (prix) => {
  return new Intl.NumberFormat('fr-MG', {
    style: 'currency',
    currency: 'MGA',
    minimumFractionDigits: 0
  }).format(prix || 0);
};

export const formatDuree = (secondes) => {
  if (!secondes) return '0 min';
  
  const heures = Math.floor(secondes / 3600);
  const minutes = Math.floor((secondes % 3600) / 60);
  
  if (heures > 0) {
    return minutes > 0 ? `${heures}h ${minutes}min` : `${heures}h`;
  }
  return `${minutes} min`;
};

// Couleurs disponibles pour les status
export const COLORS_AVAILABLE = [
  { id: 'primary', nom: 'Bleu', hex: '#3880ff' },
  { id: 'secondary', nom: 'Cyan', hex: '#3dc2ff' },
  { id: 'tertiary', nom: 'Violet', hex: '#5260ff' },
  { id: 'success', nom: 'Vert', hex: '#2dd36f' },
  { id: 'warning', nom: 'Orange', hex: '#ffc409' },
  { id: 'danger', nom: 'Rouge', hex: '#eb445a' },
  { id: 'medium', nom: 'Gris', hex: '#92949c' },
  { id: 'dark', nom: 'Noir', hex: '#222428' }
];

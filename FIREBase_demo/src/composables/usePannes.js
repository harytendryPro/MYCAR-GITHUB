import { ref } from 'vue';
import { 
  collection, 
  addDoc, 
  getDocs, 
  getDoc,
  doc, 
  updateDoc, 
  deleteDoc, 
  query, 
  where, 
  orderBy,
  onSnapshot,
  Timestamp 
} from 'firebase/firestore';
import { db } from '../firebase';

// Constantes pour les statuts (selon votre schéma SQL)
// status ENUM( 'En file d'attente', 'En cours de traitement' , 'Réparé' , 'payer' )
export const STATUS_PANNE = {
  EN_FILE_ATTENTE: "En file d'attente",
  EN_COURS: 'En cours de traitement',
  REPARE: 'Réparé',
  PAYE: 'payer'
};

// status ENUM('en panne' , 'Réparé')
export const STATUS_DETAILLE = {
  EN_PANNE: 'en panne',
  REPARE: 'Réparé'
};

export const COLORS_AVAILABLE = [
  'primary', 'secondary', 'tertiary', 
  'success', 'warning', 'danger'
];

// Fonction pour formater le prix
export const formatPrix = (prix) => {
  if (!prix) return '0 Ar';
  return new Intl.NumberFormat('fr-MG').format(prix) + ' Ar';
};

// Fonction pour formater la duree
export const formatDuree = (secondes) => {
  if (!secondes) return '0s';
  if (secondes < 60) return secondes + 's';
  if (secondes < 3600) return Math.floor(secondes / 60) + 'min';
  const heures = Math.floor(secondes / 3600);
  const minutes = Math.floor((secondes % 3600) / 60);
  return heures + 'h' + (minutes > 0 ? minutes + 'min' : '');
};

// ============================================
// TYPES DE PANNE
// ============================================
export function useTypesPanne() {
  const typesPanne = ref([]);
  const loading = ref(false);
  const error = ref(null);

  const getTypesPanne = async () => {
    loading.value = true;
    error.value = null;
    try {
      // Requête simple sans orderBy pour éviter besoin d'index
      const snapshot = await getDocs(collection(db, 'types_panne'));
      typesPanne.value = snapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data()
      }));
      // Tri côté client
      typesPanne.value.sort((a, b) => {
        const dateA = a.created_at?.toDate?.() || new Date(0);
        const dateB = b.created_at?.toDate?.() || new Date(0);
        return dateB - dateA;
      });
      return typesPanne.value;
    } catch (e) {
      error.value = e.message;
      console.error('Erreur getTypesPanne:', e);
      return [];
    } finally {
      loading.value = false;
    }
  };

  const getTypePanneById = async (id) => {
    try {
      const docSnap = await getDoc(doc(db, 'types_panne', id));
      if (docSnap.exists()) {
        return { id: docSnap.id, ...docSnap.data() };
      }
      return null;
    } catch (e) {
      console.error('Erreur getTypePanneById:', e);
      return null;
    }
  };

  const addTypePanne = async (data) => {
    loading.value = true;
    error.value = null;
    try {
      const docRef = await addDoc(collection(db, 'types_panne'), {
        nom: data.nom,
        description: data.description || '',
        prix_reparation: Number(data.prix_reparation) || 0,
        dureeReparationParSeconde: Number(data.dureeReparationParSeconde) || 0,
        created_at: Timestamp.now()
      });
      return { id: docRef.id, ...data };
    } catch (e) {
      error.value = e.message;
      console.error('Erreur addTypePanne:', e);
      return null;
    } finally {
      loading.value = false;
    }
  };

  const updateTypePanne = async (id, data) => {
    loading.value = true;
    error.value = null;
    try {
      await updateDoc(doc(db, 'types_panne', id), {
        nom: data.nom,
        description: data.description || '',
        prix_reparation: Number(data.prix_reparation) || 0,
        dureeReparationParSeconde: Number(data.dureeReparationParSeconde) || 0
      });
      return true;
    } catch (e) {
      error.value = e.message;
      console.error('Erreur updateTypePanne:', e);
      return false;
    } finally {
      loading.value = false;
    }
  };

  const deleteTypePanne = async (id) => {
    loading.value = true;
    error.value = null;
    try {
      await deleteDoc(doc(db, 'types_panne', id));
      typesPanne.value = typesPanne.value.filter(t => t.id !== id);
      return true;
    } catch (e) {
      error.value = e.message;
      console.error('Erreur deleteTypePanne:', e);
      return false;
    } finally {
      loading.value = false;
    }
  };

  return {
    typesPanne,
    loading,
    error,
    getTypesPanne,
    getTypePanneById,
    addTypePanne,
    updateTypePanne,
    deleteTypePanne
  };
}

// ============================================
// PANNES
// ============================================
export function usePannes() {
  const pannes = ref([]);
  const loading = ref(false);
  const error = ref(null);
  let unsubPannes = null;

  const getPannesByVoiture = async (voitureId) => {
    loading.value = true;
    error.value = null;
    try {
      const q = query(
        collection(db, 'pannes'),
        where('id_voiture', '==', voitureId)
      );
      const snapshot = await getDocs(q);
      pannes.value = snapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data()
      }));
      // Tri côté client
      pannes.value.sort((a, b) => {
        const dateA = a.createdAt?.toDate?.() || new Date(0);
        const dateB = b.createdAt?.toDate?.() || new Date(0);
        return dateB - dateA;
      });
      return pannes.value;
    } catch (e) {
      error.value = e.message;
      console.error('Erreur getPannesByVoiture:', e);
      return [];
    } finally {
      loading.value = false;
    }
  };

  const getPannesByUser = async (userId) => {
    loading.value = true;
    error.value = null;
    try {
      const q = query(
        collection(db, 'pannes'),
        where('id_user', '==', userId)
      );
      const snapshot = await getDocs(q);
      pannes.value = snapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data()
      }));
      // Tri côté client
      pannes.value.sort((a, b) => {
        const dateA = a.createdAt?.toDate?.() || new Date(0);
        const dateB = b.createdAt?.toDate?.() || new Date(0);
        return dateB - dateA;
      });
      return pannes.value;
    } catch (e) {
      error.value = e.message;
      console.error('Erreur getPannesByUser:', e);
      return [];
    } finally {
      loading.value = false;
    }
  };

  const createPanne = async (data) => {
    loading.value = true;
    error.value = null;
    try {
      const docRef = await addDoc(collection(db, 'pannes'), {
        id_user: data.id_user,
        id_voiture: data.id_voiture,
        status: STATUS_PANNE.EN_FILE_ATTENTE,
        createdAt: Timestamp.now()
      });
      return { id: docRef.id, status: STATUS_PANNE.EN_FILE_ATTENTE };
    } catch (e) {
      error.value = e.message;
      console.error('Erreur createPanne:', e);
      return null;
    } finally {
      loading.value = false;
    }
  };

  const updatePanneStatus = async (panneId, status) => {
    loading.value = true;
    error.value = null;
    try {
      await updateDoc(doc(db, 'pannes', panneId), { status });
      return true;
    } catch (e) {
      error.value = e.message;
      console.error('Erreur updatePanneStatus:', e);
      return false;
    } finally {
      loading.value = false;
    }
  };

  const deletePanne = async (panneId) => {
    loading.value = true;
    error.value = null;
    try {
      await deleteDoc(doc(db, 'pannes', panneId));
      return true;
    } catch (e) {
      error.value = e.message;
      console.error('Erreur deletePanne:', e);
      return false;
    } finally {
      loading.value = false;
    }
  };

  // ========== TEMPS RÉEL ==========

  // Écoute en temps réel des pannes d'une voiture
  const listenPannesByVoiture = (voitureId, onChange) => {
    loading.value = true;
    error.value = null;
    stopListeningPannes();

    const q = query(
      collection(db, 'pannes'),
      where('id_voiture', '==', voitureId)
    );

    unsubPannes = onSnapshot(q, (snapshot) => {
      pannes.value = snapshot.docs.map(d => ({
        id: d.id,
        ...d.data()
      }));
      // Tri côté client par date décroissante
      pannes.value.sort((a, b) => {
        const dateA = a.createdAt?.toDate?.() || new Date(0);
        const dateB = b.createdAt?.toDate?.() || new Date(0);
        return dateB - dateA;
      });
      loading.value = false;
      // Callback optionnel quand les données changent
      if (onChange) onChange(pannes.value);
    }, (err) => {
      error.value = err.message;
      console.error('Erreur onSnapshot pannes:', err);
      loading.value = false;
    });
  };

  // Arrêter l'écoute des pannes
  const stopListeningPannes = () => {
    if (unsubPannes) {
      unsubPannes();
      unsubPannes = null;
    }
  };

  return {
    pannes,
    loading,
    error,
    getPannesByVoiture,
    getPannesByUser,
    createPanne,
    updatePanneStatus,
    deletePanne,
    listenPannesByVoiture,
    stopListeningPannes
  };
}

// ============================================
// PANNES DETAILLE
// ============================================
export function usePannesDetaille() {
  const pannesDetaille = ref([]);
  const loading = ref(false);
  const error = ref(null);
  let unsubDetails = null;

  const getDetailsByPanne = async (panneId) => {
    loading.value = true;
    error.value = null;
    try {
      const q = query(
        collection(db, 'pannes_detaille'),
        where('id_pannes', '==', panneId)
      );
      const snapshot = await getDocs(q);
      pannesDetaille.value = snapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data()
      }));
      return pannesDetaille.value;
    } catch (e) {
      error.value = e.message;
      console.error('Erreur getDetailsByPanne:', e);
      return [];
    } finally {
      loading.value = false;
    }
  };

  // Écoute en temps réel des détails d'une panne
  const listenDetailsByPanne = (panneId, onChange) => {
    loading.value = true;
    error.value = null;
    stopListeningDetails();

    const q = query(
      collection(db, 'pannes_detaille'),
      where('id_pannes', '==', panneId)
    );

    unsubDetails = onSnapshot(q, (snapshot) => {
      pannesDetaille.value = snapshot.docs.map(d => ({
        id: d.id,
        ...d.data()
      }));
      loading.value = false;
      if (onChange) onChange(pannesDetaille.value);
    }, (err) => {
      error.value = err.message;
      console.error('Erreur onSnapshot pannes_detaille:', err);
      loading.value = false;
    });
  };

  // Arrêter l'écoute des détails
  const stopListeningDetails = () => {
    if (unsubDetails) {
      unsubDetails();
      unsubDetails = null;
    }
  };

  const addPanneDetaille = async (data) => {
    loading.value = true;
    error.value = null;
    try {
      const docRef = await addDoc(collection(db, 'pannes_detaille'), {
        id_pannes: data.id_pannes,
        id_typePanne: data.id_typePanne,
        status: STATUS_DETAILLE.EN_PANNE
      });
      return { id: docRef.id, ...data, status: STATUS_DETAILLE.EN_PANNE };
    } catch (e) {
      error.value = e.message;
      console.error('Erreur addPanneDetaille:', e);
      return null;
    } finally {
      loading.value = false;
    }
  };

  const updateDetailleStatus = async (detailleId, status) => {
    try {
      await updateDoc(doc(db, 'pannes_detaille', detailleId), { status });
      return true;
    } catch (e) {
      console.error('Erreur updateDetailleStatus:', e);
      return false;
    }
  };

  const deleteDetaille = async (detailleId) => {
    try {
      await deleteDoc(doc(db, 'pannes_detaille', detailleId));
      return true;
    } catch (e) {
      console.error('Erreur deleteDetaille:', e);
      return false;
    }
  };

  return {
    pannesDetaille,
    loading,
    error,
    getDetailsByPanne,
    listenDetailsByPanne,
    stopListeningDetails,
    addPanneDetaille,
    updateDetailleStatus,
    deleteDetaille
  };
}

// Compatibilite avec ancien code
export function useStatusPanne() {
  return {
    STATUS_PANNE,
    STATUS_DETAILLE,
    getStatusLabel: (status) => {
      const labels = {
        [STATUS_PANNE.EN_FILE_ATTENTE]: "En file d'attente",
        [STATUS_PANNE.EN_COURS]: 'En cours de traitement',
        [STATUS_PANNE.REPARE]: 'Réparé',
        [STATUS_PANNE.PAYE]: 'Payé',
        [STATUS_DETAILLE.EN_PANNE]: 'En panne',
        [STATUS_DETAILLE.REPARE]: 'Réparé'
      };
      return labels[status] || status;
    },
    getStatusColor: (status) => {
      const colors = {
        [STATUS_PANNE.EN_FILE_ATTENTE]: 'medium',
        [STATUS_PANNE.EN_COURS]: 'warning',
        [STATUS_PANNE.REPARE]: 'success',
        [STATUS_PANNE.PAYE]: 'primary',
        [STATUS_DETAILLE.EN_PANNE]: 'danger',
        [STATUS_DETAILLE.REPARE]: 'success'
      };
      return colors[status] || 'medium';
    }
  };
}

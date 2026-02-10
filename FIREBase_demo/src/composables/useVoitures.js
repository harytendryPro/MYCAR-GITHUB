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

export function useVoitures() {
  const voitures = ref([]);
  const currentVoiture = ref(null);
  const loading = ref(false);
  const error = ref(null);
  let unsubVoitures = null;
  let unsubVoiture = null;

  // Recuperer toutes les voitures d'un utilisateur
  const getVoituresByUser = async (userId) => {
    loading.value = true;
    error.value = null;
    try {
      // Requête simple sans orderBy pour éviter besoin d'index composite
      const q = query(
        collection(db, 'voitures'),
        where('id_user', '==', userId)
      );
      const snapshot = await getDocs(q);
      voitures.value = snapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data()
      }));
      // Tri côté client
      voitures.value.sort((a, b) => {
        const dateA = a.created_at?.toDate?.() || new Date(0);
        const dateB = b.created_at?.toDate?.() || new Date(0);
        return dateB - dateA;
      });
      return voitures.value;
    } catch (e) {
      error.value = e.message;
      console.error('Erreur getVoituresByUser:', e);
      return [];
    } finally {
      loading.value = false;
    }
  };

  // Recuperer une voiture par ID
  const getVoitureById = async (voitureId) => {
    loading.value = true;
    error.value = null;
    try {
      const docRef = doc(db, 'voitures', voitureId);
      const docSnap = await getDoc(docRef);
      if (docSnap.exists()) {
        currentVoiture.value = { id: docSnap.id, ...docSnap.data() };
        return currentVoiture.value;
      }
      currentVoiture.value = null;
      return null;
    } catch (e) {
      error.value = e.message;
      console.error('Erreur getVoitureById:', e);
      return null;
    } finally {
      loading.value = false;
    }
  };

  // Ajouter une nouvelle voiture
  const addVoiture = async (voitureData) => {
    loading.value = true;
    error.value = null;
    try {
      const docRef = await addDoc(collection(db, 'voitures'), {
        marque: voitureData.marque,
        modele: voitureData.modele,
        immatriculation: voitureData.immatriculation,
        id_user: voitureData.id_user,
        en_reparation: false,
        created_at: Timestamp.now()
      });
      return { id: docRef.id, ...voitureData, en_reparation: false };
    } catch (e) {
      error.value = e.message;
      console.error('Erreur addVoiture:', e);
      return null;
    } finally {
      loading.value = false;
    }
  };

  // Mettre a jour une voiture
  const updateVoiture = async (voitureId, updates) => {
    loading.value = true;
    error.value = null;
    try {
      const docRef = doc(db, 'voitures', voitureId);
      await updateDoc(docRef, updates);
      return true;
    } catch (e) {
      error.value = e.message;
      console.error('Erreur updateVoiture:', e);
      return false;
    } finally {
      loading.value = false;
    }
  };

  // Definir le statut en_reparation
  const setEnReparation = async (voitureId, enReparation) => {
    return await updateVoiture(voitureId, { en_reparation: enReparation });
  };

  // Supprimer une voiture
  const deleteVoiture = async (voitureId) => {
    loading.value = true;
    error.value = null;
    try {
      await deleteDoc(doc(db, 'voitures', voitureId));
      voitures.value = voitures.value.filter(v => v.id !== voitureId);
      return true;
    } catch (e) {
      error.value = e.message;
      console.error('Erreur deleteVoiture:', e);
      return false;
    } finally {
      loading.value = false;
    }
  };

  // ========== TEMPS RÉEL ==========

  // Écoute en temps réel de la liste des voitures d'un utilisateur
  const listenVoituresByUser = (userId) => {
    loading.value = true;
    error.value = null;
    stopListeningVoitures();

    const q = query(
      collection(db, 'voitures'),
      where('id_user', '==', userId)
    );

    unsubVoitures = onSnapshot(q, (snapshot) => {
      voitures.value = snapshot.docs.map(d => ({
        id: d.id,
        ...d.data()
      }));
      // Tri côté client par date décroissante
      voitures.value.sort((a, b) => {
        const dateA = a.created_at?.toDate?.() || new Date(0);
        const dateB = b.created_at?.toDate?.() || new Date(0);
        return dateB - dateA;
      });
      loading.value = false;
    }, (err) => {
      error.value = err.message;
      console.error('Erreur onSnapshot voitures:', err);
      loading.value = false;
    });
  };

  // Écoute en temps réel d'une seule voiture par ID
  const listenVoitureById = (voitureId) => {
    loading.value = true;
    error.value = null;
    stopListeningVoiture();

    const docRef = doc(db, 'voitures', voitureId);
    unsubVoiture = onSnapshot(docRef, (docSnap) => {
      if (docSnap.exists()) {
        currentVoiture.value = { id: docSnap.id, ...docSnap.data() };
      } else {
        currentVoiture.value = null;
      }
      loading.value = false;
    }, (err) => {
      error.value = err.message;
      console.error('Erreur onSnapshot voiture:', err);
      loading.value = false;
    });
  };

  // Arrêter l'écoute de la liste
  const stopListeningVoitures = () => {
    if (unsubVoitures) {
      unsubVoitures();
      unsubVoitures = null;
    }
  };

  // Arrêter l'écoute d'une voiture
  const stopListeningVoiture = () => {
    if (unsubVoiture) {
      unsubVoiture();
      unsubVoiture = null;
    }
  };

  // Arrêter toutes les écoutes
  const stopAllListeners = () => {
    stopListeningVoitures();
    stopListeningVoiture();
  };

  return {
    voitures,
    currentVoiture,
    loading,
    error,
    getVoituresByUser,
    getVoitureById,
    addVoiture,
    updateVoiture,
    setEnReparation,
    deleteVoiture,
    listenVoituresByUser,
    listenVoitureById,
    stopListeningVoitures,
    stopListeningVoiture,
    stopAllListeners
  };
}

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

export function useVoitures() {
  const voitures = ref([]);
  const loading = ref(false);
  const error = ref(null);

  // Récupérer toutes les voitures d'un utilisateur
  const getVoituresByUser = async (userId) => {
    loading.value = true;
    error.value = null;
    
    try {
      const voituresRef = collection(db, 'voitures');
      const q = query(
        voituresRef, 
        where('userId', '==', userId)
      );
      
      const querySnapshot = await getDocs(q);
      voitures.value = querySnapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data()
      }))
      // Trier côté client au lieu de Firestore
      .sort((a, b) => {
        const dateA = a.createdAt?.toMillis() || 0;
        const dateB = b.createdAt?.toMillis() || 0;
        return dateB - dateA; // Plus récent en premier
      });
      
      return voitures.value;
    } catch (err) {
      error.value = 'Erreur lors du chargement des voitures.';
      console.error('Erreur getVoituresByUser:', err);
      throw err;
    } finally {
      loading.value = false;
    }
  };

  // Ajouter une nouvelle voiture
  const addVoiture = async (userId, voitureData) => {
    loading.value = true;
    error.value = null;

    try {
      const voituresRef = collection(db, 'voitures');
      const newVoiture = {
        userId: userId,
        marque: voitureData.marque,
        modele: voitureData.modele,
        annee: parseInt(voitureData.annee),
        createdAt: Timestamp.now()
      };

      const docRef = await addDoc(voituresRef, newVoiture);
      
      const addedVoiture = {
        id: docRef.id,
        ...newVoiture
      };

      voitures.value.unshift(addedVoiture);
      return addedVoiture;
    } catch (err) {
      error.value = 'Erreur lors de l\'ajout de la voiture.';
      console.error('Erreur addVoiture:', err);
      throw err;
    } finally {
      loading.value = false;
    }
  };

  // Modifier une voiture existante
  const updateVoiture = async (voitureId, voitureData) => {
    loading.value = true;
    error.value = null;

    try {
      const voitureRef = doc(db, 'voitures', voitureId);
      const updateData = {
        marque: voitureData.marque,
        modele: voitureData.modele,
        annee: parseInt(voitureData.annee),
        updatedAt: Timestamp.now()
      };

      await updateDoc(voitureRef, updateData);

      // Mettre à jour dans le tableau local
      const index = voitures.value.findIndex(v => v.id === voitureId);
      if (index !== -1) {
        voitures.value[index] = {
          ...voitures.value[index],
          ...updateData
        };
      }

      return voitures.value[index];
    } catch (err) {
      error.value = 'Erreur lors de la modification de la voiture.';
      console.error('Erreur updateVoiture:', err);
      throw err;
    } finally {
      loading.value = false;
    }
  };

  // Supprimer une voiture
  const deleteVoiture = async (voitureId) => {
    loading.value = true;
    error.value = null;

    try {
      const voitureRef = doc(db, 'voitures', voitureId);
      await deleteDoc(voitureRef);

      // Retirer du tableau local
      voitures.value = voitures.value.filter(v => v.id !== voitureId);
      
      return true;
    } catch (err) {
      error.value = 'Erreur lors de la suppression de la voiture.';
      console.error('Erreur deleteVoiture:', err);
      throw err;
    } finally {
      loading.value = false;
    }
  };

  return {
    voitures,
    loading,
    error,
    getVoituresByUser,
    addVoiture,
    updateVoiture,
    deleteVoiture
  };
}

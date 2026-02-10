import { ref, onUnmounted } from 'vue';
import {
  collection,
  doc,
  updateDoc,
  deleteDoc,
  onSnapshot,
  query,
  orderBy
} from 'firebase/firestore';
import { db } from '../firebase';

export function useUsers() {
  const users = ref([]);
  const loading = ref(false);
  const error = ref(null);
  let unsubscribe = null;

  // Écoute en temps réel de la collection users via onSnapshot
  const listenUsers = () => {
    loading.value = true;
    error.value = null;

    try {
      const q = query(collection(db, 'users'));
      unsubscribe = onSnapshot(q, (snapshot) => {
        users.value = snapshot.docs.map(d => ({
          id: d.id,
          ...d.data()
        }));
        // Tri côté client par createdAt décroissant
        users.value.sort((a, b) => {
          const dateA = a.createdAt?.toDate?.() || new Date(0);
          const dateB = b.createdAt?.toDate?.() || new Date(0);
          return dateB - dateA;
        });
        loading.value = false;
      }, (err) => {
        error.value = err.message;
        console.error('Erreur onSnapshot users:', err);
        loading.value = false;
      });
    } catch (e) {
      error.value = e.message;
      console.error('Erreur listenUsers:', e);
      loading.value = false;
    }
  };

  // Arrêter l'écoute
  const stopListening = () => {
    if (unsubscribe) {
      unsubscribe();
      unsubscribe = null;
    }
  };

  // Mettre à jour un utilisateur
  const updateUser = async (userId, updates) => {
    error.value = null;
    try {
      const docRef = doc(db, 'users', userId);
      await updateDoc(docRef, updates);
      return true;
    } catch (e) {
      error.value = e.message;
      console.error('Erreur updateUser:', e);
      return false;
    }
  };

  // Supprimer un utilisateur (document Firestore uniquement)
  const deleteUser = async (userId) => {
    error.value = null;
    try {
      await deleteDoc(doc(db, 'users', userId));
      return true;
    } catch (e) {
      error.value = e.message;
      console.error('Erreur deleteUser:', e);
      return false;
    }
  };

  return {
    users,
    loading,
    error,
    listenUsers,
    stopListening,
    updateUser,
    deleteUser
  };
}

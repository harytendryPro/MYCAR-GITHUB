import { ref, computed } from 'vue';
import { 
  createUserWithEmailAndPassword, 
  signInWithEmailAndPassword, 
  signOut,
  updateProfile,
  onAuthStateChanged
} from 'firebase/auth';
import { doc, setDoc, getDoc, Timestamp } from 'firebase/firestore';
import { auth, db } from '../firebase';

const user = ref(null);
const userProfile = ref(null);
const error = ref(null);
const loading = ref(false);
const authReady = ref(false);

// Écouter les changements d'état d'authentification
onAuthStateChanged(auth, async (currentUser) => {
  user.value = currentUser;
  if (currentUser) {
    // Charger le profil utilisateur depuis Firestore
    await loadUserProfile(currentUser.uid);
  } else {
    userProfile.value = null;
  }
  authReady.value = true;
});

// Charger le profil utilisateur depuis Firestore
const loadUserProfile = async (userId) => {
  try {
    const userDocRef = doc(db, 'users', userId);
    const userDoc = await getDoc(userDocRef);
    if (userDoc.exists()) {
      userProfile.value = userDoc.data();
    }
  } catch (err) {
    console.error('Erreur chargement profil:', err);
  }
};

export function useAuth() {
  // Inscription avec email et mot de passe
  const signup = async (email, password, displayName, contact) => {
    error.value = null;
    loading.value = true;

    try {
      const userCredential = await createUserWithEmailAndPassword(auth, email, password);
      
      // Mettre à jour le profil Firebase Auth avec le nom d'utilisateur
      if (displayName) {
        await updateProfile(userCredential.user, {
          displayName: displayName
        });
      }

      // Sauvegarder les informations supplémentaires dans Firestore
      const userDocRef = doc(db, 'users', userCredential.user.uid);
      await setDoc(userDocRef, {
        uid: userCredential.user.uid,
        username: displayName,
        email: email,
        contact: contact || '',
        createdAt: Timestamp.now()
      });

      userProfile.value = {
        username: displayName,
        email: email,
        contact: contact
      };
      
      user.value = auth.currentUser;
      return userCredential.user;
    } catch (err) {
      error.value = getErrorMessage(err.code);
      throw err;
    } finally {
      loading.value = false;
    }
  };

  // Connexion avec email et mot de passe
  const signin = async (email, password) => {
    error.value = null;
    loading.value = true;

    try {
      const userCredential = await signInWithEmailAndPassword(auth, email, password);
      user.value = userCredential.user;
      return userCredential.user;
    } catch (err) {
      error.value = getErrorMessage(err.code);
      throw err;
    } finally {
      loading.value = false;
    }
  };

  // Déconnexion
  const logout = async () => {
    error.value = null;
    loading.value = true;

    try {
      await signOut(auth);
      user.value = null;
      userProfile.value = null;
    } catch (err) {
      error.value = getErrorMessage(err.code);
      throw err;
    } finally {
      loading.value = false;
    }
  };

  // Messages d'erreur en français
  const getErrorMessage = (errorCode) => {
    const errorMessages = {
      'auth/email-already-in-use': 'Cette adresse email est déjà utilisée.',
      'auth/invalid-email': 'Adresse email invalide.',
      'auth/operation-not-allowed': 'Opération non autorisée.',
      'auth/weak-password': 'Le mot de passe doit contenir au moins 6 caractères.',
      'auth/user-disabled': 'Ce compte a été désactivé.',
      'auth/user-not-found': 'Aucun compte ne correspond à cet email.',
      'auth/wrong-password': 'Mot de passe incorrect.',
      'auth/invalid-credential': 'Identifiants invalides.',
      'auth/too-many-requests': 'Trop de tentatives. Réessayez plus tard.'
    };

    return errorMessages[errorCode] || 'Une erreur est survenue. Veuillez réessayer.';
  };

  // État de l'utilisateur
  const isAuthenticated = computed(() => !!user.value);
  const userName = computed(() => user.value?.displayName || userProfile.value?.username || user.value?.email || 'Utilisateur');
  const userContact = computed(() => userProfile.value?.contact || '');

  return {
    user,
    userProfile,
    error,
    loading,
    authReady,
    isAuthenticated,
    userName,
    userContact,
    signup,
    signin,
    logout
  };
}

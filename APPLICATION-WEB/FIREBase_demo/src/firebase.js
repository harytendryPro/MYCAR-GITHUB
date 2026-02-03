import { initializeApp } from 'firebase/app';
import { getAuth } from 'firebase/auth';
import { getFirestore } from 'firebase/firestore';

// Configuration Firebase
const firebaseConfig = {
  apiKey: "AIzaSyB5y46jMVplbYBrw1m2ATrliqA_QBR8E5s",
  authDomain: "applimobile-mycar.firebaseapp.com",
  projectId: "applimobile-mycar",
  storageBucket: "applimobile-mycar.firebasestorage.app",
  messagingSenderId: "545577129159",
  appId: "1:545577129159:web:7eef31497b551b6c181ae2",
  measurementId: "G-793DKNS839"
};

// Initialiser Firebase
const app = initializeApp(firebaseConfig);

// Initialiser Firebase Authentication
const auth = getAuth(app);

// Initialiser Firestore Database
const db = getFirestore(app);

export { auth, db };
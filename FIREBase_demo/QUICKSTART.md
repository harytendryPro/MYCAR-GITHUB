# 🎯 DÉMARRAGE RAPIDE - 5 MINUTES

## ✅ CE QUI EST DÉJÀ FAIT

Votre application Ionic + Vue.js + Firebase est **prête** !
Tous les fichiers sont créés et configurés.

## 🔥 CONFIGURATION FIREBASE (OBLIGATOIRE)

### Étape 1 : Créer un projet Firebase (2 min)

1. Allez sur : https://console.firebase.google.com/
2. Cliquez sur **"Ajouter un projet"**
3. Nom du projet : `firebase-auth-app` (ou autre)
4. Cliquez sur **"Continuer"** → **"Créer un projet"**

### Étape 2 : Activer l'authentification (1 min)

1. Menu gauche → **"Authentication"**
2. Cliquez sur **"Get started"**
3. Onglet **"Sign-in method"**
4. Cliquez sur **"Email/Password"**
5. Activez le premier toggle
6. Cliquez sur **"Enregistrer"**

### Étape 3 : Obtenir la configuration (1 min)

1. Cliquez sur l'icône **⚙️** (Paramètres du projet)
2. Faites défiler vers le bas
3. Cliquez sur l'icône **`</>`** (Web)
4. Donnez un nom : `Mon App`
5. Cliquez sur **"Enregistrer l'application"**
6. **COPIEZ** le bloc `firebaseConfig` qui s'affiche

### Étape 4 : Configurer votre app (30 sec)

1. Ouvrez le fichier : `src/firebase.js`
2. Remplacez les valeurs `VOTRE_XXX` par votre vraie configuration
3. Sauvegardez le fichier

**Exemple de ce que vous devez coller :**

```javascript
const firebaseConfig = {
  apiKey: "AIzaSyB8xK...",  // Votre vraie clé
  authDomain: "mon-projet.firebaseapp.com",
  projectId: "mon-projet",
  storageBucket: "mon-projet.appspot.com",
  messagingSenderId: "123456789",
  appId: "1:123456789:web:abc..."
};
```

## 🚀 LANCER L'APPLICATION

Le serveur est déjà lancé ! 
Allez sur : **http://localhost:8100**

Si le serveur n'est pas lancé :
```bash
npm run dev
```

## 🧪 TESTER L'APPLICATION

### Test 1 : Inscription
1. Sur la page de connexion, cliquez sur **"S'inscrire"**
2. Remplissez :
   - Nom : `Tendry`
   - Email : `tendry@test.com`
   - Mot de passe : `123456`
   - Confirmation : `123456`
3. Cliquez sur **"S'inscrire"**
4. ✅ Vous devriez voir : **"Bienvenue Tendry"**

### Test 2 : Vérifier dans Firebase
1. Allez dans Firebase Console
2. Menu **"Authentication"**
3. ✅ Vous devriez voir votre utilisateur

### Test 3 : Déconnexion et reconnexion
1. Cliquez sur l'icône de déconnexion (en haut à droite)
2. Confirmez
3. Reconnectez-vous avec les mêmes identifiants
4. ✅ Vous êtes redirigé vers l'accueil

## 📁 STRUCTURE DES FICHIERS

```
src/
├── firebase.js              ← À CONFIGURER !
├── composables/
│   └── useAuth.js          (Logique authentification)
├── router/
│   └── index.js            (Routes protégées)
├── views/
│   ├── SignupPage.vue      (Inscription)
│   ├── LoginPage.vue       (Connexion)
│   └── HomePage.vue        (Accueil "Bienvenue")
├── App.vue
└── main.js
```

## 🎨 FONCTIONNALITÉS INCLUSES

✅ Inscription avec email/mot de passe  
✅ Connexion  
✅ Déconnexion  
✅ Protection des routes (si non connecté → /login)  
✅ Page d'accueil personnalisée : "Bienvenue [nom]"  
✅ Validation des formulaires  
✅ Messages d'erreur en français  
✅ Loading states  
✅ Confirmation de déconnexion  
✅ Avatar avec initiale  

## 🐛 PROBLÈMES FRÉQUENTS

### ❌ "Firebase: Error (auth/invalid-api-key)"
→ Vous n'avez pas configuré `src/firebase.js` avec votre vraie config

### ❌ "Email already in use"
→ L'email existe déjà, utilisez un autre email ou connectez-vous

### ❌ "Weak password"
→ Le mot de passe doit avoir minimum 6 caractères

### ❌ La page ne charge pas
→ Lancez `npm run dev` et allez sur http://localhost:8100

## 📚 DOCUMENTATION COMPLÈTE

Pour plus de détails, voir le fichier **README.md**

## ✅ CHECKLIST

- [ ] Projet Firebase créé
- [ ] Authentification Email/Password activée
- [ ] Configuration copiée dans `src/firebase.js`
- [ ] Application lancée (`npm run dev`)
- [ ] Test d'inscription réussi
- [ ] Utilisateur visible dans Firebase Console

## 🎉 C'EST TOUT !

Votre application est prête à fonctionner.
Il ne vous reste plus qu'à configurer Firebase dans `src/firebase.js` !

---

## 🔄 PROCHAINES ÉTAPES (TODO)

ÉTAPE 2 : Liste des voitures de l'user (CRUD)
ÉTAPE 3 : Décrire une panne (CRUD)
ÉTAPE 4 : Notifications de réparations
ÉTAPE 5 : Paiement

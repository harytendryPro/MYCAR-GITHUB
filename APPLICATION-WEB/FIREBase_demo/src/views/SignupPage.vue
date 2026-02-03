<template>
  <ion-page>
    <ion-header>
      <ion-toolbar color="primary">
        <ion-title>Inscription</ion-title>
      </ion-toolbar>
    </ion-header>

    <ion-content :fullscreen="true" class="ion-padding">
      <div class="auth-container">
        <ion-card>
          <ion-card-header>
            <ion-card-title>Créer un compte</ion-card-title>
            <ion-card-subtitle>Rejoignez-nous aujourd'hui</ion-card-subtitle>
          </ion-card-header>

          <ion-card-content>
            <form @submit.prevent="handleSignup">
              <!-- Nom d'utilisateur -->
              <ion-item>
                <ion-label position="floating">Nom d'utilisateur</ion-label>
                <ion-input
                  v-model="displayName"
                  type="text"
                  required
                  placeholder="Entrez votre nom"
                ></ion-input>
              </ion-item>

              <!-- Email -->
              <ion-item>
                <ion-label position="floating">Email</ion-label>
                <ion-input
                  v-model="email"
                  type="email"
                  required
                  placeholder="exemple@email.com"
                ></ion-input>
              </ion-item>

              <!-- Contact (téléphone) -->
              <ion-item>
                <ion-label position="floating">Contact (téléphone)</ion-label>
                <ion-input
                  v-model="contact"
                  type="tel"
                  required
                  placeholder="Ex: 034 00 000 00"
                ></ion-input>
              </ion-item>

              <!-- Mot de passe -->
              <ion-item>
                <ion-label position="floating">Mot de passe</ion-label>
                <ion-input
                  v-model="password"
                  type="password"
                  required
                  placeholder="Minimum 6 caractères"
                ></ion-input>
              </ion-item>

              <!-- Confirmation mot de passe -->
              <ion-item>
                <ion-label position="floating">Confirmer le mot de passe</ion-label>
                <ion-input
                  v-model="confirmPassword"
                  type="password"
                  required
                  placeholder="Retapez votre mot de passe"
                ></ion-input>
              </ion-item>

              <!-- Message d'erreur -->
              <ion-text color="danger" v-if="error">
                <p class="error-message">{{ error }}</p>
              </ion-text>

              <ion-text color="danger" v-if="localError">
                <p class="error-message">{{ localError }}</p>
              </ion-text>

              <!-- Bouton d'inscription -->
              <ion-button
                expand="block"
                type="submit"
                :disabled="loading"
                class="ion-margin-top"
              >
                <ion-spinner name="crescent" v-if="loading"></ion-spinner>
                <span v-else>S'inscrire</span>
              </ion-button>
            </form>

            <!-- Lien vers connexion -->
            <div class="ion-text-center ion-margin-top">
              <ion-text>
                Vous avez déjà un compte ?
                <router-link to="/login" class="link">Se connecter</router-link>
              </ion-text>
            </div>
          </ion-card-content>
        </ion-card>
      </div>
    </ion-content>
  </ion-page>
</template>

<script setup>
import { ref } from 'vue';
import { useRouter } from 'vue-router';
import {
  IonPage,
  IonHeader,
  IonToolbar,
  IonTitle,
  IonContent,
  IonCard,
  IonCardHeader,
  IonCardTitle,
  IonCardSubtitle,
  IonCardContent,
  IonItem,
  IonLabel,
  IonInput,
  IonButton,
  IonText,
  IonSpinner,
  alertController
} from '@ionic/vue';
import { useAuth } from '../composables/useAuth';

const router = useRouter();
const { signup, error, loading } = useAuth();

const displayName = ref('');
const email = ref('');
const contact = ref('');
const password = ref('');
const confirmPassword = ref('');
const localError = ref('');

const handleSignup = async () => {
  localError.value = '';

  // Validation locale
  if (!displayName.value.trim()) {
    localError.value = 'Le nom d\'utilisateur est requis.';
    return;
  }

  if (!contact.value.trim()) {
    localError.value = 'Le numéro de contact est requis.';
    return;
  }

  if (password.value !== confirmPassword.value) {
    localError.value = 'Les mots de passe ne correspondent pas.';
    return;
  }

  if (password.value.length < 6) {
    localError.value = 'Le mot de passe doit contenir au moins 6 caractères.';
    return;
  }

  try {
    await signup(email.value, password.value, displayName.value, contact.value);
    
    // Afficher un message de succès
    const alert = await alertController.create({
      header: 'Succès',
      message: 'Votre compte a été créé avec succès !',
      buttons: ['OK']
    });
    await alert.present();

    // Rediriger vers la page d'accueil
    router.push('/home');
  } catch (err) {
    console.error('Erreur lors de l\'inscription:', err);
  }
};
</script>

<style scoped>
.auth-container {
  display: flex;
  justify-content: center;
  align-items: center;
  min-height: 100%;
  padding: 20px;
}

ion-card {
  width: 100%;
  max-width: 500px;
}

.error-message {
  margin-top: 10px;
  font-size: 14px;
}

.link {
  color: var(--ion-color-primary);
  text-decoration: none;
  font-weight: 500;
}

.link:hover {
  text-decoration: underline;
}
</style>

<template>
  <ion-page>
    <ion-header>
      <ion-toolbar color="primary">
        <ion-title>Connexion</ion-title>
      </ion-toolbar>
    </ion-header>

    <ion-content :fullscreen="true" class="ion-padding">
      <div class="auth-container">
        <ion-card>
          <ion-card-header>
            <ion-card-title>Se connecter</ion-card-title>
            <ion-card-subtitle>Accédez à votre compte</ion-card-subtitle>
          </ion-card-header>

          <ion-card-content>
            <!-- Info compte de test -->
            <ion-note color="primary" class="ion-padding">
              <p style="margin: 5px 0; font-size: 0.9em;">
                💡 Compte de test pré-rempli pour faciliter la démo
              </p>
            </ion-note>

            <form @submit.prevent="handleSignin">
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

              <!-- Mot de passe -->
              <ion-item>
                <ion-label position="floating">Mot de passe</ion-label>
                <ion-input
                  v-model="password"
                  type="password"
                  required
                  placeholder="Votre mot de passe"
                ></ion-input>
              </ion-item>

              <!-- Message d'erreur -->
              <ion-text color="danger" v-if="error">
                <p class="error-message">{{ error }}</p>
              </ion-text>

              <!-- Bouton de connexion -->
              <ion-button
                expand="block"
                type="submit"
                :disabled="loading"
                class="ion-margin-top"
              >
                <ion-spinner name="crescent" v-if="loading"></ion-spinner>
                <span v-else>Se connecter</span>
              </ion-button>
            </form>

            <!-- Lien vers inscription -->
            <div class="ion-text-center ion-margin-top">
              <ion-text>
                Pas encore de compte ?
                <router-link to="/signup" class="link">S'inscrire</router-link>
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
  IonNote,
  alertController
} from '@ionic/vue';
import { useAuth } from '../composables/useAuth';

const router = useRouter();
const { signin, error, loading } = useAuth();

// Identifiants par défaut (suggestion)
const email = ref('harytendry.pro@gmail.com');
const password = ref('tendryrak87');

const handleSignin = async () => {
  try {
    await signin(email.value, password.value);
    
    // Afficher un message de succès
    const alert = await alertController.create({
      header: 'Bienvenue',
      message: 'Connexion réussie !',
      buttons: ['OK']
    });
    await alert.present();

    // Rediriger vers la page d'accueil
    router.push('/home');
  } catch (err) {
    console.error('Erreur lors de la connexion:', err);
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

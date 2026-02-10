<template>
  <ion-page>
    <ion-content :fullscreen="true" class="auth-content">
      <div class="auth-wrapper">
        <div class="header-section">
          <h1>Créer <span class="highlight">un Compte</span></h1>
          <p>Commencez votre aventure</p>
        </div>

        <form @submit.prevent="handleSignup" class="auth-form">
          
          <!-- Nom d'utilisateur -->
          <div class="input-group">
            <ion-icon :icon="personOutline" class="input-icon"></ion-icon>
            <input 
              v-model="displayName" 
              type="text" 
              placeholder="Nom d'utilisateur" 
              required
              class="custom-input"
            />
          </div>

          <!-- Email -->
          <div class="input-group">
            <ion-icon :icon="mailOutline" class="input-icon"></ion-icon>
            <input 
              v-model="email" 
              type="email" 
              placeholder="Email" 
              required
              class="custom-input"
            />
          </div>

          <!-- Contact -->
          <div class="input-group">
            <ion-icon :icon="callOutline" class="input-icon"></ion-icon>
            <input 
              v-model="contact" 
              type="tel" 
              placeholder="Contact (ex: 034...)" 
              required
              class="custom-input"
            />
          </div>

          <!-- Mot de passe -->
          <div class="input-group">
            <ion-icon :icon="lockClosedOutline" class="input-icon"></ion-icon>
            <input 
              v-model="password" 
              :type="showPassword ? 'text' : 'password'" 
              placeholder="Mot de passe" 
              required
              class="custom-input"
            />
            <ion-icon 
              :icon="showPassword ? eyeOffOutline : eyeOutline" 
              class="password-toggle"
              @click="showPassword = !showPassword"
            ></ion-icon>
          </div>

          <!-- Confirmer Mot de passe -->
          <div class="input-group">
            <ion-icon :icon="lockClosedOutline" class="input-icon"></ion-icon>
            <input 
              v-model="confirmPassword" 
              :type="showConfirmPassword ? 'text' : 'password'" 
              placeholder="Confirmer mot de passe" 
              required
              class="custom-input"
            />
            <ion-icon 
              :icon="showConfirmPassword ? eyeOffOutline : eyeOutline" 
              class="password-toggle"
              @click="showConfirmPassword = !showConfirmPassword"
            ></ion-icon>
          </div>
          
          <div v-if="error || localError" class="error-text">
            {{ error || localError }}
          </div>

          <button type="submit" class="submit-btn" :disabled="loading">
            <ion-spinner v-if="loading" name="crescent"></ion-spinner>
            <span v-else>Continuer</span>
          </button>
        </form>

        <div class="divider">
          <span>ou s'inscrire avec</span>
        </div>

        <div class="social-login">
          <button class="social-btn"><ion-icon :icon="logoGoogle"></ion-icon></button>
          <button class="social-btn"><ion-icon :icon="logoFacebook"></ion-icon></button>
          <button class="social-btn"><ion-icon :icon="logoApple"></ion-icon></button>
        </div>

        <div class="footer-link">
          <p>Déjà un compte ? <span class="highlight-link" @click="router.push('/login')">Se connecter</span></p>
        </div>
      </div>
    </ion-content>
  </ion-page>
</template>

<script setup>
import { ref } from 'vue';
import { useRouter } from 'vue-router';
import {
  IonPage,
  IonContent,
  IonSpinner,
  IonIcon
} from '@ionic/vue';
import { 
  personOutline,
  mailOutline, 
  callOutline,
  lockClosedOutline, 
  eyeOutline, 
  eyeOffOutline,
  logoGoogle,
  logoFacebook,
  logoApple
} from 'ionicons/icons';
import { useAuth } from '../composables/useAuth';

const router = useRouter();
const { signup, loading, error } = useAuth();

const displayName = ref('');
const email = ref('');
const contact = ref('');
const password = ref('');
const confirmPassword = ref('');
const showPassword = ref(false);
const showConfirmPassword = ref(false);
const localError = ref('');

const handleSignup = async () => {
  localError.value = null;
  if (!displayName.value.trim()) {
    localError.value = 'Le nom d\'utilisateur est requis.';
    return;
  }
  if (!contact.value.trim()) {
    localError.value = 'Le numéro de contact est requis.';
    return;
  }
  if (password.value !== confirmPassword.value) {
    localError.value = 'Les mots de passe ne correspondent pas';
    return;
  }
  if (password.value.length < 6) {
    localError.value = 'Le mot de passe doit contenir au moins 6 caractères.';
    return;
  }
  
  try {
    await signup(email.value, password.value, displayName.value, contact.value);
    router.push('/voitures');
  } catch (err) {
    console.error(err);
  }
};
</script>

<style scoped>
/* Typographie et Couleurs (Same as Login) */
.auth-content {
  --background: #000000;
  --color: #ffffff;
  font-family: 'Segoe UI', sans-serif;
}

.auth-wrapper {
  display: flex;
  flex-direction: column;
  padding: 40px 24px;
  height: 100%;
  justify-content: center;
  max-width: 400px;
  margin: 0 auto;
}

.header-section {
  margin-bottom: 30px;
}

h1 {
  font-size: 32px;
  font-weight: 700;
  margin: 0 0 8px 0;
  color: #ffffff;
}

.highlight {
  color: #FFD700;
}

.header-section p {
  color: #8e8e93;
  font-size: 16px;
  margin: 0;
}

.auth-form {
  display: flex;
  flex-direction: column;
  gap: 16px;
}

.input-group {
  background: #1c1c1e;
  border-radius: 12px;
  display: flex;
  align-items: center;
  padding: 0 16px;
  height: 56px;
  transition: box-shadow 0.3s ease;
}

.input-group:focus-within {
  box-shadow: 0 0 0 1px #FFD700;
}

.input-icon {
  font-size: 20px;
  color: #8e8e93;
  margin-right: 12px;
}

.custom-input {
  background: transparent;
  border: none;
  color: #ffffff;
  font-size: 16px;
  flex: 1;
  outline: none;
  height: 100%;
}

.password-toggle {
  font-size: 20px;
  color: #8e8e93;
  cursor: pointer;
}

.submit-btn {
  background: #FFD700;
  color: #000000;
  border: none;
  border-radius: 12px;
  height: 56px;
  font-size: 16px;
  font-weight: 700;
  cursor: pointer;
  display: flex;
  align-items: center;
  justify-content: center;
  transition: transform 0.1s ease;
  margin-top: 10px;
}

.submit-btn:active {
  transform: scale(0.98);
}

.submit-btn:disabled {
  opacity: 0.7;
}

.error-text {
  color: #ff453a;
  text-align: center;
  font-size: 14px;
}

.divider {
  display: flex;
  align-items: center;
  text-align: center;
  color: #8e8e93;
  font-size: 14px;
  margin: 30px 0 20px 0;
}

.divider::before,
.divider::after {
  content: '';
  flex: 1;
  border-bottom: 1px solid #333;
}

.divider span {
  padding: 0 16px;
}

.social-login {
  display: flex;
  justify-content: center;
  gap: 20px;
  margin-bottom: 30px;
}

.social-btn {
  background: #1c1c1e;
  border: none;
  width: 50px;
  height: 50px;
  border-radius: 50%;
  color: #ffffff;
  font-size: 24px;
  display: flex;
  align-items: center;
  justify-content: center;
  cursor: pointer;
  transition: background 0.2s;
}

.social-btn:hover {
  background: #333;
}

.footer-link {
  text-align: center;
  color: #8e8e93;
  font-size: 14px;
}

.highlight-link {
  color: #FFD700;
  font-weight: 700;
  cursor: pointer;
}
</style>

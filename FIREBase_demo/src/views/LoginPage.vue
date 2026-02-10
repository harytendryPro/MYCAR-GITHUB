<template>
  <ion-page>
    <ion-content :fullscreen="true" class="auth-content">
      <div class="auth-wrapper">
        <div class="header-section">
          <h1>Bon <span class="highlight">Retour</span></h1>
          <p>Continuons votre aventure</p>
        </div>

        <form @submit.prevent="handleSignin" class="auth-form">
          <!-- Info compte de test (discret) -->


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

          <div class="forgot-password">
            <span>Mot de passe oublié ?</span>
          </div>
          
          <div v-if="error" class="error-text">
            {{ error }}
          </div>

          <button type="submit" class="submit-btn" :disabled="loading">
            <ion-spinner v-if="loading" name="crescent"></ion-spinner>
            <span v-else>Continuer</span>
          </button>
        </form>

        <div class="divider">
          <span>ou se connecter avec</span>
        </div>

        <div class="social-login">
          <button class="social-btn"><ion-icon :icon="logoGoogle"></ion-icon></button>
          <button class="social-btn"><ion-icon :icon="logoFacebook"></ion-icon></button>
          <button class="social-btn"><ion-icon :icon="logoApple"></ion-icon></button>
        </div>

        <div class="footer-link">
          <p>Nouveau ici ? <span class="highlight-link" @click="router.push('/signup')">Créer un compte</span></p>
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
  mailOutline, 
  lockClosedOutline, 
  eyeOutline, 
  eyeOffOutline,
  logoGoogle,
  logoFacebook,
  logoApple
} from 'ionicons/icons';
import { useAuth } from '../composables/useAuth';

const router = useRouter();
const { signin, loading, error } = useAuth();

const email = ref('harytendry.pro@gmail.com');
const password = ref('tendryrak87');
const showPassword = ref(false);

const handleSignin = async () => {
  try {
    await signin(email.value, password.value);
    router.push('/voitures');
  } catch (err) {
    console.error(err);
  }
};

const fillTestAccount = () => {
  email.value = 'harytendry.pro@gmail.com';
  password.value = 'tendryrak87';
};
</script>

<style scoped>
/* Typographie et Couleurs */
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

/* Header */
.header-section {
  margin-bottom: 40px;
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

/* Formulaire */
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

.forgot-password {
  text-align: right;
  font-size: 14px;
  color: #8e8e93;
  margin-bottom: 24px;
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

.test-account-hint {
  font-size: 12px;
  color: #8e8e93;
  text-align: center;
  margin-bottom: 10px;
  cursor: pointer;
}

/* Divider & Social */
.divider {
  display: flex;
  align-items: center;
  text-align: center;
  color: #8e8e93;
  font-size: 14px;
  margin: 40px 0 24px 0;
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
  margin-bottom: 40px;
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

/* Footer */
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

<template>
  <ion-app>
    <ion-router-outlet />
  </ion-app>
</template>

<script setup>
import { watch, onMounted } from 'vue';
import { useRouter } from 'vue-router';
import { IonApp, IonRouterOutlet } from '@ionic/vue';
import { useAuth } from './composables/useAuth';
import { useNotifications, setRouter } from './composables/useNotifications';

const router = useRouter();
const { user, authReady } = useAuth();
const { startListening, stopListening } = useNotifications();

// Injecter le router pour la navigation depuis les notifications
onMounted(() => {
  setRouter(router);
});

// Surveiller l'état d'authentification pour gérer les notifications
// → Login  : démarrer l'écoute onSnapshot sur reparations_events
// → Logout : arrêter l'écoute (plus de notifications)
watch([user, authReady], ([currentUser, ready]) => {
  if (!ready) return;
  
  if (currentUser) {
    // Utilisateur connecté → démarrer l'écoute des notifications
    startListening(currentUser.uid);
  } else {
    // Utilisateur déconnecté → arrêter l'écoute
    stopListening();
  }
}, { immediate: true });
</script>

<style>
/* Styles globaux Ionic */
@import '@ionic/vue/css/core.css';
@import '@ionic/vue/css/normalize.css';
@import '@ionic/vue/css/structure.css';
@import '@ionic/vue/css/typography.css';
@import '@ionic/vue/css/padding.css';
@import '@ionic/vue/css/float-elements.css';
@import '@ionic/vue/css/text-alignment.css';
@import '@ionic/vue/css/text-transformation.css';
@import '@ionic/vue/css/flex-utils.css';
@import '@ionic/vue/css/display.css';
</style>

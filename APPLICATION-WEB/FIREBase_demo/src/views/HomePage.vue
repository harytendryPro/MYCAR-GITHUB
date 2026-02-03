<template>
  <ion-page>
    <ion-header>
      <ion-toolbar color="primary">
        <ion-title>Accueil</ion-title>
        <ion-buttons slot="end">
          <ion-button @click="handleLogout">
            <ion-icon slot="icon-only" :icon="logOutOutline"></ion-icon>
          </ion-button>
        </ion-buttons>
      </ion-toolbar>
    </ion-header>

    <ion-content :fullscreen="true" class="ion-padding">
      <div class="welcome-container">
        <ion-card>
          <ion-card-header>
            <ion-card-title class="ion-text-center">
              🎉 Bienvenue
            </ion-card-title>
          </ion-card-header>

          <ion-card-content>
            <div class="user-info">
              <ion-avatar class="user-avatar">
                <div class="avatar-placeholder">
                  {{ userInitial }}
                </div>
              </ion-avatar>
              
              <h1 class="user-name">{{ userName }}</h1>
              
              <ion-text color="medium">
                <p>{{ user?.email }}</p>
              </ion-text>
            </div>

            <ion-list class="ion-margin-top">
              <ion-item button @click="$router.push('/voitures')">
                <ion-icon :icon="carSportOutline" slot="start" color="primary"></ion-icon>
                <ion-label>
                  <h2>Mes Voitures</h2>
                  <p>Gérez vos véhicules et pannes</p>
                </ion-label>
              </ion-item>

              <!-- Section Administration -->
              <ion-list-header>
                <ion-label color="medium">Administration</ion-label>
              </ion-list-header>

              <ion-item button @click="$router.push('/types-panne')">
                <ion-icon :icon="buildOutline" slot="start" color="warning"></ion-icon>
                <ion-label>
                  <h2>Types de Panne</h2>
                  <p>Gérez les types de réparations</p>
                </ion-label>
              </ion-item>

              <ion-item button @click="$router.push('/status-panne')">
                <ion-icon :icon="flagOutline" slot="start" color="success"></ion-icon>
                <ion-label>
                  <h2>Status de Panne</h2>
                  <p>Gérez les statuts des pannes</p>
                </ion-label>
              </ion-item>

              <ion-item>
                <ion-icon :icon="personOutline" slot="start"></ion-icon>
                <ion-label>
                  <h2>Profil</h2>
                  <p>Gérez vos informations personnelles</p>
                </ion-label>
              </ion-item>

              <ion-item>
                <ion-icon :icon="settingsOutline" slot="start"></ion-icon>
                <ion-label>
                  <h2>Paramètres</h2>
                  <p>Configurez votre application</p>
                </ion-label>
              </ion-item>

              <ion-item button @click="handleLogout">
                <ion-icon :icon="logOutOutline" slot="start" color="danger"></ion-icon>
                <ion-label color="danger">
                  <h2>Se déconnecter</h2>
                  <p>Quitter votre session</p>
                </ion-label>
              </ion-item>
            </ion-list>
          </ion-card-content>
        </ion-card>
      </div>
    </ion-content>
  </ion-page>
</template>

<script setup>
import { computed } from 'vue';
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
  IonCardContent,
  IonButtons,
  IonButton,
  IonIcon,
  IonAvatar,
  IonText,
  IonList,
  IonListHeader,
  IonItem,
  IonLabel,
  alertController
} from '@ionic/vue';
import { logOutOutline, personOutline, settingsOutline, carSportOutline, buildOutline, flagOutline } from 'ionicons/icons';
import { useAuth } from '../composables/useAuth';

const router = useRouter();
const { user, userName, logout } = useAuth();

// Obtenir l'initiale du nom d'utilisateur
const userInitial = computed(() => {
  if (user.value?.displayName) {
    return user.value.displayName.charAt(0).toUpperCase();
  }
  if (user.value?.email) {
    return user.value.email.charAt(0).toUpperCase();
  }
  return 'U';
});

const handleLogout = async () => {
  const alert = await alertController.create({
    header: 'Déconnexion',
    message: 'Voulez-vous vraiment vous déconnecter ?',
    buttons: [
      {
        text: 'Annuler',
        role: 'cancel'
      },
      {
        text: 'Déconnexion',
        role: 'confirm',
        handler: async () => {
          try {
            await logout();
            router.push('/login');
          } catch (err) {
            console.error('Erreur lors de la déconnexion:', err);
          }
        }
      }
    ]
  });

  await alert.present();
};
</script>

<style scoped>
.welcome-container {
  display: flex;
  justify-content: center;
  align-items: center;
  min-height: 100%;
  padding: 20px;
}

ion-card {
  width: 100%;
  max-width: 600px;
}

.user-info {
  display: flex;
  flex-direction: column;
  align-items: center;
  padding: 20px 0;
}

.user-avatar {
  width: 100px;
  height: 100px;
  margin-bottom: 20px;
}

.avatar-placeholder {
  width: 100%;
  height: 100%;
  display: flex;
  align-items: center;
  justify-content: center;
  background: linear-gradient(135deg, var(--ion-color-primary), var(--ion-color-secondary));
  color: white;
  font-size: 40px;
  font-weight: bold;
}

.user-name {
  font-size: 24px;
  font-weight: 600;
  margin: 10px 0;
  color: var(--ion-color-primary);
}

ion-list {
  background: transparent;
}

ion-item {
  --background: transparent;
  margin-bottom: 10px;
}
</style>

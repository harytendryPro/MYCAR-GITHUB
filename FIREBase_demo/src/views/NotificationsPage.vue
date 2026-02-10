<template>
  <ion-page>
    <ion-content class="page-content" :fullscreen="true">
      <!-- Navbar Custom -->
      <div class="custom-navbar">
        <ion-button fill="clear" color="light" @click="router.back()">
          <ion-icon :icon="arrowBackOutline" slot="icon-only" size="large"></ion-icon>
        </ion-button>
        <h1 class="page-title">Notifications</h1>
        <ion-button 
          fill="clear" 
          color="warning" 
          @click="handleMarkAllRead" 
          :disabled="unreadCount === 0"
        >
          <ion-icon slot="icon-only" :icon="checkmarkDoneOutline" size="large"></ion-icon>
        </ion-button>
      </div>

      <!-- Aucune notification -->
      <div v-if="notifications.length === 0" class="empty-state">
        <div class="empty-icon-wrapper">
          <ion-icon :icon="notificationsOffOutline" class="empty-icon"></ion-icon>
        </div>
        <h2>Aucune notification</h2>
        <p>Vous serez notifié quand une voiture sera réparée</p>
      </div>

      <!-- Liste des notifications -->
      <div v-else class="notif-list">
        <ion-item-sliding v-for="notif in notifications" :key="notif.id" class="notif-sliding">
          <ion-item class="notif-item" lines="none" detail="false">
            <div class="icon-box" slot="start">
              <ion-icon :icon="carSportOutline" class="car-icon"></ion-icon>
            </div>
            
            <ion-label class="notif-content">
              <div class="notif-header">
                <span class="marque-modele">{{ notif.marque }} {{ notif.modele }}</span>
                <span class="time-badge">{{ formatDate(notif.created_at || notif.createdAt) }}</span>
              </div>
              <p class="immatriculation">{{ notif.immatriculation }}</p>
              <p class="status-text">Prête à récupérer</p>
            </ion-label>

            <ion-button 
              slot="end" 
              class="pay-btn"
              @click="goToPaiement(notif)"
            >
              Payer
            </ion-button>
          </ion-item>

          <!-- Swipe pour marquer comme lu -->
          <ion-item-options side="end">
            <ion-item-option class="swipe-action" @click="handleMarkRead(notif.id)">
              <ion-icon slot="icon-only" :icon="checkmarkOutline"></ion-icon>
            </ion-item-option>
          </ion-item-options>
        </ion-item-sliding>
      </div>
    </ion-content>
  </ion-page>
</template>

<script setup>
import { useRouter } from 'vue-router';
import { 
  IonPage, IonHeader, IonToolbar, IonTitle, IonContent, IonButtons, IonButton, 
  IonIcon, IonList, IonItem, IonLabel, IonBackButton, IonItemSliding, 
  IonItemOptions, IonItemOption 
} from '@ionic/vue';
import { 
  checkmarkDoneOutline, notificationsOffOutline, carSportOutline, 
  timeOutline, cardOutline, checkmarkOutline, arrowBackOutline
} from 'ionicons/icons';
import { useNotifications, markAsRead, markAllAsRead } from '../composables/useNotifications';
import { useAuth } from '../composables/useAuth';

const router = useRouter();
const { user } = useAuth();
const { notifications, unreadCount } = useNotifications();

// Formater la date Firestore
const formatDate = (timestamp) => {
  if (!timestamp) return '';
  const date = timestamp.toDate ? timestamp.toDate() : new Date(timestamp);
  const now = new Date();
  const diff = now - date;
  
  // Moins d'1 minute
  if (diff < 60000) return "À l'instant";
  // Moins d'1 heure
  if (diff < 3600000) return `Il y a ${Math.floor(diff / 60000)} min`;
  // Moins d'1 jour
  if (diff < 86400000) return `Il y a ${Math.floor(diff / 3600000)}h`;
  // Plus d'1 jour
  return date.toLocaleDateString('fr-FR', { 
    day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' 
  });
};

// Aller au paiement et marquer comme lu
const goToPaiement = async (notif) => {
  await markAsRead(notif.id);
  router.push('/paiement?id_panne=' + notif.id_panne);
};

// Marquer une notification comme lue
const handleMarkRead = async (eventId) => {
  await markAsRead(eventId);
};

// Marquer toutes comme lues
const handleMarkAllRead = async () => {
  if (user.value) {
    await markAllAsRead(user.value.uid);
  }
};
</script>

<style scoped>
/* ─── Global ─── */
.page-content {
  --background: #000000;
  --color: #ffffff;
}

/* ─── Navbar ─── */
.custom-navbar {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 10px 8px;
  background-color: #000000;
  margin-bottom: 10px;
}

.page-title {
  font-size: 20px;
  font-weight: 700;
  color: #ffffff;
  margin: 0;
}

/* ─── Empty State ─── */
.empty-state {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  margin-top: 100px;
  color: #666;
}

.empty-icon-wrapper {
  width: 80px;
  height: 80px;
  background: #1a1a1a;
  border-radius: 50%;
  display: flex;
  align-items: center;
  justify-content: center;
  margin-bottom: 20px;
}

.empty-icon {
  font-size: 40px;
  color: #333;
}

.empty-state h2 {
  font-size: 18px;
  color: #fff;
  margin: 0 0 8px 0;
}

.empty-state p {
  font-size: 14px;
  margin: 0;
}

/* ─── List ─── */
.notif-list {
  display: flex;
  flex-direction: column;
  gap: 16px;
  padding: 0 16px 20px;
}

.notif-sliding {
  background: transparent;
}

.notif-item {
  --background: #1a1a1a;
  --color: #fff;
  --padding-start: 16px;
  --inner-padding-end: 16px;
  border-radius: 16px;
  margin-bottom: 0;
  border: 1px solid #333;
}

/* Icon Box */
.icon-box {
  width: 48px;
  height: 48px;
  background: #252525;
  border-radius: 12px;
  display: flex;
  align-items: center;
  justify-content: center;
  margin-right: 16px;
}

.car-icon {
  font-size: 24px;
  color: #FFD700;
}

/* Content */
.notif-content {
  display: flex;
  flex-direction: column;
  justify-content: center;
  gap: 4px;
}

.notif-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
}

.marque-modele {
  font-weight: 700;
  font-size: 16px;
  color: #fff;
}

.time-badge {
  font-size: 10px;
  color: #888;
  background: #000;
  padding: 2px 6px;
  border-radius: 4px;
}

.immatriculation {
  font-size: 13px;
  color: #aaa;
  margin: 0;
}

.status-text {
  font-size: 12px;
  color: #28a745; /* Green for 'Ready' */
  font-weight: 600;
  margin: 0;
}

/* Button */
.pay-btn {
  --background: #28a745;
  --color: #fff;
  --border-radius: 8px;
  font-size: 12px;
  font-weight: 700;
  height: 32px;
  margin-left: 8px;
}

/* Swipe Actions */
.swipe-action {
  --background: #28a745;
  --color: #fff;
}
</style>

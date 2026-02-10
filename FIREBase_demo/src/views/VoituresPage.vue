<template>
  <ion-page>
    <ion-content :fullscreen="true" class="page-content">
      <!-- Header Custom -->
      <div class="header-custom">
        <ion-button fill="clear" color="light" @click="openMenu">
          <ion-icon :icon="menuOutline" slot="icon-only" class="header-icon"></ion-icon>
        </ion-button>
        
        <h1 class="page-title">My Car</h1>
        
        <div class="header-actions">
           <ion-button fill="clear" color="light" @click="router.push('/notifications')" class="notif-btn">
            <ion-icon :icon="notificationsOutline" slot="icon-only" class="header-icon"></ion-icon>
            <span v-if="unreadCount > 0" class="notif-dot"></span>
          </ion-button>
        </div>
      </div>

      <!-- Action Bar (Bouton Ajout) -->
      <div class="action-bar">
        <div class="action-spacer"></div>
        <ion-button class="add-btn" @click="openAddModal">
          <ion-icon slot="start" :icon="addOutline"></ion-icon>
          Nouvelle Voiture
        </ion-button>
      </div>

      <!-- Liste des voitures (Grille) -->
      <div class="cars-grid" v-if="!loading">
        <!-- État vide -->
        <div v-if="voitures.length === 0" class="empty-state">
          <ion-icon :icon="carSportOutline" class="empty-icon"></ion-icon>
          <p>Aucune voiture enregistrée</p>
        </div>

        <!-- Cartes Voitures -->
        <div 
          v-for="v in voitures" 
          :key="v.id" 
          class="car-card"
          @click="goToDetail(v)"
        >
          <div class="card-content">
            <!-- Statut Badge (si actif) -->
            <div v-if="v.en_reparation" class="status-badge warning">
              En garage
            </div>
            <div v-else-if="v.panneStatus === 'Réparé'" class="status-badge success">
              Réparé
            </div>

            <div class="car-icon-wrapper">
              <ion-icon :icon="carSportOutline" class="car-icon"></ion-icon>
            </div>
            
            <div class="car-info">
              <h3>{{ v.marque }} {{ v.modele }}</h3>
              <p>{{ v.immatriculation }}</p>
            </div>

            <!-- Action rapide (Payer) -->
            <div v-if="v.panneStatus === 'Réparé'" class="card-action">
              <ion-button 
                size="small" 
                color="success" 
                expand="block"
                @click.stop="goToPaiement(v.panneId)"
                class="pay-btn"
              >
                Payer
              </ion-button>
            </div>
          </div>
        </div>
      </div>

      <!-- Loading -->
      <div v-else class="loading-container">
        <ion-spinner color="primary"></ion-spinner>
      </div>

    </ion-content>

    <!-- Modal Ajout Voiture (Style Sombre) -->
    <ion-modal :is-open="isModalOpen" @didDismiss="closeModal" class="custom-modal">
      <div class="modal-wrapper-custom">
        <div class="modal-header">
          <h2>Nouvelle Voiture</h2>
          <ion-button fill="clear" color="light" @click="closeModal">
            <ion-icon :icon="closeOutline" slot="icon-only"></ion-icon>
          </ion-button>
        </div>
        
        <div class="modal-body">
          <div class="input-group">
            <input v-model="formData.marque" placeholder="Marque" class="dark-input" />
          </div>
          <div class="input-group">
            <input v-model="formData.modele" placeholder="Modèle" class="dark-input" />
          </div>
          <div class="input-group">
            <input v-model="formData.immatriculation" placeholder="Immatriculation" class="dark-input" />
          </div>
          
          <ion-button expand="block" class="submit-btn" @click="handleAddVoiture" :disabled="loading">
            Enregistrer
          </ion-button>
        </div>
      </div>
    </ion-modal>

    <!-- Custom Menu Drawer (2/3 width) -->
    <div class="menu-backdrop" v-if="isMenuOpen" @click="closeMenu"></div>
    <div class="custom-drawer" :class="{ 'drawer-open': isMenuOpen }">
      <div class="drawer-header">
        <h1>Information<br>User</h1>
      </div>
      
      <div class="drawer-user-info" v-if="user">
        <div class="avatar-large">
          <span>{{ user.email ? user.email.charAt(0).toUpperCase() : 'U' }}</span>
        </div>
        <div class="user-details">
          <h3>{{ user.displayName || 'Utilisateur' }}</h3>
          <p>{{ user.email }}</p>
        </div>
      </div>

      <div class="drawer-menu-list">
        <div class="menu-item">
          <ion-icon :icon="personCircleOutline"></ion-icon>
          <span>Mon Profil</span>
        </div>
        <div class="menu-item">
          <ion-icon :icon="notificationsOutline"></ion-icon>
          <span>Notifications</span>
          <ion-badge color="tertiary" v-if="unreadCount > 0" class="drawer-badge">{{ unreadCount }}</ion-badge>
        </div>
        <div class="menu-item">
          <ion-icon :icon="settingsOutline"></ion-icon>
          <span>Paramètres</span>
        </div>
        <div class="menu-item">
          <ion-icon :icon="helpCircleOutline"></ion-icon>
          <span>Aide & Support</span>
        </div>
        <div class="menu-item">
          <ion-icon :icon="informationCircleOutline"></ion-icon>
          <span>À propos</span>
        </div>
      </div>

      <div class="drawer-footer" @click="handleLogout">
        <h3>Se deconnecter</h3>
        <ion-icon :icon="logOutOutline"></ion-icon>
      </div>
    </div>
  </ion-page>
</template>
<script setup>
import { ref, watch, onUnmounted } from 'vue';
import { useRouter } from 'vue-router';
import { 
  IonPage, 
  IonContent, 
  IonButton, 
  IonIcon, 
  IonSpinner, 
  IonModal,
  onIonViewWillEnter, 
  onIonViewWillLeave 
} from '@ionic/vue';
import { 
  addOutline, 
  carSportOutline,
  notificationsOutline,
  menuOutline,
  closeOutline,
  personCircleOutline,
  settingsOutline,
  helpCircleOutline,
  informationCircleOutline,
  logOutOutline
} from 'ionicons/icons';
import { useAuth } from '../composables/useAuth';
import { useVoitures } from '../composables/useVoitures';
import { usePannes, STATUS_PANNE } from '../composables/usePannes';
import { useNotifications } from '../composables/useNotifications';

const router = useRouter();
const { user, logout } = useAuth();
const { voitures, loading, addVoiture, listenVoituresByUser, stopListeningVoitures } = useVoitures();
const { getPannesByVoiture } = usePannes();
const { unreadCount, stopListening: stopNotifications } = useNotifications();

const isModalOpen = ref(false);
const isMenuOpen = ref(false);
const formData = ref({ marque: '', modele: '', immatriculation: '' });

const openMenu = () => { isMenuOpen.value = true; };
const closeMenu = () => { isMenuOpen.value = false; };

const handleLogout = async () => {
  stopListeningVoitures();
  stopNotifications();
  await logout();
  router.push('/login');
};

// Enrichir chaque voiture avec son statut de panne
const enrichVoituresWithPanneStatus = async () => {
  for (const v of voitures.value) {
    if (v.en_reparation) {
      const pannes = await getPannesByVoiture(v.id);
      const panneRepare = pannes.find(p => p.status === STATUS_PANNE.REPARE);
      v.panneStatus = panneRepare ? STATUS_PANNE.REPARE : null;
      v.panneId = panneRepare ? panneRepare.id : null;
    } else {
      v.panneStatus = null;
      v.panneId = null;
    }
  }
};

// Watcher : quand les voitures changent en temps réel, on enrichit les statuts pannes
watch(voitures, async () => {
  await enrichVoituresWithPanneStatus();
}, { deep: true });

// Démarrer l'écoute temps réel quand on entre sur la page
onIonViewWillEnter(() => {
  if (!user.value) { router.push('/login'); return; }
  listenVoituresByUser(user.value.uid);
});

// Arrêter l'écoute quand on quitte la page
onIonViewWillLeave(() => {
  stopListeningVoitures();
});

// Nettoyage en cas de destruction du composant
onUnmounted(() => {
  stopListeningVoitures();
});

const goToDetail = (voiture) => {
  router.push('/voiture/' + voiture.id);
};

const goToPaiement = (panneId) => {
  if (panneId) {
    router.push('/paiement?id_panne=' + panneId);
  }
};

const openAddModal = () => {
  formData.value = { marque: '', modele: '', immatriculation: '' };
  isModalOpen.value = true;
};

const closeModal = () => { isModalOpen.value = false; };

const handleAddVoiture = async () => {
  if (!formData.value.marque || !formData.value.modele || !formData.value.immatriculation) {
    alert('Veuillez remplir tous les champs');
    return;
  }
  await addVoiture({
    ...formData.value,
    id_user: user.value.uid
  });
  closeModal();
};
</script>
<style scoped>
/* ─── Global Page & Reset ─── */
.page-content {
  --background: #000000;
  --color: #ffffff;
}

/* ─── Header Custom ─── */
.header-custom {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 20px 16px 10px;
  background-color: #000000;
}

.header-icon {
  font-size: 24px;
  color: #FFD700; /* Gold */
}

.page-title {
  font-size: 20px;
  font-weight: 700;
  color: #ffffff;
  margin: 0;
  letter-spacing: 0.5px;
}

.notif-btn {
  position: relative;
}

.notif-dot {
  position: absolute;
  top: 10px;
  right: 12px;
  width: 8px;
  height: 8px;
  background-color: #ff3b30;
  border-radius: 50%;
  border: 1px solid #000000;
}

/* ─── Action Bar ─── */
.action-bar {
  display: flex;
  justify-content: flex-end;
  padding: 10px 16px;
  margin-bottom: 10px;
}

.add-btn {
  --background: #FFD700;
  --background-activated: #e6c200;
  --color: #000000;
  --border-radius: 8px;
  font-weight: 600;
  text-transform: none;
  font-size: 14px;
  height: 40px;
  --box-shadow: none;
}

/* ─── Grid Voitures ─── */
.cars-grid {
  display: flex;
  flex-direction: column;
  gap: 16px;
  padding: 0 16px 40px;
}

.car-card {
  background-color: #1a1a1a;
  border-radius: 16px;
  padding: 20px;
  position: relative;
  transition: transform 0.1s ease;
  min-height: 120px;
  display: flex;
  align-items: center;
  border: 1px solid #333;
}

.car-card:active {
  transform: scale(0.98);
}

.card-content {
  display: flex;
  align-items: center;
  width: 100%;
}

.car-icon-wrapper {
  width: 50px;
  height: 50px;
  background-color: #2a2a2a;
  border-radius: 12px;
  display: flex;
  align-items: center;
  justify-content: center;
  margin-right: 16px;
}

.car-icon {
  font-size: 28px;
  color: #FFD700;
}

.car-info h3 {
  margin: 0 0 4px 0;
  font-size: 18px;
  font-weight: 600;
  color: #ffffff;
}

.car-info p {
  margin: 0;
  font-size: 14px;
  color: #888888;
}

/* Badges de statut */
.status-badge {
  position: absolute;
  top: 12px;
  right: 12px;
  font-size: 10px;
  padding: 4px 8px;
  border-radius: 12px;
  font-weight: 700;
  text-transform: uppercase;
}

.status-badge.warning {
  background-color: rgba(255, 193, 7, 0.2);
  color: #ffc107;
  border: 1px solid rgba(255, 193, 7, 0.3);
}

.status-badge.success {
  background-color: rgba(40, 167, 69, 0.2);
  color: #28a745;
  border: 1px solid rgba(40, 167, 69, 0.3);
}

.card-action {
  position: absolute;
  bottom: 12px;
  right: 12px;
}

.pay-btn {
  --padding-start: 12px;
  --padding-end: 12px;
  height: 28px;
  font-size: 12px;
}

/* ─── Empty State & Loading ─── */
.empty-state {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  margin-top: 60px;
  color: #666;
}

.empty-icon {
  font-size: 64px;
  margin-bottom: 16px;
  opacity: 0.5;
}

.loading-container {
  display: flex;
  justify-content: center;
  margin-top: 50px;
}

/* ─── Modal Custom Dark ─── */
.custom-modal {
  --background: transparent;
  --backdrop-opacity: 0.8;
}

.modal-wrapper-custom {
  background: #1a1a1a;
  height: 100%;
  display: flex;
  flex-direction: column;
  padding: 20px;
}

.modal-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 40px;
}

.modal-header h2 {
  color: #FFD700;
  margin: 0;
  font-size: 24px;
}

.input-group {
  margin-bottom: 20px;
}

.dark-input {
  width: 100%;
  background: #2a2a2a;
  border: 1px solid #333;
  color: #fff;
  padding: 16px;
  border-radius: 12px;
  font-size: 16px;
  outline: none;
  transition: border-color 0.2s;
}

.dark-input:focus {
  border-color: #FFD700;
}

.submit-btn {
  margin-top: 20px;
  --background: #FFD700;
  --color: #000000;
  --border-radius: 12px;
  font-weight: bold;
  height: 50px;
}

/* ─── Custom Drawer Menu ─── */
.menu-backdrop {
  position: fixed;
  top: 0;
  left: 0;
  width: 100%;
  height: 100%;
  background: rgba(0, 0, 0, 0.7);
  z-index: 1999;
  animation: fadeIn 0.3s ease;
}

.custom-drawer {
  position: fixed;
  top: 0;
  left: 0;
  width: 75%; /* Environ 2/3 à 3/4 */
  max-width: 320px;
  height: 100%;
  background: #121212; /* Très sombre mais distinct du fond noir absolu */
  z-index: 2000;
  transform: translateX(-100%);
  transition: transform 0.4s cubic-bezier(0.25, 1, 0.5, 1);
  border-top-right-radius: 40px;
  border-bottom-right-radius: 40px;
  display: flex;
  flex-direction: column;
  box-shadow: 4px 0 20px rgba(0,0,0,0.5);
  padding: 40px 24px;
}

.custom-drawer.drawer-open {
  transform: translateX(0);
}

.drawer-header h1 {
  font-size: 32px;
  font-weight: 800;
  color: #ffffff;
  line-height: 1.2;
  margin: 0 0 30px 0;
}

.drawer-user-info {
  display: flex;
  align-items: center;
  gap: 16px;
  margin-bottom: 40px;
  padding-bottom: 20px;
  border-bottom: 1px solid #333;
}

.avatar-large {
  width: 50px;
  height: 50px;
  background: #FFD700;
  border-radius: 50%;
  display: flex;
  align-items: center;
  justify-content: center;
  font-weight: bold;
  font-size: 20px;
  color: #000;
}

.user-details h3 {
  margin: 0;
  font-size: 16px;
  color: #fff;
}

.user-details p {
  margin: 2px 0 0;
  font-size: 12px;
  color: #888;
}

.drawer-menu-list {
  flex: 1;
  display: flex;
  flex-direction: column;
  gap: 20px;
}

.menu-item {
  display: flex;
  align-items: center;
  gap: 16px;
  color: #ccc;
  font-size: 16px;
  font-weight: 500;
  transition: color 0.2s;
}

.menu-item ion-icon {
  font-size: 24px;
  color: #FFD700;
  opacity: 0.8;
}

.menu-item:active {
  color: #FFD700;
}

.drawer-badge {
  margin-left: auto;
}

.drawer-footer {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-top: 20px;
  padding-top: 20px;
  border-top: 1px solid #333;
  color: #888;
  cursor: pointer;
}

.drawer-footer h3 {
  font-size: 16px;
  font-weight: 700;
  margin: 0;
}

.drawer-footer ion-icon {
  font-size: 24px;
}

@keyframes fadeIn {
  from { opacity: 0; }
  to { opacity: 1; }
}
</style>

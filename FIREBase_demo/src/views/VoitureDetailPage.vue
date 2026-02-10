<template>
  <ion-page>
    <ion-content class="page-content" :fullscreen="true">
      <!-- Navbar (Custom) -->
      <div class="custom-navbar">
        <ion-button fill="clear" color="light" @click="router.push('/voitures')">
          <ion-icon :icon="arrowBackOutline" slot="icon-only" size="large"></ion-icon>
        </ion-button>
        
        <div class="navbar-right">
          <ion-button fill="clear" color="warning" @click="router.push('/notifications')" class="notif-btn">
            <ion-icon :icon="notificationsOutline" slot="icon-only" size="large"></ion-icon>
            <span v-if="unreadCount > 0" class="notif-dot"></span>
          </ion-button>
          <ion-button fill="clear" color="warning" @click="openMenu">
            <ion-icon :icon="menuOutline" slot="icon-only" size="large"></ion-icon>
          </ion-button>
        </div>
      </div>

      <div class="header-title">
        <h1>Detail Voiture</h1>
      </div>

      <!-- Chargement -->
      <div v-if="loading" class="loading-container">
        <ion-spinner color="warning"></ion-spinner>
      </div>

      <!-- Voiture Detail Content -->
      <div v-else-if="currentVoiture" class="main-content">
        
        <!-- Carte Info Voiture -->
        <div class="car-info-card">
          <div class="car-icon-section">
            <ion-icon :icon="carSportOutline" class="gold-car-icon"></ion-icon>
          </div>
          <div class="car-details-text">
            <div class="detail-row">
              <span class="label">Marque :</span>
              <span class="value">{{ currentVoiture.marque }}</span>
            </div>
            <div class="detail-row">
              <span class="label">Modele :</span>
              <span class="value">{{ currentVoiture.modele }}</span>
            </div>
            <div class="detail-row">
              <span class="label">Immatriculation :</span>
              <span class="value bold">{{ currentVoiture.immatriculation }}</span>
            </div>
            <div class="detail-row date">
              <span class="label">Date d'ajout :</span>
              <span class="value">{{ currentVoiture.created_at ? formatDate(currentVoiture.created_at) : '-' }}</span>
            </div>
          </div>
        </div>

        <!-- Actions Principales -->
        <div class="actions-section">
          <!-- Bouton Mettre en garage -->
          <ion-button 
            v-if="!currentVoiture.en_reparation"
            expand="block" 
            class="action-btn gold-btn"
            shape="round"
            @click="openGarageModal"
          >
            <ion-icon slot="start" :icon="buildOutline"></ion-icon>
            METTRE EN GARAGE
          </ion-button>

          <!-- Bouton Paiement -->
          <ion-button 
            v-if="panneActiveStatus === STATUS_PANNE.REPARE && activePanneId"
            expand="block" 
            class="action-btn green-btn"
            shape="round"
            @click="goToPaiement"
          >
            <ion-icon slot="start" :icon="cardOutline"></ion-icon>
            ALLER EN PAGE DE PAIEMENT
          </ion-button>
          
          <p v-if="currentVoiture.en_reparation && panneActiveStatus !== STATUS_PANNE.REPARE" class="status-note">
             <span v-if="panneActiveStatus === STATUS_PANNE.EN_COURS">En cours de traitement...</span>
             <span v-else>Patience, en file d'attente...</span>
          </p>
        </div>

        <!-- Historique -->
        <div class="historique-container">
          <h2>Historique des réparations</h2>
          <p class="subtitle">Voici les historique de reparation lier a cette voiture</p>

          <div v-if="toutesLesPannes.length === 0" class="empty-history">
            Rien à afficher
          </div>

          <div class="timeline">
            <!-- Timeline Item -->
            <div 
              v-for="panne in toutesLesPannes" 
              :key="panne.id" 
              class="repair-card-dark"
              :class="{ 'expanded': expandedPanneId === panne.id }"
            >
              <!-- Badge Status -->
              <div class="status-badge" :class="getStatusClass(panne.status)">
                {{ panne.status }}
              </div>

              <!-- Header Card -->
              <div class="card-header-clickable" @click="toggleDetail(panne.id)">
                <div class="date-line">{{ formatDate(panne.createdAt) }}</div>
                <div class="card-title-row">
                  <span>Fiche de réparation #{{ panne.id.slice(0, 8) }}</span>
                </div>
                <div class="see-details">
                  <ion-icon :icon="expandedPanneId === panne.id ? chevronUpOutline : chevronDownOutline"></ion-icon>
                  Voir details
                </div>
              </div>

              <!-- Expanded Details -->
              <div v-if="expandedPanneId === panne.id" class="card-expanded-content">
                <div v-if="loadingDetails" class="loader-small">
                  <ion-spinner name="dots" color="warning"></ion-spinner>
                </div>
                <div v-else class="details-list">
                  <div v-for="d in expandedDetails" :key="d.id" class="detail-item">
                    <span class="detail-name">Information detaille panne ({{ d.typePanneInfo?.nom }})</span>
                    <div class="detail-status-icon">
                      <ion-icon 
                        v-if="d.status === 'Réparé'" 
                        :icon="checkmarkCircleOutline" 
                        class="icon-success"
                      ></ion-icon>
                      <ion-icon 
                        v-else 
                        :icon="refreshOutline" 
                        class="icon-pending"
                      ></ion-icon>
                    </div>
                  </div>
                  
                  <div class="total-row">
                    <span>Total à payer :</span>
                    <span class="total-price">{{ formatPrix(expandedTotal) }}</span>
                  </div>
                  
                  <!-- Bouton shortcut status -->
                   <div class="bottom-status-bar" :class="getStatusClass(panne.status)">
                      {{ panne.status }}
                   </div>
                </div>
              </div>

            </div>
          </div>
        </div>

      </div>
    </ion-content>

    <!-- Modal Mettre en garage (Gardé fonctionnel mais restylé un peu) -->
    <ion-modal :is-open="isGarageModalOpen" @didDismiss="closeGarageModal" class="custom-modal">
      <div class="modal-wrapper-custom">
        <ion-header class="no-border">
          <ion-toolbar color="warning">
            <ion-title>Déclarer Pannes</ion-title>
            <ion-buttons slot="end">
              <ion-button @click="closeGarageModal">Fermer</ion-button>
            </ion-buttons>
          </ion-toolbar>
        </ion-header>
        <ion-content class="ion-padding dark-modal-content">
          <!-- Logic same as before -->
           <div v-if="loadingTypes" class="loading-container">
            <ion-spinner></ion-spinner>
          </div>
          <div v-else>
             <ion-list class="dark-list">
              <ion-item v-for="tp in typesPanneList" :key="tp.id" lines="full" class="dark-item">
                <ion-checkbox 
                  slot="start" 
                  :checked="selectedTypesPanne.includes(tp.id)"
                  @ionChange="toggleTypePanne(tp.id)"
                  color="warning"
                ></ion-checkbox>
                <ion-label style="color: #fff;">
                  <h2>{{ tp.nom }}</h2>
                  <p style="color: #ccc;">{{ tp.description }}</p>
                </ion-label>
                <ion-note slot="end" color="warning">{{ formatPrix(tp.prix_reparation) }}</ion-note>
              </ion-item>
            </ion-list>
            <br>
            <ion-button 
              expand="block" 
              color="warning" 
              @click="handleMettreEnGarage"
              :disabled="selectedTypesPanne.length === 0 || submitting"
              class="gold-btn"
            >
              {{ submitting ? 'Validation...' : 'Valider mise en garage' }}
            </ion-button>
          </div>
        </ion-content>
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
          <ion-badge color="tertiary" v-if="unreadCount > 0" draggable="drawer-badge">{{ unreadCount }}</ion-badge>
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
import { ref, computed, watch, onUnmounted } from 'vue';
import { useRoute, useRouter } from 'vue-router';
import { 
  IonPage, IonHeader, IonToolbar, IonTitle, IonContent, IonButtons, IonBackButton,
  IonCard, IonCardHeader, IonCardTitle, IonCardSubtitle, IonCardContent,
  IonList, IonItem, IonLabel, IonIcon, IonChip, IonNote, IonButton, IonSpinner,
  IonModal, IonCheckbox,
  onIonViewWillEnter, onIonViewWillLeave
} from '@ionic/vue';
import { 
  carOutline, carSportOutline, buildOutline, checkmarkCircleOutline, alertCircleOutline, 
  timeOutline, chevronDownOutline, chevronUpOutline, storefrontOutline, hammerOutline, cardOutline,
  menuOutline, notificationsOutline, refreshOutline,
  personCircleOutline, settingsOutline, helpCircleOutline, informationCircleOutline, logOutOutline, arrowBackOutline
} from 'ionicons/icons';
import { useAuth } from '../composables/useAuth';
import { useVoitures } from '../composables/useVoitures';
import { 
  usePannes, usePannesDetaille, useTypesPanne, 
  formatPrix, STATUS_PANNE 
} from '../composables/usePannes';
import { useNotifications } from '../composables/useNotifications';

const route = useRoute();
const router = useRouter();
const { user } = useAuth();
const { currentVoiture, setEnReparation, listenVoitureById, stopListeningVoiture } = useVoitures();
const { pannes, createPanne, listenPannesByVoiture, stopListeningPannes } = usePannes();
const { pannesDetaille, getDetailsByPanne, addPanneDetaille, listenDetailsByPanne, stopListeningDetails } = usePannesDetaille();
const { typesPanne: typesPanneList, getTypesPanne, getTypePanneById } = useTypesPanne();
const { unreadCount } = useNotifications();

const loading = ref(true);
const isMenuOpen = ref(false);
const submitting = ref(false);
const toutesLesPannes = ref([]);
const panneActiveStatus = ref(null);
const activePanneId = ref(null);

const openMenu = () => { isMenuOpen.value = true; };
const closeMenu = () => { isMenuOpen.value = false; };

const handleLogout = async () => {
  stopAll();
  await useAuth().logout();
  router.push('/login');
};

// Accordéon : quelle panne est ouverte
const expandedPanneId = ref(null);
const expandedDetails = ref([]);
const loadingDetails = ref(false);

// Modal garage
const isGarageModalOpen = ref(false);
const loadingTypes = ref(false);
const selectedTypesPanne = ref([]);

// Total de la fiche ouverte
const expandedTotal = computed(() => {
  return expandedDetails.value.reduce((total, d) => {
    return total + (d.typePanneInfo?.prix_reparation || 0);
  }, 0);
});

// Total sélection dans le modal
const selectedTotal = computed(() => {
  return typesPanneList.value
    .filter(tp => selectedTypesPanne.value.includes(tp.id))
    .reduce((total, tp) => total + (tp.prix_reparation || 0), 0);
});

const formatDate = (timestamp) => {
  if (!timestamp) return '';
  const date = timestamp.toDate ? timestamp.toDate() : new Date(timestamp);
  return date.toLocaleDateString('fr-FR', { 
    day: '2-digit', 
    month: '2-digit', 
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit'
  });
};

const getStatusClass = (status) => {
  switch (status) {
    case STATUS_PANNE.EN_FILE_ATTENTE: return 'status-waiting';
    case STATUS_PANNE.EN_COURS: return 'status-processing';
    case STATUS_PANNE.REPARE: return 'status-repaired';
    case STATUS_PANNE.PAYE: return 'status-paid';
    default: return 'status-default';
  }
};

// Recalculer panneActiveStatus et toutesLesPannes quand les pannes changent en temps réel
const updatePanneState = (pannesList) => {
  toutesLesPannes.value = [...pannesList];
  panneActiveStatus.value = null;
  activePanneId.value = null;

  if (currentVoiture.value && currentVoiture.value.en_reparation) {
    const panneActive = pannesList.find(p => 
      p.status === STATUS_PANNE.REPARE ||
      p.status === STATUS_PANNE.EN_COURS ||
      p.status === STATUS_PANNE.EN_FILE_ATTENTE
    );
    panneActiveStatus.value = panneActive ? panneActive.status : null;
    activePanneId.value = panneActive ? panneActive.id : null;
  }
};

// Watcher sur pannes → met à jour l'état affiché en temps réel
watch(pannes, (newPannes) => {
  updatePanneState(newPannes);
}, { deep: true });

// Watcher sur currentVoiture → recalcule panneActiveStatus quand en_reparation change
watch(currentVoiture, () => {
  updatePanneState(pannes.value);
}, { deep: true });

// Enrichir les détails avec les infos type_panne
const enrichDetails = async (details) => {
  const enriched = [];
  for (const detail of details) {
    const typeInfo = await getTypePanneById(detail.id_typePanne);
    enriched.push({ ...detail, typePanneInfo: typeInfo });
  }
  expandedDetails.value = enriched;
};

// Toggle l'accordéon d'une fiche de réparation — écoute temps réel
const toggleDetail = (panneId) => {
  if (expandedPanneId.value === panneId) {
    // Fermer l'accordéon et arrêter l'écoute des détails
    expandedPanneId.value = null;
    expandedDetails.value = [];
    stopListeningDetails();
    return;
  }

  expandedPanneId.value = panneId;
  loadingDetails.value = true;
  expandedDetails.value = [];

  // Écoute temps réel des détails de cette panne
  listenDetailsByPanne(panneId, async (details) => {
    await enrichDetails(details);
    loadingDetails.value = false;
  });
};

// --- Modal Mettre en garage ---
const openGarageModal = async () => {
  selectedTypesPanne.value = [];
  isGarageModalOpen.value = true;
  loadingTypes.value = true;
  await getTypesPanne();
  loadingTypes.value = false;
};

const closeGarageModal = () => {
  isGarageModalOpen.value = false;
  selectedTypesPanne.value = [];
};

const toggleTypePanne = (id) => {
  const index = selectedTypesPanne.value.indexOf(id);
  if (index === -1) {
    selectedTypesPanne.value.push(id);
  } else {
    selectedTypesPanne.value.splice(index, 1);
  }
};

const handleMettreEnGarage = async () => {
  if (selectedTypesPanne.value.length === 0) return;
  submitting.value = true;

  try {
    // 1. Créer la panne (status = "En file d'attente")
    const newPanne = await createPanne({
      id_user: user.value.uid,
      id_voiture: currentVoiture.value.id
    });

    if (!newPanne) throw new Error('Erreur création panne');

    // 2. Créer les pannes_detaille (status = "en panne")
    for (const typePanneId of selectedTypesPanne.value) {
      await addPanneDetaille({
        id_pannes: newPanne.id,
        id_typePanne: typePanneId
      });
    }

    // 3. Mettre à jour la voiture en_reparation = true
    await setEnReparation(currentVoiture.value.id, true);

    // Fermer le modal (pas besoin de recharger, onSnapshot s'en charge)
    closeGarageModal();
  } catch (err) {
    console.error('Erreur mise en garage:', err);
    alert('Erreur lors de la mise en garage');
  } finally {
    submitting.value = false;
  }
};

// Arrêter toutes les écoutes
const stopAll = () => {
  stopListeningVoiture();
  stopListeningPannes();
  stopListeningDetails();
};

// Démarrer les écoutes temps réel
onIonViewWillEnter(() => {
  if (!user.value) { 
    router.push('/login'); 
    return; 
  }
  
  const voitureId = route.params.id;
  loading.value = true;
  expandedPanneId.value = null;
  expandedDetails.value = [];
  
  // Écoute temps réel de la voiture
  listenVoitureById(voitureId);
  
  // Écoute temps réel des pannes de cette voiture
  listenPannesByVoiture(voitureId, (pannesList) => {
    updatePanneState(pannesList);
    loading.value = false;
  });
});

// Arrêter les écoutes quand on quitte la page
onIonViewWillLeave(() => {
  stopAll();
});

// Nettoyage en cas de destruction du composant
onUnmounted(() => {
  stopAll();
});

const goToPaiement = () => {
  if (activePanneId.value) {
    router.push('/paiement?id_panne=' + activePanneId.value);
  }
};
</script>

<style scoped>
/* ─── Global Reset & Theme ─── */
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
  background-color: transparent;
}

.header-title {
  padding: 0 16px;
  margin-bottom: 20px;
}

.header-title h1 {
  font-size: 28px;
  font-weight: 800;
  color: #ffffff;
  margin: 0;
}

/* ─── Car Info Card ─── */
.car-info-card {
  background-color: #1a1a1a; /* Dark Grey */
  border-radius: 20px;
  padding: 16px;
  margin: 0 16px 20px;
  display: flex;
  align-items: center;
  gap: 16px;
  position: relative;
  overflow: hidden;
  border: 1px solid #333;
}

.car-icon-section {
  flex-shrink: 0;
}

.gold-car-icon {
  font-size: 48px;
  color: #FFD700;
}

.car-details-text {
  flex: 1;
  display: flex;
  flex-direction: column;
  gap: 6px;
}

.detail-row {
  font-size: 14px;
  color: #cccccc;
}

.detail-row .label {
  font-weight: 500;
  color: #888;
  margin-right: 4px;
}

.detail-row .value {
  color: #fff;
}

.detail-row .value.bold {
  font-weight: 700;
  color: #fff;
}

.detail-row.date {
  margin-top: 4px;
  font-size: 11px;
  color: #666;
}

/* ─── Actions ─── */
.actions-section {
  padding: 0 16px;
  margin-bottom: 30px;
  display: flex;
  flex-direction: column;
  gap: 12px;
}

.action-btn {
  --border-radius: 12px;
  font-weight: 800;
  font-size: 16px;
  text-transform: uppercase;
  height: 54px;
  margin: 0;
  --box-shadow: 0 4px 12px rgba(0,0,0,0.3);
}

.gold-btn {
  --background: #FFD700;
  --color: #000000;
  --background-activated: #e6c200;
}

.green-btn {
  --background: #28a745;
  --color: #ffffff;
}

.status-note {
  text-align: right;
  font-size: 12px;
  color: #888;
  font-style: italic;
  margin: 0;
}

/* ─── Historique ─── */
.historique-container {
  padding: 0 16px 40px;
}

.historique-container h2 {
  font-size: 20px;
  font-weight: 700;
  margin: 0 0 4px 0;
  color: #ffffff;
}

.subtitle {
  font-size: 12px;
  color: #888;
  margin: 0 0 20px 0;
}

.timeline {
  display: flex;
  flex-direction: column;
  gap: 16px;
}

.repair-card-dark {
  background-color: #1a1a1a;
  border-radius: 16px;
  overflow: hidden;
  position: relative;
  transition: all 0.3s ease;
  border: 1px solid #333;
}

/* Badge overlay */
.status-badge {
  position: absolute;
  top: 0;
  right: 0;
  padding: 4px 12px;
  font-size: 10px;
  font-weight: 700;
  border-bottom-left-radius: 12px;
  text-transform: uppercase;
}

.status-waiting { background: #666; color: #fff; }
.status-processing { background: #FFD700; color: #000; }
.status-repaired { background: #28a745; color: #fff; }
.status-default { background: #333; color: #aaa; }

.card-header-clickable {
  padding: 16px;
  cursor: pointer;
}

.date-line {
  font-size: 11px;
  color: #888;
  margin-bottom: 4px;
}

.card-title-row {
  font-size: 15px;
  font-weight: 600;
  color: #fff;
  margin-bottom: 8px;
}

.see-details {
  display: flex;
  align-items: center;
  gap: 6px;
  font-size: 12px;
  color: #fff;
  font-weight: 600;
  justify-content: flex-end;
}

/* Expanded Content */
.card-expanded-content {
  background-color: #252525;
  padding: 0;
  border-top: 1px solid #333;
  animation: slideDown 0.3s ease;
}

.details-list {
  display: flex;
  flex-direction: column;
}

.detail-item {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 14px 16px;
  border-bottom: 1px solid #333;
}

.detail-name {
  font-size: 14px;
  color: #ddd;
}

.icon-success { color: #28a745; font-size: 20px; }
.icon-pending { color: #FFD700; font-size: 20px; animation: spin 2s linear infinite; }

.total-row {
  display: flex;
  justify-content: space-between;
  padding: 16px;
  font-size: 14px;
  font-weight: bold;
  color: #fff;
}

.bottom-status-bar {
  text-align: center;
  padding: 6px;
  font-size: 11px;
  font-weight: bold;
  text-transform: uppercase;
}

/* Animations */
@keyframes spin { 100% { transform: rotate(360deg); } }
@keyframes slideDown { from { opacity: 0; transform: translateY(-10px); } to { opacity: 1; transform: translateY(0); } }

/* ─── Modal Utils ─── */
.custom-modal { --background: transparent; }
.modal-wrapper-custom { background: #1a1a1a; height: 100%; display: flex; flex-direction: column; }
.dark-modal-content { --background: #1a1a1a; --color: #fff; }
.dark-list { background: transparent; }
.dark-item { --background: #252525; --color: #fff; --border-color: #444; margin-bottom: 8px; border-radius: 8px; }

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
  width: 75%;
  max-width: 320px;
  height: 100%;
  background: #121212;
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

.notif-btn {
  position: relative;
}

.notif-dot {
  position: absolute;
  top: 10px;
  right: 10px;
  width: 10px;
  height: 10px;
  background-color: #ff3b30;
  border-radius: 50%;
  border: 2px solid #000;
}

@keyframes fadeIn {
  from { opacity: 0; }
  to { opacity: 1; }
}
</style>

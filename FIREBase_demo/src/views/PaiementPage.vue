<template>
  <ion-page>
    <ion-content class="page-content" :fullscreen="true">
      <!-- Navbar Custom -->
      <div class="custom-navbar">
        <ion-button fill="clear" color="light" @click="router.back()">
          <ion-icon :icon="arrowBackOutline" slot="icon-only" size="large"></ion-icon>
        </ion-button>
        <h1 class="page-title">Paiement</h1>
        <div style="width: 48px;"></div> <!-- Spacer -->
      </div>

      <!-- Chargement -->
      <div v-if="loading" class="loading-container">
        <ion-spinner color="warning"></ion-spinner>
      </div>

      <!-- Panne non trouvée -->
      <div v-else-if="!panneData" class="empty-state">
        <div class="empty-icon-wrapper danger">
          <ion-icon :icon="alertCircleOutline" class="empty-icon"></ion-icon>
        </div>
        <h2>Fiche introuvable</h2>
        <ion-button color="light" fill="outline" @click="router.push('/voitures')">Retour</ion-button>
      </div>

      <!-- Page de paiement -->
      <div v-else class="main-content">
        
        <!-- Info voiture -->
        <div class="info-card">
          <div class="car-icon-section">
            <ion-icon :icon="carSportOutline" class="gold-icon"></ion-icon>
            <div class="vl"></div>
          </div>
          <div class="car-text">
            <h2>{{ voitureInfo.marque }} {{ voitureInfo.modele }}</h2>
            <p>{{ voitureInfo.immatriculation }}</p>
            <div class="status-chip" :class="panneData.status === STATUS_PANNE.PAYE ? 'success' : 'ready'">
              <ion-icon :icon="panneData.status === STATUS_PANNE.PAYE ? checkmarkCircleOutline : storefrontOutline"></ion-icon>
              <span>{{ panneData.status === STATUS_PANNE.PAYE ? 'Payée & Récupérée' : 'Prête à récupérer' }}</span>
            </div>
          </div>
        </div>

        <div class="section-title">
          <ion-icon :icon="receiptOutline"></ion-icon>
          <h3>Facture</h3>
        </div>

        <!-- Liste des réparations (Facture) -->
        <div class="invoice-container">
          <div class="invoice-header">
            <span>Désignation</span>
            <span>Prix</span>
          </div>
          
          <div class="invoice-items">
            <div v-for="detail in details" :key="detail.id" class="invoice-item">
              <div class="item-desc">
                <span class="item-name">{{ detail.typePanneInfo?.nom || 'Autre' }}</span>
                <span class="item-sub">{{ detail.typePanneInfo?.description }}</span>
              </div>
              <div class="item-price">
                {{ formatPrix(detail.typePanneInfo?.prix_reparation) }}
              </div>
            </div>
          </div>

          <div class="invoice-total">
            <span>Total à payer</span>
            <span class="total-value">{{ formatPrix(total) }}</span>
          </div>
        </div>

        <!-- Bouton Payer -->
        <div class="action-container">
          <ion-button 
            v-if="panneData.status !== STATUS_PANNE.PAYE"
            expand="block" 
            class="pay-btn"
            :disabled="submitting"
            @click="handlePayer"
          >
            <ion-icon slot="start" :icon="cardOutline"></ion-icon>
            {{ submitting ? 'Traitement...' : 'CONFIRMER LE PAIEMENT' }}
          </ion-button>

          <!-- Déjà payé -->
          <div v-else class="success-card">
            <ion-icon :icon="checkmarkCircleOutline"></ion-icon>
            <div>
              <h3>Paiement effectué</h3>
              <p>Merci ! Bonne route.</p>
            </div>
          </div>
        </div>

      </div>
    </ion-content>
  </ion-page>
</template>

<script setup>
import { ref, computed } from 'vue';
import { useRoute, useRouter } from 'vue-router';
import { 
  IonPage, IonHeader, IonToolbar, IonTitle, IonContent, IonButtons, IonBackButton,
  IonCard, IonCardHeader, IonCardTitle, IonCardSubtitle, IonCardContent,
  IonList, IonItem, IonLabel, IonIcon, IonChip, IonNote, IonButton, IonSpinner,
  alertController, onIonViewWillEnter
} from '@ionic/vue';
import { 
  carOutline, carSportOutline, checkmarkCircleOutline, alertCircleOutline, 
  storefrontOutline, receiptOutline, cardOutline, arrowBackOutline, hammerOutline
} from 'ionicons/icons';
import { getDoc, doc } from 'firebase/firestore';
import { db } from '../firebase';
import { useAuth } from '../composables/useAuth';
import { useVoitures } from '../composables/useVoitures';
import { 
  usePannes, usePannesDetaille, useTypesPanne, 
  formatPrix, STATUS_PANNE 
} from '../composables/usePannes';

const route = useRoute();
const router = useRouter();
const { user } = useAuth();
const { getVoitureById, currentVoiture, setEnReparation } = useVoitures();
const { updatePanneStatus } = usePannes();
const { pannesDetaille, getDetailsByPanne } = usePannesDetaille();
const { getTypePanneById } = useTypesPanne();

const loading = ref(true);
const submitting = ref(false);
const panneData = ref(null);
const voitureInfo = ref({});
const details = ref([]);

const total = computed(() => {
  return details.value.reduce((sum, d) => {
    return sum + (d.typePanneInfo?.prix_reparation || 0);
  }, 0);
});

const loadData = async () => {
  loading.value = true;

  if (!user.value) {
    router.push('/login');
    return;
  }

  const panneId = route.query.id_panne;
  if (!panneId) {
    panneData.value = null;
    loading.value = false;
    return;
  }

  try {
    // 1. Charger la panne depuis Firestore
    const panneDoc = await getDoc(doc(db, 'pannes', panneId));
    
    if (!panneDoc.exists()) {
      panneData.value = null;
      loading.value = false;
      return;
    }

    panneData.value = { id: panneDoc.id, ...panneDoc.data() };

    // 2. Charger la voiture associée
    await getVoitureById(panneData.value.id_voiture);
    voitureInfo.value = currentVoiture.value || {};

    // 3. Charger les pannes_detaille + enrichir avec les infos types_panne
    await getDetailsByPanne(panneId);
    for (let detail of pannesDetaille.value) {
      const typeInfo = await getTypePanneById(detail.id_typePanne);
      detail.typePanneInfo = typeInfo;
    }
    details.value = [...pannesDetaille.value];

  } catch (err) {
    console.error('Erreur chargement paiement:', err);
    panneData.value = null;
  } finally {
    loading.value = false;
  }
};

const handlePayer = async () => {
  submitting.value = true;

  try {
    // 1. UPDATE pannes SET status = 'payer'
    await updatePanneStatus(panneData.value.id, STATUS_PANNE.PAYE);

    // 2. UPDATE voitures SET en_reparation = FALSE
    await setEnReparation(panneData.value.id_voiture, false);

    // 3. Afficher confirmation
    const alert = await alertController.create({
      header: 'Paiement confirmé ✓',
      message: `Paiement de ${formatPrix(total.value)} effectué avec succès.\nVotre voiture est prête à être récupérée !`,
      buttons: [{
        text: 'OK',
        handler: () => {
          router.push('/voitures');
        }
      }]
    });
    await alert.present();

    // 4. Recharger pour afficher l'état "Déjà payé"
    await loadData();

  } catch (err) {
    console.error('Erreur paiement:', err);
    const alert = await alertController.create({
      header: 'Erreur',
      message: 'Erreur lors du paiement. Veuillez réessayer.',
      buttons: ['OK']
    });
    await alert.present();
  } finally {
    submitting.value = false;
  }
};

onIonViewWillEnter(loadData);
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
  margin-bottom: 20px;
}

.page-title {
  font-size: 20px;
  font-weight: 700;
  color: #ffffff;
  margin: 0;
}

/* ─── Info Card ─── */
.info-card {
  background-color: #1a1a1a;
  border-radius: 20px;
  padding: 20px;
  margin: 0 16px 24px;
  display: flex;
  align-items: center;
  gap: 16px;
  border: 1px solid #333;
}

.car-icon-section {
  display: flex;
  align-items: center;
  gap: 16px;
}

.gold-icon {
  font-size: 40px;
  color: #FFD700;
}

.vl {
  width: 1px;
  height: 40px;
  background: #333;
}

.car-text h2 {
  margin: 0 0 4px 0;
  font-size: 18px;
  color: #fff;
  font-weight: 700;
}

.car-text p {
  margin: 0 0 8px 0;
  font-size: 14px;
  color: #ccc;
}

.status-chip {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  padding: 4px 10px;
  border-radius: 20px;
  font-size: 12px;
  font-weight: 700;
}

.status-chip.ready {
  background: rgba(255, 215, 0, 0.2);
  color: #FFD700;
  border: 1px solid rgba(255, 215, 0, 0.4);
}

.status-chip.success {
  background: rgba(40, 167, 69, 0.2);
  color: #28a745;
  border: 1px solid rgba(40, 167, 69, 0.4);
}

/* ─── Invoice Section ─── */
.section-title {
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 0 20px;
  margin-bottom: 12px;
  color: #FFD700;
  font-size: 18px;
  font-weight: 600;
}

.invoice-container {
  background: #1a1a1a;
  border-radius: 16px;
  margin: 0 16px 24px;
  overflow: hidden;
  border: 1px solid #333;
}

.invoice-header {
  display: flex;
  justify-content: space-between;
  padding: 12px 16px;
  background: #252525;
  color: #888;
  font-size: 12px;
  text-transform: uppercase;
  font-weight: 600;
  letter-spacing: 0.5px;
}

.invoice-items {
  padding: 0 16px;
}

.invoice-item {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 16px 0;
  border-bottom: 1px solid #2a2a2a;
}

.item-desc {
  display: flex;
  flex-direction: column;
}

.item-name {
  color: #fff;
  font-size: 14px;
  font-weight: 500;
}

.item-sub {
  color: #666;
  font-size: 12px;
}

.item-price {
  color: #fff;
  font-weight: 600;
}

.invoice-total {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 20px 16px;
  background: #FFD700; /* Gold Bar */
  color: #000;
}

.invoice-total span:first-child {
  font-weight: 600;
  font-size: 14px;
  text-transform: uppercase;
}

.total-value {
  font-size: 20px;
  font-weight: 800;
}

/* ─── Action Button ─── */
.action-container {
  padding: 0 16px;
}

.pay-btn {
  --background: #28a745;
  --color: #fff;
  --border-radius: 12px;
  height: 56px;
  font-weight: 800;
  font-size: 16px;
  --box-shadow: 0 4px 12px rgba(40, 167, 69, 0.3);
}

.success-card {
  background: rgba(40, 167, 69, 0.2);
  border: 1px solid #28a745;
  border-radius: 16px;
  padding: 20px;
  display: flex;
  align-items: center;
  gap: 16px;
  color: #fff;
}

.success-card ion-icon {
  font-size: 32px;
  color: #28a745;
}

.success-card h3 {
  margin: 0;
  font-size: 16px;
  font-weight: 700;
}

.success-card p {
  margin: 0;
  font-size: 12px;
  color: #ddd;
}

/* ─── States ─── */
.loading-container {
  display: flex;
  justify-content: center;
  margin-top: 50px;
}

.empty-state {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  margin-top: 80px;
  color: #666;
}

.empty-icon-wrapper.danger {
  background: rgba(255, 59, 48, 0.1);
  width: 64px;
  height: 64px;
  border-radius: 50%;
  display: flex;
  align-items: center;
  justify-content: center;
  margin-bottom: 16px;
}

.empty-icon { font-size: 32px; color: #ff3b30; }

</style>

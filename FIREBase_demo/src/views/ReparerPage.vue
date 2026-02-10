<template>
  <ion-page>
    <ion-header>
      <ion-toolbar color="primary">
        <ion-buttons slot="start">
          <ion-back-button default-href="/voitures"></ion-back-button>
        </ion-buttons>
        <ion-title>Declarer Reparation</ion-title>
      </ion-toolbar>
    </ion-header>
    <ion-content class="ion-padding">
      <div v-if="loading" class="loading-container">
        <ion-spinner></ion-spinner>
        <p>Chargement...</p>
      </div>
      <div v-else-if="currentVoiture">
        <!-- Info Voiture -->
        <ion-card>
          <ion-card-header>
            <ion-card-title>{{ currentVoiture.marque }} {{ currentVoiture.modele }}</ion-card-title>
            <ion-card-subtitle>{{ currentVoiture.immatriculation }}</ion-card-subtitle>
          </ion-card-header>
        </ion-card>
        <!-- Selection des types de panne -->
        <h3>Selectionnez les pannes :</h3>
        <ion-list>
          <ion-item v-for="tp in typesPanne" :key="tp.id">
            <ion-checkbox slot="start" :checked="selectedTypes.includes(tp.id)" @ionChange="toggleType(tp.id, $event)"></ion-checkbox>
            <ion-label>
              <h2>{{ tp.nom }}</h2>
              <p>{{ tp.description }}</p>
            </ion-label>
            <ion-note slot="end" color="primary">{{ formatPrix(tp.prix_reparation) }}</ion-note>
          </ion-item>
        </ion-list>
        <!-- Total -->
        <ion-card v-if="selectedTypes.length > 0" color="light">
          <ion-card-content>
            <h2>Total : <strong>{{ formatPrix(totalPrix) }}</strong></h2>
            <p>{{ selectedTypes.length }} panne(s) selectionnee(s)</p>
          </ion-card-content>
        </ion-card>
        <!-- Bouton Valider -->
        <div class="ion-padding">
          <ion-button expand="block" color="success" @click="handleValider" :disabled="selectedTypes.length === 0 || submitting">
            <ion-spinner v-if="submitting"></ion-spinner>
            <span v-else>Valider la reparation</span>
          </ion-button>
        </div>
      </div>
      <div v-else class="empty-state">
        <p>Voiture non trouvee</p>
      </div>
    </ion-content>
  </ion-page>
</template>
<script setup>
import { ref, computed, onMounted } from 'vue';
import { useRoute, useRouter } from 'vue-router';
import { IonPage, IonHeader, IonToolbar, IonTitle, IonContent, IonButtons, IonBackButton, IonCard, IonCardHeader, IonCardTitle, IonCardSubtitle, IonCardContent, IonList, IonItem, IonLabel, IonCheckbox, IonNote, IonButton, IonSpinner } from '@ionic/vue';
import { useAuth } from '../composables/useAuth';
import { useVoitures } from '../composables/useVoitures';
import { useTypesPanne, usePannes, usePannesDetaille, formatPrix } from '../composables/usePannes';

const route = useRoute();
const router = useRouter();
const { user } = useAuth();
const { currentVoiture, getVoitureById, setEnReparation } = useVoitures();
const { typesPanne, getTypesPanne } = useTypesPanne();
const { createPanne } = usePannes();
const { addPanneDetaille } = usePannesDetaille();

const loading = ref(true);
const submitting = ref(false);
const selectedTypes = ref([]);

const totalPrix = computed(() => {
  return selectedTypes.value.reduce((total, typeId) => {
    const tp = typesPanne.value.find(t => t.id === typeId);
    return total + (tp?.prix_reparation || 0);
  }, 0);
});

onMounted(async () => {
  if (!user.value) { router.push('/login'); return; }
  const voitureId = route.params.id;
  await Promise.all([getVoitureById(voitureId), getTypesPanne()]);
  loading.value = false;
});

const toggleType = (typeId, event) => {
  if (event.detail.checked) {
    if (!selectedTypes.value.includes(typeId)) {
      selectedTypes.value.push(typeId);
    }
  } else {
    selectedTypes.value = selectedTypes.value.filter(id => id !== typeId);
  }
};

const handleValider = async () => {
  if (selectedTypes.value.length === 0) return;
  submitting.value = true;
  try {
    // 1. Creer la panne principale
    const panne = await createPanne({
      id_user: user.value.uid,
      id_voiture: currentVoiture.value.id
    });
    // 2. Ajouter les details de panne
    for (const typeId of selectedTypes.value) {
      await addPanneDetaille({
        id_pannes: panne.id,
        id_typePanne: typeId
      });
    }
    // 3. Mettre a jour en_reparation = true
    await setEnReparation(currentVoiture.value.id, true);
    // 4. Retourner a la liste
    router.push('/voitures');
  } catch (err) {
    console.error('Erreur:', err);
    alert('Erreur lors de la creation de la reparation');
  } finally {
    submitting.value = false;
  }
};
</script>
<style scoped>
.loading-container { display: flex; flex-direction: column; align-items: center; padding: 50px; }
.empty-state { text-align: center; padding: 50px; }
h3 { margin: 20px 0 10px; }
</style>

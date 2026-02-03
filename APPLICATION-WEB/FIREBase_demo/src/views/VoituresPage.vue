<template>
  <ion-page>
    <ion-header>
      <ion-toolbar color="primary">
        <ion-buttons slot="start">
          <ion-back-button default-href="/home"></ion-back-button>
        </ion-buttons>
        <ion-title>Mes Voitures</ion-title>
        <ion-buttons slot="end">
          <ion-button @click="openAddModal">
            <ion-icon slot="icon-only" :icon="addOutline"></ion-icon>
          </ion-button>
        </ion-buttons>
      </ion-toolbar>
    </ion-header>
    <ion-content class="ion-padding">
      <div v-if="loading" class="loading-container">
        <ion-spinner></ion-spinner>
      </div>
      <div v-else-if="voitures.length === 0" class="empty-state">
        <h2>Aucune voiture</h2>
        <ion-button @click="openAddModal">Ajouter</ion-button>
      </div>
      <ion-list v-else>
        <ion-item v-for="v in voitures" :key="v.id" button @click="openDetailModal(v)">
          <ion-label>
            <h2>{{ v.marque }} {{ v.modele }}</h2>
            <p>{{ v.annee }} - {{ v.matricule }}</p>
          </ion-label>
        </ion-item>
      </ion-list>
    </ion-content>
    <ion-modal :is-open="isModalOpen" @didDismiss="closeModal">
      <ion-header>
        <ion-toolbar>
          <ion-title>{{ isEditMode ? 'Modifier' : 'Ajouter' }}</ion-title>
          <ion-buttons slot="end"><ion-button @click="closeModal">X</ion-button></ion-buttons>
        </ion-toolbar>
      </ion-header>
      <ion-content class="ion-padding">
        <ion-item><ion-label position="floating">Marque</ion-label><ion-input v-model="formData.marque"></ion-input></ion-item>
        <ion-item><ion-label position="floating">Modele</ion-label><ion-input v-model="formData.modele"></ion-input></ion-item>
        <ion-item><ion-label position="floating">Annee</ion-label><ion-input v-model="formData.annee" type="number"></ion-input></ion-item>
        <ion-item><ion-label position="floating">Matricule</ion-label><ion-input v-model="formData.matricule"></ion-input></ion-item>
        <div v-if="!isEditMode && typesPanneList.length > 0" class="ion-padding">
          <p>Pannes:</p>
          <ion-item v-for="tp in typesPanneList" :key="tp.id">
            <ion-checkbox slot="start" :checked="selectedPannes.includes(tp.id)" @ionChange="togglePanne(tp.id, $event)"></ion-checkbox>
            <ion-label>{{ tp.nom }}</ion-label>
          </ion-item>
        </div>
        <ion-button expand="block" @click="handleSubmit">Enregistrer</ion-button>
      </ion-content>
    </ion-modal>
    <ion-modal :is-open="isDetailModalOpen" @didDismiss="closeDetailModal">
      <ion-header>
        <ion-toolbar>
          <ion-title>Details</ion-title>
          <ion-buttons slot="end"><ion-button @click="closeDetailModal">X</ion-button></ion-buttons>
        </ion-toolbar>
      </ion-header>
      <ion-content class="ion-padding" v-if="selectedVoiture">
        <h2>{{ selectedVoiture.marque }} {{ selectedVoiture.modele }}</h2>
        <p>Annee: {{ selectedVoiture.annee }}</p>
        <p>Matricule: {{ selectedVoiture.matricule }}</p>
        <h3>Pannes</h3>
        <ion-button size="small" @click="openAddPanneModal">+ Panne</ion-button>
        <ion-list>
          <ion-item v-for="p in voiturePannes" :key="p.id">
            <ion-label>{{ p.typePanneNom }} - {{ formatPrix(p.prix) }}</ion-label>
          </ion-item>
        </ion-list>
      </ion-content>
    </ion-modal>
    <ion-modal :is-open="isAddPanneModalOpen" @didDismiss="closeAddPanneModal">
      <ion-header>
        <ion-toolbar>
          <ion-title>Ajouter panne</ion-title>
          <ion-buttons slot="end"><ion-button @click="closeAddPanneModal">X</ion-button></ion-buttons>
        </ion-toolbar>
      </ion-header>
      <ion-content class="ion-padding">
        <ion-item v-for="tp in typesPanneList" :key="tp.id">
          <ion-checkbox slot="start" :checked="newPannesSelected.includes(tp.id)" @ionChange="toggleNewPanne(tp.id, $event)"></ion-checkbox>
          <ion-label>{{ tp.nom }}</ion-label>
        </ion-item>
        <ion-button expand="block" @click="handleAddPannes">Ajouter</ion-button>
      </ion-content>
    </ion-modal>
  </ion-page>
</template>
<script setup>
import { ref, onMounted } from 'vue';
import { useRouter } from 'vue-router';
import { IonPage, IonHeader, IonToolbar, IonTitle, IonContent, IonButtons, IonButton, IonBackButton, IonIcon, IonList, IonItem, IonLabel, IonSpinner, IonModal, IonInput, IonCheckbox } from '@ionic/vue';
import { addOutline } from 'ionicons/icons';
import { useAuth } from '../composables/useAuth';
import { useVoitures } from '../composables/useVoitures';
import { usePannes, useTypesPanne, useStatusPanne, formatPrix } from '../composables/usePannes';
const router = useRouter();
const { user } = useAuth();
const { voitures, loading, getVoituresByUser, addVoiture, updateVoiture } = useVoitures();
const { pannes: voiturePannes, getPannesByVoiture, addPannesForVoiture } = usePannes();
const { typesPanne: typesPanneList, getAllTypesPanne } = useTypesPanne();
const { statusPanne: statusPanneList, getAllStatusPanne } = useStatusPanne();
const isModalOpen = ref(false);
const isEditMode = ref(false);
const isDetailModalOpen = ref(false);
const isAddPanneModalOpen = ref(false);
const currentVoiture = ref(null);
const selectedVoiture = ref(null);
const selectedPannes = ref([]);
const newPannesSelected = ref([]);
const formData = ref({ marque: '', modele: '', annee: 2024, matricule: '' });
onMounted(async () => {
  if (!user.value) { router.push('/login'); return; }
  await Promise.all([getAllTypesPanne(), getAllStatusPanne(), getVoituresByUser(user.value.uid)]);
});
const togglePanne = (id, e) => { if (e.detail.checked && !selectedPannes.value.includes(id)) selectedPannes.value.push(id); else selectedPannes.value = selectedPannes.value.filter(i => i !== id); };
const toggleNewPanne = (id, e) => { if (e.detail.checked && !newPannesSelected.value.includes(id)) newPannesSelected.value.push(id); else newPannesSelected.value = newPannesSelected.value.filter(i => i !== id); };
const openAddModal = () => { isEditMode.value = false; formData.value = { marque: '', modele: '', annee: 2024, matricule: '' }; selectedPannes.value = []; isModalOpen.value = true; };
const openEditModal = (v) => { isEditMode.value = true; currentVoiture.value = v; formData.value = { ...v }; isModalOpen.value = true; };
const closeModal = () => { isModalOpen.value = false; };
const openDetailModal = async (v) => { selectedVoiture.value = v; isDetailModalOpen.value = true; await getPannesByVoiture(v.id); };
const closeDetailModal = () => { isDetailModalOpen.value = false; };
const openAddPanneModal = () => { newPannesSelected.value = []; isAddPanneModalOpen.value = true; };
const closeAddPanneModal = () => { isAddPanneModalOpen.value = false; };
const handleSubmit = async () => {
  if (isEditMode.value) await updateVoiture(currentVoiture.value.id, formData.value);
  else {
    const v = await addVoiture(user.value.uid, formData.value);
    if (selectedPannes.value.length > 0 && statusPanneList.value[0]) await addPannesForVoiture(v.id, user.value.uid, selectedPannes.value, statusPanneList.value[0].id, typesPanneList.value);
  }
  closeModal();
};
const handleAddPannes = async () => {
  if (selectedVoiture.value && newPannesSelected.value.length && statusPanneList.value[0]) {
    await addPannesForVoiture(selectedVoiture.value.id, user.value.uid, newPannesSelected.value, statusPanneList.value[0].id, typesPanneList.value);
    await getPannesByVoiture(selectedVoiture.value.id);
  }
  closeAddPanneModal();
};
</script>
<style scoped>
.loading-container { display: flex; justify-content: center; padding: 50px; }
.empty-state { text-align: center; padding: 50px; }
</style>

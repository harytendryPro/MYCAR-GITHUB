<template>
  <ion-page>
    <ion-header>
      <ion-toolbar color="primary">
        <ion-buttons slot="start">
          <ion-back-button default-href="/voitures"></ion-back-button>
        </ion-buttons>
        <ion-title>Types de Panne</ion-title>
        <ion-buttons slot="end">
          <ion-button @click="openAddModal">
            <ion-icon slot="icon-only" :icon="addOutline"></ion-icon>
          </ion-button>
        </ion-buttons>
      </ion-toolbar>
    </ion-header>
    <ion-content class="ion-padding">
      <div v-if="loading && typesPanne.length === 0" class="loading-container">
        <ion-spinner></ion-spinner>
        <p>Chargement...</p>
      </div>
      <div v-else-if="typesPanne.length === 0" class="empty-state">
        <h2>Aucun type de panne</h2>
        <ion-button @click="openAddModal">Ajouter un type</ion-button>
      </div>
      <ion-list v-else>
        <ion-item-sliding v-for="type in typesPanne" :key="type.id">
          <ion-item>
            <ion-label>
              <h2>{{ type.nom }}</h2>
              <p>{{ type.description }}</p>
              <p><ion-text color="primary">{{ formatPrix(type.prix_reparation) }}</ion-text> - {{ formatDuree(type.dureeReparationParSeconde) }}</p>
            </ion-label>
          </ion-item>
          <ion-item-options side="end">
            <ion-item-option color="warning" @click="openEditModal(type)">Modifier</ion-item-option>
            <ion-item-option color="danger" @click="handleDelete(type.id)">Supprimer</ion-item-option>
          </ion-item-options>
        </ion-item-sliding>
      </ion-list>
    </ion-content>
    <!-- Modal -->
    <ion-modal :is-open="isModalOpen" @didDismiss="closeModal">
      <ion-header>
        <ion-toolbar color="primary">
          <ion-title>{{ isEditMode ? 'Modifier' : 'Ajouter' }}</ion-title>
          <ion-buttons slot="end"><ion-button @click="closeModal">Fermer</ion-button></ion-buttons>
        </ion-toolbar>
      </ion-header>
      <ion-content class="ion-padding">
        <ion-item>
          <ion-label position="floating">Nom *</ion-label>
          <ion-input v-model="formData.nom" type="text" required></ion-input>
        </ion-item>
        <ion-item>
          <ion-label position="floating">Description</ion-label>
          <ion-textarea v-model="formData.description" rows="2"></ion-textarea>
        </ion-item>
        <ion-item>
          <ion-label position="floating">Prix reparation (MGA) *</ion-label>
          <ion-input v-model="formData.prix_reparation" type="number" min="0"></ion-input>
        </ion-item>
        <ion-item>
          <ion-label position="floating">Duree (secondes) *</ion-label>
          <ion-input v-model="formData.dureeReparationParSeconde" type="number" min="0"></ion-input>
        </ion-item>
        <ion-note class="ion-padding">Apercu : {{ formatDuree(formData.dureeReparationParSeconde || 0) }}</ion-note>
        <div class="ion-padding">
          <ion-button expand="block" @click="handleSubmit" :disabled="loading">Enregistrer</ion-button>
        </div>
      </ion-content>
    </ion-modal>
  </ion-page>
</template>
<script setup>
import { ref, onMounted } from 'vue';
import { useRouter } from 'vue-router';
import { IonPage, IonHeader, IonToolbar, IonTitle, IonContent, IonButtons, IonButton, IonBackButton, IonIcon, IonList, IonItem, IonItemSliding, IonItemOption, IonItemOptions, IonLabel, IonText, IonSpinner, IonModal, IonInput, IonTextarea, IonNote } from '@ionic/vue';
import { addOutline } from 'ionicons/icons';
import { useAuth } from '../composables/useAuth';
import { useTypesPanne, formatPrix, formatDuree } from '../composables/usePannes';

const router = useRouter();
const { user } = useAuth();
const { typesPanne, loading, getTypesPanne, addTypePanne, updateTypePanne, deleteTypePanne } = useTypesPanne();

const isModalOpen = ref(false);
const isEditMode = ref(false);
const currentType = ref(null);
const formData = ref({ nom: '', description: '', prix_reparation: 0, dureeReparationParSeconde: 0 });

onMounted(async () => {
  if (!user.value) { router.push('/login'); return; }
  await getTypesPanne();
});

const openAddModal = () => {
  isEditMode.value = false;
  formData.value = { nom: '', description: '', prix_reparation: 0, dureeReparationParSeconde: 3600 };
  isModalOpen.value = true;
};

const openEditModal = (type) => {
  isEditMode.value = true;
  currentType.value = type;
  formData.value = { nom: type.nom, description: type.description || '', prix_reparation: type.prix_reparation, dureeReparationParSeconde: type.dureeReparationParSeconde };
  isModalOpen.value = true;
};

const closeModal = () => { isModalOpen.value = false; };

const handleSubmit = async () => {
  if (!formData.value.nom) { alert('Le nom est requis'); return; }
  if (isEditMode.value) {
    await updateTypePanne(currentType.value.id, formData.value);
  } else {
    await addTypePanne(formData.value);
  }
  await getTypesPanne();
  closeModal();
};

const handleDelete = async (id) => {
  if (confirm('Supprimer ce type de panne ?')) {
    await deleteTypePanne(id);
    await getTypesPanne();
  }
};
</script>
<style scoped>
.loading-container { display: flex; flex-direction: column; align-items: center; padding: 50px; }
.empty-state { text-align: center; padding: 50px; }
</style>

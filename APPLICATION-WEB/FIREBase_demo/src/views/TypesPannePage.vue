<template>
  <ion-page>
    <ion-header>
      <ion-toolbar color="primary">
        <ion-buttons slot="start">
          <ion-back-button default-href="/home"></ion-back-button>
        </ion-buttons>
        <ion-title>Types de Panne</ion-title>
        <ion-buttons slot="end">
          <ion-button @click="openAddModal">
            <ion-icon slot="icon-only" :icon="addOutline"></ion-icon>
          </ion-button>
        </ion-buttons>
      </ion-toolbar>
    </ion-header>

    <ion-content :fullscreen="true" class="ion-padding">
      <!-- Loading -->
      <div v-if="loading && typesPanne.length === 0" class="loading-container">
        <ion-spinner name="crescent"></ion-spinner>
        <p>Chargement des types de panne...</p>
      </div>

      <!-- Liste vide -->
      <div v-else-if="!loading && typesPanne.length === 0" class="empty-state">
        <ion-icon :icon="constructOutline" class="empty-icon"></ion-icon>
        <h2>Aucun type de panne</h2>
        <p>Ajoutez vos premiers types de panne</p>
        <ion-button @click="openAddModal">
          <ion-icon slot="start" :icon="addOutline"></ion-icon>
          Ajouter un type
        </ion-button>
      </div>

      <!-- Liste des types -->
      <ion-list v-else>
        <ion-item-sliding v-for="type in typesPanne" :key="type.id">
          <ion-item>
            <ion-icon :icon="buildOutline" slot="start" color="primary"></ion-icon>
            <ion-label>
              <h2>{{ type.nom }}</h2>
              <p>{{ type.description }}</p>
              <p class="info-prix">
                <ion-text color="primary">{{ formatPrix(type.prix) }}</ion-text>
                <span> • </span>
                <ion-text color="medium">{{ formatDuree(type.dureeSeconde) }}</ion-text>
              </p>
            </ion-label>
          </ion-item>

          <ion-item-options side="end">
            <ion-item-option color="warning" @click="openEditModal(type)">
              <ion-icon slot="icon-only" :icon="createOutline"></ion-icon>
            </ion-item-option>
            <ion-item-option color="danger" @click="confirmDelete(type)">
              <ion-icon slot="icon-only" :icon="trashOutline"></ion-icon>
            </ion-item-option>
          </ion-item-options>
        </ion-item-sliding>
      </ion-list>
    </ion-content>

    <!-- Modal Ajout/Modification -->
    <ion-modal :is-open="isModalOpen" @didDismiss="closeModal">
      <ion-header>
        <ion-toolbar color="primary">
          <ion-title>{{ isEditMode ? 'Modifier' : 'Ajouter' }} un type</ion-title>
          <ion-buttons slot="end">
            <ion-button @click="closeModal">Fermer</ion-button>
          </ion-buttons>
        </ion-toolbar>
      </ion-header>

      <ion-content class="ion-padding">
        <form @submit.prevent="handleSubmit">
          <!-- Nom -->
          <ion-item>
            <ion-label position="floating">Nom du type *</ion-label>
            <ion-input
              v-model="formData.nom"
              type="text"
              required
              placeholder="Ex: Frein, Vidange..."
            ></ion-input>
          </ion-item>

          <!-- Description -->
          <ion-item>
            <ion-label position="floating">Description</ion-label>
            <ion-textarea
              v-model="formData.description"
              rows="3"
              placeholder="Description de la réparation..."
            ></ion-textarea>
          </ion-item>

          <!-- Prix -->
          <ion-item>
            <ion-label position="floating">Prix (MGA) *</ion-label>
            <ion-input
              v-model="formData.prix"
              type="number"
              required
              min="0"
              placeholder="Ex: 150000"
            ></ion-input>
          </ion-item>

          <!-- Durée en secondes -->
          <ion-item>
            <ion-label position="floating">Durée (secondes) *</ion-label>
            <ion-input
              v-model="formData.dureeSeconde"
              type="number"
              required
              min="0"
              step="1"
              placeholder="Ex: 3600 (pour 1h)"
            ></ion-input>
          </ion-item>

          <ion-note class="ion-padding">
            Aperçu : {{ formatDuree(formData.dureeSeconde || 0) }}
          </ion-note>

          <!-- Message d'erreur -->
          <ion-text color="danger" v-if="formError">
            <p class="ion-padding">{{ formError }}</p>
          </ion-text>

          <!-- Boutons -->
          <div class="ion-padding">
            <ion-button expand="block" type="submit" :disabled="loading">
              <ion-spinner name="crescent" v-if="loading"></ion-spinner>
              <span v-else>{{ isEditMode ? 'Modifier' : 'Ajouter' }}</span>
            </ion-button>

            <ion-button expand="block" fill="outline" @click="closeModal" :disabled="loading">
              Annuler
            </ion-button>
          </div>
        </form>
      </ion-content>
    </ion-modal>
  </ion-page>
</template>

<script setup>
import { ref, onMounted } from 'vue';
import { useRouter } from 'vue-router';
import {
  IonPage,
  IonHeader,
  IonToolbar,
  IonTitle,
  IonContent,
  IonButtons,
  IonButton,
  IonBackButton,
  IonIcon,
  IonList,
  IonItem,
  IonItemSliding,
  IonItemOptions,
  IonItemOption,
  IonLabel,
  IonSpinner,
  IonModal,
  IonInput,
  IonTextarea,
  IonText,
  IonNote,
  alertController
} from '@ionic/vue';
import {
  addOutline,
  buildOutline,
  createOutline,
  trashOutline,
  constructOutline
} from 'ionicons/icons';
import { useAuth } from '../composables/useAuth';
import { useTypesPanne, formatPrix, formatDuree } from '../composables/usePannes';

const router = useRouter();
const { user } = useAuth();
const { typesPanne, loading, getAllTypesPanne, addTypePanne, updateTypePanne, deleteTypePanne } = useTypesPanne();

const isModalOpen = ref(false);
const isEditMode = ref(false);
const currentType = ref(null);
const formData = ref({
  nom: '',
  description: '',
  prix: 0,
  dureeHeures: 1
});
const formError = ref('');

// Charger les types au montage
onMounted(async () => {
  if (!user.value) {
    router.push('/login');
    return;
  }
  
  try {
    await getAllTypesPanne();
  } catch (err) {
    console.error('Erreur:', err);
  }
});

// Ouvrir modal d'ajout
const openAddModal = () => {
  isEditMode.value = false;
  currentType.value = null;
  formData.value = {
    nom: '',
    description: '',
    prix: 0,
    dureeSeconde: 3600
  };
  formError.value = '';
  isModalOpen.value = true;
};

// Ouvrir modal de modification
const openEditModal = (type) => {
  isEditMode.value = true;
  currentType.value = type;
  formData.value = {
    nom: type.nom,
    description: type.description || '',
    prix: type.prix,
    dureeSeconde: type.dureeSeconde
  };
  formError.value = '';
  isModalOpen.value = true;
};

// Fermer modal
const closeModal = () => {
  isModalOpen.value = false;
  formError.value = '';
};

// Soumettre le formulaire
const handleSubmit = async () => {
  formError.value = '';

  if (!formData.value.nom || formData.value.prix < 0 || formData.value.dureeSeconde < 0) {
    formError.value = 'Veuillez remplir tous les champs obligatoires.';
    return;
  }

  try {
    const data = {
      nom: formData.value.nom,
      description: formData.value.description,
      prix: parseInt(formData.value.prix),
      dureeSeconde: parseInt(formData.value.dureeSeconde)
    };

    if (isEditMode.value && currentType.value) {
      await updateTypePanne(currentType.value.id, data);
      
      const alert = await alertController.create({
        header: 'Succès',
        message: 'Type de panne modifié !',
        buttons: ['OK']
      });
      await alert.present();
    } else {
      await addTypePanne(data);
      
      const alert = await alertController.create({
        header: 'Succès',
        message: 'Type de panne ajouté !',
        buttons: ['OK']
      });
      await alert.present();
    }

    closeModal();
  } catch (err) {
    formError.value = err.message || 'Une erreur est survenue.';
  }
};

// Confirmer suppression
const confirmDelete = async (type) => {
  const alert = await alertController.create({
    header: 'Confirmer la suppression',
    message: `Voulez-vous vraiment supprimer "${type.nom}" ?`,
    buttons: [
      { text: 'Annuler', role: 'cancel' },
      {
        text: 'Supprimer',
        role: 'confirm',
        handler: async () => {
          try {
            await deleteTypePanne(type.id);
            
            const successAlert = await alertController.create({
              header: 'Succès',
              message: 'Type de panne supprimé !',
              buttons: ['OK']
            });
            await successAlert.present();
          } catch (err) {
            console.error('Erreur:', err);
          }
        }
      }
    ]
  });

  await alert.present();
};
</script>

<style scoped>
.loading-container {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  min-height: 300px;
  gap: 15px;
}

.empty-state {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  min-height: 400px;
  text-align: center;
  padding: 20px;
}

.empty-icon {
  font-size: 80px;
  color: var(--ion-color-medium);
  margin-bottom: 20px;
}

.empty-state h2 {
  color: var(--ion-color-dark);
  margin-bottom: 10px;
}

.empty-state p {
  color: var(--ion-color-medium);
  margin-bottom: 20px;
}

.info-prix {
  margin-top: 5px;
}
</style>

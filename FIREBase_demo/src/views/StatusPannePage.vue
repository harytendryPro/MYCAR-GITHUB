<template>
  <ion-page>
    <ion-header>
      <ion-toolbar color="primary">
        <ion-buttons slot="start">
          <ion-back-button default-href="/voitures"></ion-back-button>
        </ion-buttons>
        <ion-title>Status de Panne</ion-title>
        <ion-buttons slot="end">
          <ion-button @click="openAddModal">
            <ion-icon slot="icon-only" :icon="addOutline"></ion-icon>
          </ion-button>
        </ion-buttons>
      </ion-toolbar>
    </ion-header>

    <ion-content :fullscreen="true" class="ion-padding">
      <!-- Loading -->
      <div v-if="loading && statusPanne.length === 0" class="loading-container">
        <ion-spinner name="crescent"></ion-spinner>
        <p>Chargement des status...</p>
      </div>

      <!-- Liste vide -->
      <div v-else-if="!loading && statusPanne.length === 0" class="empty-state">
        <ion-icon :icon="flagOutline" class="empty-icon"></ion-icon>
        <h2>Aucun status</h2>
        <p>Ajoutez vos status de panne</p>
        <ion-button @click="openAddModal">
          <ion-icon slot="start" :icon="addOutline"></ion-icon>
          Ajouter un status
        </ion-button>
      </div>

      <!-- Liste des status -->
      <ion-list v-else>
        <ion-item-sliding v-for="status in statusPanne" :key="status.id">
          <ion-item>
            <ion-badge slot="start" :color="status.color" class="status-badge">
              {{ status.ordre }}
            </ion-badge>
            <ion-label>
              <h2>{{ status.nom }}</h2>
              <p>Code : {{ status.code }}</p>
            </ion-label>
            <ion-badge slot="end" :color="status.color">
              {{ status.color }}
            </ion-badge>
          </ion-item>

          <ion-item-options side="end">
            <ion-item-option color="warning" @click="openEditModal(status)">
              <ion-icon slot="icon-only" :icon="createOutline"></ion-icon>
            </ion-item-option>
            <ion-item-option color="danger" @click="confirmDelete(status)">
              <ion-icon slot="icon-only" :icon="trashOutline"></ion-icon>
            </ion-item-option>
          </ion-item-options>
        </ion-item-sliding>
      </ion-list>

      <!-- Info -->
       <ion-card v-if="statusPanne.length > 0" color="light" class="ion-margin-top">
        <ion-card-content>
          <ion-icon :icon="informationCircleOutline"></ion-icon>
          <!-- <small>L'ordre définit la progression des status (ex: 1=Déclaré, 2=En cours, 3=Résolu, 4=Payé)</small> -->
        </ion-card-content>
      </ion-card>
    </ion-content>

    <!-- Modal Ajout/Modification -->
    <ion-modal :is-open="isModalOpen" @didDismiss="closeModal">
      <ion-header>
        <ion-toolbar color="primary">
          <ion-title>{{ isEditMode ? 'Modifier' : 'Ajouter' }} un status</ion-title>
          <ion-buttons slot="end">
            <ion-button @click="closeModal">Fermer</ion-button>
          </ion-buttons>
        </ion-toolbar>
      </ion-header>

      <ion-content class="ion-padding">
        <form @submit.prevent="handleSubmit">
          <!-- Nom -->
          <ion-item>
            <ion-label position="floating">Nom du status *</ion-label>
            <ion-input
              v-model="formData.nom"
              type="text"
              required
              placeholder="Ex: Déclaré, En cours..."
            ></ion-input>
          </ion-item>

          <!-- Code -->
          <ion-item>
            <ion-label position="floating">Code unique *</ion-label>
            <ion-input
              v-model="formData.code"
              type="text"
              required
              placeholder="Ex: declarer, en_cours..."
            ></ion-input>
          </ion-item>

          <!-- Ordre -->
          <ion-item>
            <ion-label position="floating">Ordre *</ion-label>
            <ion-input
              v-model="formData.ordre"
              type="number"
              required
              min="1"
              placeholder="Ex: 1, 2, 3..."
            ></ion-input>
          </ion-item>

          <!-- Couleur -->
          <ion-list-header>
            <ion-label>Couleur</ion-label>
          </ion-list-header>
          
          <div class="colors-grid">
            <div
              v-for="color in COLORS_AVAILABLE"
              :key="color.id"
              class="color-option"
              :class="{ selected: formData.color === color.id }"
              @click="formData.color = color.id"
            >
              <ion-badge :color="color.id" class="color-badge">
                {{ color.nom }}
              </ion-badge>
            </div>
          </div>

          <!-- Preview -->
          <ion-item lines="none" class="ion-margin-top">
            <ion-label>Aperçu :</ion-label>
            <ion-badge :color="formData.color" slot="end">
              {{ formData.nom || 'Status' }}
            </ion-badge>
          </ion-item>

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
  IonListHeader,
  IonItem,
  IonItemSliding,
  IonItemOptions,
  IonItemOption,
  IonLabel,
  IonSpinner,
  IonModal,
  IonInput,
  IonText,
  IonBadge,
  IonCard,
  IonCardContent,
  alertController
} from '@ionic/vue';
import {
  addOutline,
  createOutline,
  trashOutline,
  flagOutline,
  informationCircleOutline
} from 'ionicons/icons';
import { useAuth } from '../composables/useAuth';
import { useStatusPanne, COLORS_AVAILABLE } from '../composables/usePannes';

const router = useRouter();
const { user } = useAuth();
const { statusPanne, loading, getAllStatusPanne, addStatusPanne, updateStatusPanne, deleteStatusPanne } = useStatusPanne();

const isModalOpen = ref(false);
const isEditMode = ref(false);
const currentStatus = ref(null);
const formData = ref({
  nom: '',
  code: '',
  ordre: 1,
  color: 'primary'
});
const formError = ref('');

// Charger les status au montage
onMounted(async () => {
  if (!user.value) {
    router.push('/login');
    return;
  }
  
  try {
    await getAllStatusPanne();
  } catch (err) {
    console.error('Erreur:', err);
  }
});

// Ouvrir modal d'ajout
const openAddModal = () => {
  isEditMode.value = false;
  currentStatus.value = null;
  formData.value = {
    nom: '',
    code: '',
    ordre: statusPanne.value.length + 1,
    color: 'primary'
  };
  formError.value = '';
  isModalOpen.value = true;
};

// Ouvrir modal de modification
const openEditModal = (status) => {
  isEditMode.value = true;
  currentStatus.value = status;
  formData.value = {
    nom: status.nom,
    code: status.code,
    ordre: status.ordre,
    color: status.color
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

  if (!formData.value.nom || !formData.value.code || !formData.value.ordre) {
    formError.value = 'Veuillez remplir tous les champs obligatoires.';
    return;
  }

  try {
    const data = {
      nom: formData.value.nom,
      code: formData.value.code.toLowerCase().replace(/\s+/g, '_'),
      ordre: parseInt(formData.value.ordre),
      color: formData.value.color
    };

    if (isEditMode.value && currentStatus.value) {
      await updateStatusPanne(currentStatus.value.id, data);
      
      const alert = await alertController.create({
        header: 'Succès',
        message: 'Status modifié !',
        buttons: ['OK']
      });
      await alert.present();
    } else {
      await addStatusPanne(data);
      
      const alert = await alertController.create({
        header: 'Succès',
        message: 'Status ajouté !',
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
const confirmDelete = async (status) => {
  const alert = await alertController.create({
    header: 'Confirmer la suppression',
    message: `Voulez-vous vraiment supprimer "${status.nom}" ?`,
    buttons: [
      { text: 'Annuler', role: 'cancel' },
      {
        text: 'Supprimer',
        role: 'confirm',
        handler: async () => {
          try {
            await deleteStatusPanne(status.id);
            
            const successAlert = await alertController.create({
              header: 'Succès',
              message: 'Status supprimé !',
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

.status-badge {
  min-width: 30px;
  text-align: center;
}

.colors-grid {
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 10px;
  padding: 10px 16px;
}

.color-option {
  cursor: pointer;
  padding: 5px;
  border-radius: 8px;
  border: 2px solid transparent;
  text-align: center;
}

.color-option.selected {
  border-color: var(--ion-color-primary);
  background: var(--ion-color-light);
}

.color-badge {
  width: 100%;
}
</style>

<template>
  <ion-page>
    <ion-header>
      <ion-toolbar color="primary">
        <ion-buttons slot="start">
          <ion-back-button default-href="/voitures" text="Retour"></ion-back-button>
        </ion-buttons>
        <ion-title>Gestion Utilisateurs</ion-title>
      </ion-toolbar>
    </ion-header>

    <ion-content class="ion-padding">
      <!-- Chargement -->
      <div v-if="loading" class="loading-container">
        <ion-spinner></ion-spinner>
        <p>Chargement...</p>
      </div>

      <!-- Liste vide -->
      <div v-else-if="users.length === 0" class="empty-state">
        <ion-icon :icon="peopleOutline" class="empty-icon"></ion-icon>
        <h2>Aucun utilisateur</h2>
        <p>Aucun utilisateur inscrit pour le moment.</p>
      </div>

      <!-- Liste des utilisateurs en temps réel -->
      <ion-list v-else>
        <ion-item-sliding v-for="u in users" :key="u.id">
          <ion-item>
            <ion-icon :icon="personCircleOutline" slot="start" color="primary" size="large"></ion-icon>
            <ion-label>
              <h2 class="user-name">{{ u.username || 'Sans nom' }}</h2>
              <p>
                <ion-icon :icon="mailOutline" size="small"></ion-icon>
                {{ u.email || '—' }}
              </p>
              <p>
                <ion-icon :icon="callOutline" size="small"></ion-icon>
                {{ u.contact || '—' }}
              </p>
              <p class="user-date">
                Inscrit le {{ formatDate(u.createdAt) }}
              </p>
            </ion-label>
          </ion-item>

          <!-- Actions slide -->
          <ion-item-options side="end">
            <ion-item-option color="primary" @click="openEditModal(u)">
              <ion-icon slot="icon-only" :icon="createOutline"></ion-icon>
            </ion-item-option>
            <ion-item-option color="danger" @click="confirmDelete(u)">
              <ion-icon slot="icon-only" :icon="trashOutline"></ion-icon>
            </ion-item-option>
          </ion-item-options>
        </ion-item-sliding>
      </ion-list>

      <!-- Badge temps réel -->
      <div class="realtime-badge">
        <ion-chip color="success" outline>
          <ion-icon :icon="pulseOutline"></ion-icon>
          <ion-label>Temps réel</ion-label>
        </ion-chip>
      </div>
    </ion-content>

    <!-- Modal Modifier Utilisateur -->
    <ion-modal :is-open="isEditModalOpen" @didDismiss="closeEditModal">
      <ion-header>
        <ion-toolbar color="primary">
          <ion-title>Modifier l'utilisateur</ion-title>
          <ion-buttons slot="end">
            <ion-button @click="closeEditModal">Fermer</ion-button>
          </ion-buttons>
        </ion-toolbar>
      </ion-header>
      <ion-content class="ion-padding">
        <ion-item>
          <ion-label position="floating">Nom d'utilisateur</ion-label>
          <ion-input v-model="editForm.username" type="text"></ion-input>
        </ion-item>
        <ion-item>
          <ion-label position="floating">Email</ion-label>
          <ion-input v-model="editForm.email" type="email" disabled></ion-input>
        </ion-item>
        <ion-item>
          <ion-label position="floating">Contact</ion-label>
          <ion-input v-model="editForm.contact" type="tel"></ion-input>
        </ion-item>

        <div class="ion-padding">
          <ion-button expand="block" @click="handleUpdate" :disabled="submitting">
            <ion-spinner v-if="submitting" name="crescent"></ion-spinner>
            <span v-else>Enregistrer</span>
          </ion-button>
        </div>
      </ion-content>
    </ion-modal>
  </ion-page>
</template>

<script setup>
import { ref, onUnmounted } from 'vue';
import {
  IonPage, IonHeader, IonToolbar, IonTitle, IonContent,
  IonButtons, IonButton, IonBackButton, IonIcon,
  IonList, IonItem, IonLabel, IonSpinner,
  IonItemSliding, IonItemOptions, IonItemOption,
  IonModal, IonInput, IonChip,
  alertController, onIonViewWillEnter, onIonViewWillLeave
} from '@ionic/vue';
import {
  peopleOutline, personCircleOutline, mailOutline, callOutline,
  createOutline, trashOutline, pulseOutline
} from 'ionicons/icons';
import { useUsers } from '../composables/useUsers';

const { users, loading, listenUsers, stopListening, updateUser, deleteUser } = useUsers();

const isEditModalOpen = ref(false);
const submitting = ref(false);
const editForm = ref({ id: '', username: '', email: '', contact: '' });

// Démarrer l'écoute temps réel quand on entre sur la page
onIonViewWillEnter(() => {
  listenUsers();
});

// Arrêter l'écoute quand on quitte la page
onIonViewWillLeave(() => {
  stopListening();
});

// Nettoyage en cas de destruction du composant
onUnmounted(() => {
  stopListening();
});

// Formater la date
const formatDate = (timestamp) => {
  if (!timestamp) return '—';
  const date = timestamp.toDate ? timestamp.toDate() : new Date(timestamp);
  return date.toLocaleDateString('fr-FR', {
    day: '2-digit',
    month: 'long',
    year: 'numeric'
  });
};

// Ouvrir le modal de modification
const openEditModal = (user) => {
  editForm.value = {
    id: user.id,
    username: user.username || '',
    email: user.email || '',
    contact: user.contact || ''
  };
  isEditModalOpen.value = true;
};

const closeEditModal = () => {
  isEditModalOpen.value = false;
};

// Enregistrer les modifications
const handleUpdate = async () => {
  if (!editForm.value.username) {
    const alert = await alertController.create({
      header: 'Erreur',
      message: 'Le nom d\'utilisateur est requis.',
      buttons: ['OK']
    });
    await alert.present();
    return;
  }

  submitting.value = true;
  const success = await updateUser(editForm.value.id, {
    username: editForm.value.username,
    contact: editForm.value.contact
  });
  submitting.value = false;

  if (success) {
    closeEditModal();
    const alert = await alertController.create({
      header: 'Succès',
      message: 'Utilisateur mis à jour avec succès.',
      buttons: ['OK']
    });
    await alert.present();
  } else {
    const alert = await alertController.create({
      header: 'Erreur',
      message: 'Impossible de mettre à jour l\'utilisateur.',
      buttons: ['OK']
    });
    await alert.present();
  }
};

// Confirmer la suppression
const confirmDelete = async (user) => {
  const alert = await alertController.create({
    header: 'Confirmer la suppression',
    message: `Voulez-vous vraiment supprimer l'utilisateur "${user.username || user.email}" ?`,
    buttons: [
      { text: 'Annuler', role: 'cancel' },
      {
        text: 'Supprimer',
        role: 'destructive',
        handler: async () => {
          await deleteUser(user.id);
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
  padding: 50px;
}

.empty-state {
  text-align: center;
  padding: 50px;
}

.empty-icon {
  font-size: 64px;
  color: var(--ion-color-medium);
  margin-bottom: 16px;
}

.user-name {
  font-weight: 600;
  font-size: 1.1em;
}

.user-date {
  font-size: 0.8em;
  color: var(--ion-color-medium);
  margin-top: 4px;
}

.realtime-badge {
  display: flex;
  justify-content: center;
  padding: 16px 0;
}
</style>

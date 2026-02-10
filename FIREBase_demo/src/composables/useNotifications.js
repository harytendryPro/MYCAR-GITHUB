import { ref, watch } from 'vue';
import { 
  collection, query, where, orderBy, onSnapshot, updateDoc, doc, Timestamp, addDoc, getDocs
} from 'firebase/firestore';
import { db } from '../firebase';
import { Capacitor } from '@capacitor/core';
import { LocalNotifications } from '@capacitor/local-notifications';

// ─── État global (partagé entre composants) ───
const notifications = ref([]);
const unreadCount = ref(0);
const lastNotification = ref(null);
const notificationTrigger = ref(0);
// Action demandée par notification (pour navigation)
const pendingNavigationAction = ref(null);

let unsubscribe = null;
let initialLoadDone = false;
let notifIdCounter = 1;
let routerInstance = null; // Stockage du router pour navigation

// ─── Définir le router (appelé depuis App.vue) ───
export const setRouter = (router) => {
  routerInstance = router;
};

// ─── Initialiser les permissions de notifications locales ───
const initLocalNotifications = async () => {
  if (!Capacitor.isNativePlatform()) {
    console.log('[Notif] Plateforme web, notifications locales désactivées');
    return;
  }
  try {
    // Vérifier les permissions
    let perm = await LocalNotifications.checkPermissions();
    console.log('[Notif] Permissions actuelles:', perm.display);
    
    if (perm.display === 'prompt' || perm.display === 'prompt-with-rationale') {
      // Demander la permission (obligatoire sur Android 13+)
      perm = await LocalNotifications.requestPermissions();
      console.log('[Notif] Permission après demande:', perm.display);
    }
    
    if (perm.display !== 'granted') {
      console.warn('[Notif] Permission refusée ! Les notifications ne fonctionneront pas.');
      return;
    }

    console.log('[Notif] Permissions OK, notifications locales prêtes');

    // ─── Enregistrer les types d'actions (boutons) ───
    await LocalNotifications.registerActionTypes({
      types: [
        {
          id: 'REPAIR_ACTIONS',
          actions: [
            {
              id: 'later',
              title: 'Plus tard',
              destructive: false,
              foreground: false
            },
            {
              id: 'pay',
              title: 'Payer',
              destructive: false,
              foreground: true
            }
          ]
        },
        {
          id: 'SUMMARY_ACTIONS',
          actions: [
            {
              id: 'view_all',
              title: 'Voir mes voitures',
              destructive: false,
              foreground: true
            }
          ]
        }
      ]
    });
    console.log('[Notif] Action types enregistrés');

    // Écouter le clic sur une notification ou un bouton d'action
    await LocalNotifications.addListener('localNotificationActionPerformed', async (event) => {
      console.log('[Notif] Action effectuée:', event.actionId, event.notification);
      
      const extra = event.notification?.extra || {};
      const actionId = event.actionId;

      // Action "Plus tard" → Marquer comme lu
      if (actionId === 'later') {
        if (extra.notification_id) {
          console.log('[Notif] Marquage comme lu:', extra.notification_id);
          await markAsReadInternal(extra.notification_id);
        }
        return;
      }

      // Action "Payer" → Naviguer vers la page paiement
      if (actionId === 'pay') {
        if (routerInstance && extra.id_panne) {
          console.log('[Notif] Navigation vers paiement:', extra.id_panne);
          routerInstance.push({ path: '/paiement', query: { id_panne: extra.id_panne } });
        }
        return;
      }

      // Action "Voir mes voitures" (notification résumée)
      if (actionId === 'view_all') {
        if (routerInstance) {
          console.log('[Notif] Navigation vers voitures');
          routerInstance.push('/voitures');
        }
        return;
      }

      // Clic simple sur la notification (sans bouton spécifique)
      // → Par défaut, aller vers paiement si c'est une notif individuelle
      if (actionId === 'tap' || !actionId) {
        if (extra.id_panne && routerInstance) {
          routerInstance.push({ path: '/paiement', query: { id_panne: extra.id_panne } });
        } else if (extra.is_summary && routerInstance) {
          // Notification résumée → aller vers liste voitures
          routerInstance.push('/voitures');
        }
      }
    });

    // Écouter quand une notification est reçue (app au premier plan)
    await LocalNotifications.addListener('localNotificationReceived', (notification) => {
      console.log('[Notif] Notification reçue:', notification);
    });

  } catch (e) {
    console.error('[Notif] Erreur init notifications locales:', e);
  }
};

// ─── Fonction interne pour marquer comme lu (évite import circulaire) ───
const markAsReadInternal = async (eventId) => {
  try {
    await updateDoc(doc(db, 'reparations_events', eventId), { lu: true });
    return true;
  } catch (e) {
    console.error('Erreur markAsReadInternal:', e);
    return false;
  }
};

// ─── Envoyer une notification locale dans la barre Android ───
const sendLocalNotification = async (data) => {
  if (!Capacitor.isNativePlatform()) {
    console.log('[Web] Notification simulée:', data.marque, data.modele);
    return;
  }
  try {
    const id = notifIdCounter++;
    console.log('[Notif] Envoi notification locale id=' + id, data.marque, data.modele);
    await LocalNotifications.schedule({
      notifications: [{
        title: 'Voiture réparée !',
        body: `${data.marque} ${data.modele} (${data.immatriculation}) est prête. Passez au paiement !`,
        id: id,
        sound: 'default',
        actionTypeId: 'REPAIR_ACTIONS', // ← Boutons "Plus tard" et "Payer"
        extra: {
          notification_id: data.id || '',  // ID Firestore pour marquer lu
          id_panne: data.id_panne || '',
          id_voiture: data.id_voiture || ''
        }
      }]
    });
    console.log('[Notif] Notification locale envoyée avec succès');
  } catch (e) {
    console.error('Erreur envoi notification locale:', e);
  }
};

// ─── Envoyer une notification résumée (plusieurs en attente) ───
const sendSummaryNotification = async (count) => {
  if (!Capacitor.isNativePlatform()) return;
  try {
    const id = notifIdCounter++;
    console.log('[Notif] Notification résumée:', count, 'en attente');
    await LocalNotifications.schedule({
      notifications: [{
        title: `${count} notification${count > 1 ? 's' : ''} en attente`,
        body: `Vous avez ${count} voiture${count > 1 ? 's' : ''} réparée${count > 1 ? 's' : ''} à récupérer !`,
        id: id,
        sound: 'default',
        actionTypeId: 'SUMMARY_ACTIONS', // ← Bouton "Voir mes voitures"
        extra: {
          is_summary: true
        }
      }]
    });
  } catch (e) {
    console.error('Erreur envoi notification résumée:', e);
  }
};

// ─── Créer un événement de réparation (simulation Godot) ───
export const createReparationEvent = async (data) => {
  try {
    await addDoc(collection(db, 'reparations_events'), {
      id_user: data.id_user,
      id_voiture: data.id_voiture,
      id_panne: data.id_panne,
      marque: data.marque || '',
      modele: data.modele || '',
      immatriculation: data.immatriculation || '',
      status: 'Réparé',
      source: data.source || 'web',
      slot: data.slot || 'sortie',
      lu: false,
      created_at: Timestamp.now()
    });
    return true;
  } catch (e) {
    console.error('Erreur createReparationEvent:', e);
    return false;
  }
};

// ─── Marquer une notification comme lue ───
export const markAsRead = async (eventId) => {
  try {
    await updateDoc(doc(db, 'reparations_events', eventId), { lu: true });
    return true;
  } catch (e) {
    console.error('Erreur markAsRead:', e);
    return false;
  }
};

// ─── Marquer TOUTES les notifications comme lues ───
export const markAllAsRead = async (userId) => {
  try {
    const q = query(
      collection(db, 'reparations_events'),
      where('id_user', '==', userId),
      where('lu', '==', false)
    );
    const snapshot = await getDocs(q);
    const promises = snapshot.docs.map(docSnap => 
      updateDoc(doc(db, 'reparations_events', docSnap.id), { lu: true })
    );
    await Promise.all(promises);
    return true;
  } catch (e) {
    console.error('Erreur markAllAsRead:', e);
    return false;
  }
};

// ─── Composable principal ───
export function useNotifications() {

  /**
   * Démarrer l'écoute temps réel des reparations_events pour un utilisateur
   * 
   * Flux :
   * Godot ── POST reparations_events ──► Firestore ── onSnapshot() ──► App mobile
   *                                                        │
   *                                            ┌───────────┴───────────┐
   *                                            │ Détecte nouveau doc   │
   *                                            │ → Notification locale │
   *                                            │   (barre Android)     │
   *                                            │ → Badge non-lu        │
   *                                            └───────────────────────┘
   */
  const startListening = async (userId) => {
    // Arrêter l'écoute précédente si elle existe
    stopListening();
    initialLoadDone = false;

    // Initialiser les permissions notifications locales
    await initLocalNotifications();

    const q = query(
      collection(db, 'reparations_events'),
      where('id_user', '==', userId),
      where('lu', '==', false)
    );

    unsubscribe = onSnapshot(q, (snapshot) => {
      // Mettre à jour la liste complète des notifications non lues
      notifications.value = snapshot.docs.map(d => ({
        id: d.id,
        ...d.data()
      }));

      // Trier par date (plus récent en premier)
      notifications.value.sort((a, b) => {
        const dateA = (a.created_at || a.createdAt)?.toDate?.() || new Date(0);
        const dateB = (b.created_at || b.createdAt)?.toDate?.() || new Date(0);
        return dateB - dateA;
      });

      // Mettre à jour le compteur
      unreadCount.value = notifications.value.length;

      // Détecter les NOUVELLES notifications
      snapshot.docChanges().forEach((change) => {
        if (change.type === 'added') {
          const data = { id: change.doc.id, ...change.doc.data() };

          // Toujours mettre à jour la dernière notification
          lastNotification.value = data;
          notificationTrigger.value++;

          // Après le chargement initial, envoyer une notification locale
          // (sinon on spamme au login avec toutes les notifs non lues)
          if (initialLoadDone) {
            sendLocalNotification(data);
          }
        }
      });

      // Au premier chargement : s'il y a des notifs non lues, 
      // envoyer UNE seule notification résumée
      if (!initialLoadDone && notifications.value.length > 0) {
        const count = notifications.value.length;
        sendSummaryNotification(count);
      }

      initialLoadDone = true;

    }, (error) => {
      console.error('Erreur écoute notifications:', error);
    });
  };

  /**
   * Arrêter l'écoute (au logout)
   */
  const stopListening = () => {
    if (unsubscribe) {
      unsubscribe();
      unsubscribe = null;
    }
    notifications.value = [];
    lastNotification.value = null;
    unreadCount.value = 0;
    initialLoadDone = false;
  };

  return {
    notifications,
    lastNotification,
    notificationTrigger,
    unreadCount,
    startListening,
    stopListening,
    markAsRead,
    markAllAsRead,
    createReparationEvent
  };
}

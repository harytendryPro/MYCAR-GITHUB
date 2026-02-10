import { createRouter, createWebHistory } from '@ionic/vue-router';
import { useAuth } from '../composables/useAuth';
import LoginPage from '../views/LoginPage.vue';
import SignupPage from '../views/SignupPage.vue';
import VoituresPage from '../views/VoituresPage.vue';
import VoitureDetailPage from '../views/VoitureDetailPage.vue';
import TypesPannePage from '../views/TypesPannePage.vue';
import StatusPannePage from '../views/StatusPannePage.vue';
import ReparerPage from '../views/ReparerPage.vue';
import PaiementPage from '../views/PaiementPage.vue';
import UsersPage from '../views/UsersPage.vue';
import NotificationsPage from '../views/NotificationsPage.vue';

const routes = [
  {
    path: '/',
    redirect: '/voitures'
  },
  {
    path: '/login',
    name: 'Login',
    component: LoginPage,
    meta: { requiresGuest: true }
  },
  {
    path: '/signup',
    name: 'Signup',
    component: SignupPage,
    meta: { requiresGuest: true }
  },
  {
    path: '/home',
    redirect: '/voitures'
  },
  {
    path: '/voitures',
    name: 'Voitures',
    component: VoituresPage,
    meta: { requiresAuth: true }
  },
  {
    path: '/voiture/:id',
    name: 'VoitureDetail',
    component: VoitureDetailPage,
    meta: { requiresAuth: true }
  },
  {
    path: '/reparer/:id',
    name: 'Reparer',
    component: ReparerPage,
    meta: { requiresAuth: true }
  },
  {
    path: '/types-panne',
    name: 'TypesPanne',
    component: TypesPannePage,
    meta: { requiresAuth: true }
  },
  {
    path: '/status-panne',
    name: 'StatusPanne',
    component: StatusPannePage,
    meta: { requiresAuth: true }
  },
  {
    path: '/paiement',
    name: 'Paiement',
    component: PaiementPage,
    meta: { requiresAuth: true }
  },
  {
    path: '/users',
    name: 'Users',
    component: UsersPage,
    meta: { requiresAuth: true }
  },
  {
    path: '/notifications',
    name: 'Notifications',
    component: NotificationsPage,
    meta: { requiresAuth: true }
  }
];

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes
});

// Navigation guard pour protéger les routes
router.beforeEach(async (to, from, next) => {
  const { isAuthenticated, authReady } = useAuth();

  // Attendre que Firebase Auth ait restauré la session
  if (!authReady.value) {
    await new Promise((resolve) => {
      const interval = setInterval(() => {
        if (authReady.value) {
          clearInterval(interval);
          resolve();
        }
      }, 50);
    });
  }

  // Si la route nécessite une authentification
  if (to.meta.requiresAuth && !isAuthenticated.value) {
    next('/login');
  }
  // Si la route est pour les invités seulement (login/signup)
  else if (to.meta.requiresGuest && isAuthenticated.value) {
    next('/voitures');
  }
  // Sinon, continuer
  else {
    next();
  }
});

export default router;

import { createRouter, createWebHistory } from '@ionic/vue-router';
import { useAuth } from '../composables/useAuth';
import LoginPage from '../views/LoginPage.vue';
import SignupPage from '../views/SignupPage.vue';
import HomePage from '../views/HomePage.vue';
import VoituresPage from '../views/VoituresPage.vue';
import TypesPannePage from '../views/TypesPannePage.vue';
import StatusPannePage from '../views/StatusPannePage.vue';

const routes = [
  {
    path: '/',
    redirect: '/login'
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
    name: 'Home',
    component: HomePage,
    meta: { requiresAuth: true }
  },
  {
    path: '/voitures',
    name: 'Voitures',
    component: VoituresPage,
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
  }
];

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes
});

// Navigation guard pour protéger les routes
router.beforeEach((to, from, next) => {
  const { isAuthenticated } = useAuth();

  // Si la route nécessite une authentification
  if (to.meta.requiresAuth && !isAuthenticated.value) {
    next('/login');
  }
  // Si la route est pour les invités seulement (login/signup)
  else if (to.meta.requiresGuest && isAuthenticated.value) {
    next('/home');
  }
  // Sinon, continuer
  else {
    next();
  }
});

export default router;

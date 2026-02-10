# --- Étape 1 : Build de l'application ---
FROM node:20-alpine AS builder

WORKDIR /app

# Optimisation du cache pour les dépendances
COPY package*.json ./
RUN npm ci

# Copie du code source et build
COPY . .
RUN npm run build

# --- Étape 2 : Serveur de production ---
FROM node:20-alpine

WORKDIR /app

# Installation globale de http-server (léger)
RUN npm install -g http-server

# COPIE CRITIQUE : On copie les fichiers compilés à la RACINE de /app
# Vérifiez bien que le chemin dist/frontend_garage/browser correspond à votre projet
COPY --from=builder /app/dist/frontend_garage/browser /app

EXPOSE 4200

# Commande de lancement optimisée :
# "."      : sert le dossier courant (/app) où se trouve l'index.html
# "-p"     : définit le port 4200
# "-a"     : écoute sur 0.0.0.0 pour être accessible depuis Windows
# "-c-1"   : désactive le cache pour éviter les vieux bugs d'affichage
CMD ["http-server", ".", "-p", "4200", "-a", "0.0.0.0", "-c-1"]

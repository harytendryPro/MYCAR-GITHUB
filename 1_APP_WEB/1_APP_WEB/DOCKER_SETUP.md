# 🐳 Guide Docker - Projet Garage

Ce guide explique comment lancer le projet complet (Laravel, Angular, MySQL, Firebase) avec Docker.

## 📋 Prérequis

- **Docker** : [Installer Docker Desktop](https://www.docker.com/products/docker-desktop)
- **Docker Compose** : Généralement inclus avec Docker Desktop
- Vérifier l'installation :
  ```bash
  docker --version
  docker-compose --version
  ```

## 🚀 Démarrage Rapide

### Méthode 1 : Script d'initialisation (Windows PowerShell)

```powershell
# Depuis la racine du projet (1_APP_WEB)
docker-compose build
docker-compose up -d
docker-compose exec laravel php artisan migrate --force
docker-compose exec laravel php artisan db:seed
docker-compose exec laravel chown -R www-data:www-data /app/storage
```

### Méthode 2 : Manuellement

```bash
# 1. Construire les images
docker-compose build

# 2. Démarrer les conteneurs
docker-compose up -d

# 3. Exécuter les migrations
docker-compose exec laravel php artisan migrate --force

# 4. Seed la base de données (optionnel)
docker-compose exec laravel php artisan db:seed

# 5. Configurer les permissions
docker-compose exec laravel chown -R www-data:www-data /app/storage
```

## 📍 Accès aux Services

Une fois lancé, voici comment accéder aux différents services :

| Service | URL | Description |
|---------|-----|-------------|
| **Frontend Angular** | http://localhost:4200 | Application web |
| **API Laravel** | http://localhost:8000 | Backend API |
| **PhpMyAdmin** | http://localhost:8001 | Gestion MySQL |
| **Mailpit** | http://localhost:8025 | Interface mail |
| **MySQL** | localhost:3306 | Base de données |

**Identifiants MySQL :**
- User: `garage_user`
- Password: `garage_password`
- Database: `garage`

## 🔧 Configuration Firebase

Firebase est configuré via variables d'environnement. Vous devez modifier le fichier `.env.docker` :

```env
FIREBASE_PROJECT_ID=votre_project_id
FIREBASE_PRIVATE_KEY_ID=votre_private_key_id
FIREBASE_PRIVATE_KEY=votre_private_key
FIREBASE_CLIENT_EMAIL=votre_client_email
FIREBASE_CLIENT_ID=votre_client_id
```

**Pour obtenir ces valeurs :**
1. Aller dans le [Console Firebase](https://console.firebase.google.com)
2. Projet → Paramètres → Compte de service
3. Générer une nouvelle clé privée JSON
4. Copier les valeurs dans le `.env.docker`

**Puis redémarrer les conteneurs :**
```bash
docker-compose restart laravel
```

## 🗂️ Structure Docker

```
Garage/
├── docker-compose.yml          # Orchestration des services
├── nginx.conf                  # Configuration Nginx
├── DOCKER_SETUP.md            # Ce fichier
│
├── 1_GARAGE/                   # Backend Laravel
│   ├── Dockerfile             # Image du conteneur
│   ├── .env.docker            # Variables d'environnement
│   ├── .dockerignore          # Fichiers à ignorer
│   └── ... (code Laravel)
│
└── frontend_garage/            # Frontend Angular
    ├── Dockerfile             # Image du conteneur
    ├── .dockerignore          # Fichiers à ignorer
    └── ... (code Angular)
```

## 📊 Services Inclus

### 1. **MySQL 8.0**
- Base de données relationnelle
- Volume persiste : `mysql_data`
- Port: 3306

### 2. **Redis 7**
- Cache et session
- Volume persiste : `redis_data`
- Port: 6379

### 3. **Memcached**
- Cache distribué
- Port: 11211

### 4. **Mailpit**
- Serveur SMTP pour développement
- Interface web: http://localhost:8025
- Port SMTP: 1025

### 5. **Laravel (PHP 8.2-FPM)**
- Application backend
- Port: 9000 (interne)
- Dépend de MySQL, Redis, Memcached

### 6. **Nginx**
- Serveur web
- Port: 8000 (externe)
- Proxy vers Laravel

### 7. **Angular (Node 20)**
- Application frontend
- Port: 4200
- Build optimisé en multi-stage

## 🛠️ Commandes Utiles

### Afficher les logs

```bash
# Tous les conteneurs
docker-compose logs -f

# Conteneur spécifique
docker-compose logs -f laravel
docker-compose logs -f angular
docker-compose logs -f nginx
```

### Arrêter les services

```bash
# Arrêter sans supprimer
docker-compose stop

# Arrêter et supprimer (les volumes persistent)
docker-compose down

# Supprimer tout (attention: perd les données!)
docker-compose down -v
```

### Redémarrer

```bash
# Redémarrer tous les services
docker-compose restart

# Redémarrer un service spécifique
docker-compose restart laravel
```

### Accéder au shell

```bash
# Laravel/PHP
docker-compose exec laravel bash

# Angular/Node
docker-compose exec angular sh

# MySQL
docker-compose exec mysql mysql -u garage_user -p garage

# Redis
docker-compose exec redis redis-cli
```

### Exécuter des commandes Artisan

```bash
# Migrations
docker-compose exec laravel php artisan migrate

# Cache clear
docker-compose exec laravel php artisan cache:clear

# Route list
docker-compose exec laravel php artisan route:list

# Tinker (REPL)
docker-compose exec laravel php artisan tinker
```

## 🐛 Dépannage

### Erreur : "Port 8000 already in use"

```bash
# Trouver le service utilisant le port
lsof -i :8000

# Le tuer (Windows PowerShell)
Get-Process -Id (Get-NetTCPConnection -LocalPort 8000).OwningProcess | Stop-Process -Force
```

### MySQL ne démarre pas

```bash
# Vérifier les logs
docker-compose logs mysql

# Supprimer le volume et recommencer
docker-compose down -v
docker-compose up -d
```

### Laravel throws "No application encryption key has been generated"

```bash
docker-compose exec laravel php artisan key:generate
```

### Angular build fails

```bash
# Nettoyer et rebuilder
docker-compose exec angular npm ci
docker-compose build --no-cache angular
docker-compose restart angular
```

### Permissions MySQL refusées

```bash
# Réinitialiser les permissions
docker-compose exec laravel chown -R www-data:www-data /app/storage
docker-compose restart laravel
```

## 📈 Amélioration des Performances

### Pour le développement local

Modifier `docker-compose.yml` pour activer les hot-reloads :

```yaml
# Dans le service 'laravel'
volumes:
  - ./1_GARAGE:/app
  # Hot-reload PHP
  
# Dans le service 'angular'  
command: ng serve --poll=2000
```

### Pour la production

Utiliser des images séparées optimisées et secrets Docker :

```bash
docker build -f 1_GARAGE/Dockerfile.prod -t garage-api:prod 1_GARAGE
docker build -f frontend_garage/Dockerfile.prod -t garage-web:prod frontend_garage
```

## 🔐 Sécurité

**En production, TOUJOURS :**
- Changer les mots de passe par défaut
- Utiliser des secrets Docker ou des gestionnaires de secrets
- Activer HTTPS
- Configurer les CORS correctement
- Utiliser de vraies clés Firebase (jamais en dur)
- Activer le firewall

## 📚 Ressources

- [Documentation Docker](https://docs.docker.com/)
- [Docker Compose](https://docs.docker.com/compose/)
- [Laravel Deployment](https://laravel.com/docs/deployment)
- [Angular Docker](https://angular.io/guide/deployment)
- [Firebase Admin SDK](https://firebase.google.com/docs/admin/setup)

## ❓ Support

En cas de problème :
1. Vérifier les logs : `docker-compose logs`
2. Vérifier les ports : `netstat -an | grep LISTEN`
3. Rebuilder les images : `docker-compose build --no-cache`
4. Réinitialiser les volumes : `docker-compose down -v`

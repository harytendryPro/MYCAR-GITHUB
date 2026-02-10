#!/bin/bash

# Couleurs pour l'output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${BLUE}=== Initialisation du projet Garage avec Docker ===${NC}\n"

# 1. Créer les fichiers .env s'ils n'existent pas
echo -e "${YELLOW}1. Configuration des fichiers .env...${NC}"
if [ ! -f "1_GARAGE/.env" ]; then
    cp 1_GARAGE/.env.docker 1_GARAGE/.env
    echo -e "${GREEN}   ✓ Fichier .env créé${NC}"
else
    echo -e "${YELLOW}   ℹ Fichier .env existe déjà${NC}"
fi

# 2. Construire les images Docker
echo -e "\n${YELLOW}2. Construction des images Docker...${NC}"
docker-compose build
if [ $? -eq 0 ]; then
    echo -e "${GREEN}   ✓ Images construites avec succès${NC}"
else
    echo -e "${RED}   ✗ Erreur lors de la construction${NC}"
    exit 1
fi

# 3. Démarrer les conteneurs
echo -e "\n${YELLOW}3. Démarrage des conteneurs...${NC}"
docker-compose up -d
if [ $? -eq 0 ]; then
    echo -e "${GREEN}   ✓ Conteneurs démarrés${NC}"
else
    echo -e "${RED}   ✗ Erreur lors du démarrage${NC}"
    exit 1
fi

# 4. Attendre que MySQL soit prêt
echo -e "\n${YELLOW}4. Attente du démarrage de MySQL...${NC}"
sleep 10

# 5. Migrations
echo -e "\n${YELLOW}5. Exécution des migrations...${NC}"
docker-compose exec -T laravel php artisan migrate --force
if [ $? -eq 0 ]; then
    echo -e "${GREEN}   ✓ Migrations exécutées${NC}"
else
    echo -e "${YELLOW}   ⚠ Les migrations peuvent avoir échoué${NC}"
fi

# 6. Seeders (optionnel)
echo -e "\n${YELLOW}6. Exécution des seeders...${NC}"
docker-compose exec -T laravel php artisan db:seed
if [ $? -eq 0 ]; then
    echo -e "${GREEN}   ✓ Seeders exécutés${NC}"
else
    echo -e "${YELLOW}   ⚠ Les seeders peuvent avoir échoué${NC}"
fi

# 7. Définir les permissions
echo -e "\n${YELLOW}7. Configuration des permissions...${NC}"
docker-compose exec -T laravel chown -R www-data:www-data /app/storage
docker-compose exec -T laravel chmod -R 775 /app/storage
echo -e "${GREEN}   ✓ Permissions configurées${NC}"

echo -e "\n${GREEN}=== Initialisation terminée! ===${NC}"
echo -e "\n${BLUE}Accès aux services:${NC}"
echo -e "  • API Laravel    : ${GREEN}http://localhost:8000${NC}"
echo -e "  • Frontend       : ${GREEN}http://localhost:4200${NC}"
echo -e "  • MySQL          : ${GREEN}localhost:3306${NC}"
echo -e "  • Mailpit        : ${GREEN}http://localhost:8025${NC}"
echo -e "\n${YELLOW}Commandes utiles:${NC}"
echo -e "  • Voir les logs       : docker-compose logs -f"
echo -e "  • Arrêter les services: docker-compose down"
echo -e "  • Redémarrer          : docker-compose restart"
echo -e "  • Accéder au shell PHP: docker-compose exec laravel bash"

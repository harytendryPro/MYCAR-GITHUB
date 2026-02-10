@echo off
REM Script d'initialisation Docker pour Windows

setlocal enabledelayedexpansion

echo.
echo ========================================
echo Docker Setup - Projet Garage
echo ========================================
echo.

REM Vérifier si Docker est installé
docker --version >nul 2>&1
if errorlevel 1 (
    echo [ERREUR] Docker n'est pas installe ou non accessible
    echo Veuillez installer Docker Desktop depuis https://www.docker.com/products/docker-desktop
    pause
    exit /b 1
)

REM Vérifier si Docker Compose est installé
docker-compose --version >nul 2>&1
if errorlevel 1 (
    echo [ERREUR] Docker Compose n'est pas trouve
    echo Veuillez verifier votre installation Docker
    pause
    exit /b 1
)

echo [OK] Docker et Docker Compose sont installes
echo.

REM Vérifier si Docker est en cours d'exécution
docker ps >nul 2>&1
if errorlevel 1 (
    echo [ERREUR] Docker Desktop n'est pas en cours d'execution
    echo Veuillez demarrer Docker Desktop et reessayer
    pause
    exit /b 1
)

echo [OK] Docker est en cours d'execution
echo.

REM Arrêter et nettoyer les anciens conteneurs si existants
echo [0] Nettoyage des anciens conteneurs...
docker-compose down -v 2>nul
echo     OK - Nettoyage effectue
echo.

REM Étape 1: Vérifier et copier .env
echo [1] Configuration des fichiers .env...
if not exist "1_GARAGE\.env.docker" (
    echo [ERREUR] Le fichier .env.docker n'existe pas
    pause
    exit /b 1
)

if not exist "1_GARAGE\.env" (
    copy "1_GARAGE\.env.docker" "1_GARAGE\.env" >nul
    if errorlevel 1 (
        echo [ERREUR] Impossible de copier .env.docker vers .env
        pause
        exit /b 1
    )
    echo     OK - Fichier .env cree
) else (
    echo     INFO - Fichier .env existe deja
    choice /C YN /M "Voulez-vous le remplacer"
    if errorlevel 2 (
        echo     INFO - Conservation du fichier existant
    ) else (
        copy /Y "1_GARAGE\.env.docker" "1_GARAGE\.env" >nul
        echo     OK - Fichier .env remplace
    )
)
echo.

REM Étape 2: Build des images
echo [2] Construction des images Docker (cela peut prendre 5-10 minutes)...
echo     Patientez, cette etape est longue...
docker-compose build
if errorlevel 1 (
    echo.
    echo [ERREUR] Erreur lors de la construction des images
    echo Consultez les logs ci-dessus pour plus de details
    pause
    exit /b 1
)
echo     OK - Images construites avec succes
echo.

REM Étape 3: Démarrage des conteneurs
echo [3] Demarrage des conteneurs...
docker-compose up -d
if errorlevel 1 (
    echo.
    echo [ERREUR] Erreur lors du demarrage des conteneurs
    echo.
    echo Logs des conteneurs:
    docker-compose logs --tail=50
    pause
    exit /b 1
)
echo     OK - Conteneurs demarres
echo.

REM Vérifier que les conteneurs sont bien démarrés
echo [3.1] Verification de l'etat des conteneurs...
timeout /t 5 /nobreak >nul
docker-compose ps
echo.

REM Étape 4: Attendre MySQL
echo [4] Attente du demarrage complet de MySQL...
echo     Verification de la connexion...
set MAX_TRIES=30
set TRIES=0

:wait_mysql
set /a TRIES+=1
docker-compose exec -T mysql mysql -u garage_user -pgarage_password -e "SELECT 1" >nul 2>&1
if errorlevel 1 (
    if %TRIES% GEQ %MAX_TRIES% (
        echo [ERREUR] MySQL n'a pas demarre dans le temps imparti
        echo Logs MySQL:
        docker-compose logs mysql
        pause
        exit /b 1
    )
    echo     Tentative %TRIES%/%MAX_TRIES% - Attente...
    timeout /t 2 /nobreak >nul
    goto wait_mysql
)
echo     OK - MySQL est pret (tentative %TRIES%)
echo.

REM Étape 5: Vérifier Laravel
echo [5] Verification de Laravel...
docker-compose exec -T laravel php --version
if errorlevel 1 (
    echo [ERREUR] Le conteneur Laravel ne repond pas
    docker-compose logs laravel
    pause
    exit /b 1
)
echo     OK - Laravel est operationnel
echo.

REM Étape 6: Migrations
echo [6] Execution des migrations...
docker-compose exec -T laravel php artisan migrate --force
if errorlevel 1 (
    echo [ERREUR] Erreur lors des migrations
    echo Verifiez la connexion a la base de donnees
    docker-compose logs laravel
    pause
    exit /b 1
)
echo     OK - Migrations executees
echo.

REM Étape 7: Seeders
echo [7] Execution des seeders...
docker-compose exec -T laravel php artisan db:seed --force
if errorlevel 1 (
    echo [AVERTISSEMENT] Erreur lors des seeders
    echo Cela peut etre normal si les seeders ont deja ete executes
    echo Voulez-vous continuer ?
    pause
)
echo     OK - Seeders executes
echo.

REM Étape 8: Cache et optimisations
echo [8] Optimisation de Laravel...
docker-compose exec -T laravel php artisan config:cache
docker-compose exec -T laravel php artisan route:cache
docker-compose exec -T laravel php artisan view:cache
echo     OK - Cache genere
echo.

REM Étape 9: Permissions
echo [9] Configuration des permissions...
docker-compose exec -T laravel chown -R www-data:www-data /app/storage /app/bootstrap/cache
docker-compose exec -T laravel chmod -R 775 /app/storage /app/bootstrap/cache
echo     OK - Permissions configurees
echo.

REM Étape 10: Test final
echo [10] Test de l'API...
timeout /t 3 /nobreak >nul
curl -s http://localhost:8000/api/health >nul 2>&1
if errorlevel 1 (
    echo [AVERTISSEMENT] L'API ne repond pas encore
    echo Attendez quelques secondes et verifiez http://localhost:8001
) else (
    echo     OK - API accessible
)
echo.

echo.
echo ========================================
echo SUCCESS - Initialisation terminee!
echo ========================================
echo.
echo URLs d'acces:
echo   * Frontend       : http://localhost:4200
echo   * API Laravel    : http://localhost:8001
echo   * API Docs       : http://localhost:8001/api/documentation
echo   * Mailpit (mails): http://localhost:8025
echo.
echo Bases de donnees MySQL:
echo   * Host    : localhost:3306
echo   * User    : garage_user
echo   * Password: garage_password
echo   * Database: garage
echo.
echo Commandes utiles:
echo   docker-compose logs -f           [voir les logs en direct]
echo   docker-compose logs -f laravel   [logs Laravel uniquement]
echo   docker-compose down              [arreter les services]
echo   docker-compose down -v           [arreter et supprimer volumes]
echo   docker-compose restart           [redemarrer les services]
echo   docker-compose exec laravel bash [acceder au shell PHP]
echo   docker-compose exec mysql bash   [acceder au shell MySQL]
echo.
echo Statut actuel des conteneurs:
docker-compose ps
echo.
pause
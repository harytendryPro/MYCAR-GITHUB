@echo off
REM Script de démarrage quotidien

echo.
echo ========================================
echo DEMARRAGE - Projet Garage
echo ========================================
echo.

REM Vérifier Docker
docker ps >nul 2>&1
if errorlevel 1 (
    echo [ERREUR] Docker Desktop n'est pas demarre
    echo Lancez Docker Desktop et reessayez
    pause
    exit /b 1
)

REM Démarrer les conteneurs
echo Demarrage des conteneurs...
docker-compose up -d

if errorlevel 1 (
    echo [ERREUR] Echec du demarrage
    docker-compose logs --tail=50
    pause
    exit /b 1
)

echo.
echo Attente du demarrage complet...
timeout /t 5 /nobreak >nul

REM Vérifier que tout fonctionne
echo.
echo Statut des conteneurs:
docker-compose ps
echo.

echo ========================================
echo PROJET DEMARRE !
echo ========================================
echo.
echo URLs:
echo   Frontend : http://localhost:4200
echo   API      : http://localhost:8000
echo   Mailpit  : http://localhost:8025
echo.
echo Commandes utiles:
echo   stop.bat                    - Arreter le projet
echo   docker-compose logs -f      - Voir les logs
echo   docker-compose restart      - Redemarrer
echo.
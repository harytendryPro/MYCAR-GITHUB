@echo off
REM Script d'arrêt

echo.
echo ========================================
echo ARRET - Projet Garage
echo ========================================
echo.

echo Arret des conteneurs...
docker-compose down

if errorlevel 1 (
    echo [ERREUR] Probleme lors de l'arret
    pause
    exit /b 1
)

echo.
echo ========================================
echo PROJET ARRETE
echo ========================================
echo.
echo Pour redemarrer: start.bat
echo.
pause
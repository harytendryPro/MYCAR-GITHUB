-- Création de la table users (si elle n'existe pas déjà via Laravel)
-- CREATE TABLE IF NOT EXISTS users (
--     id INT AUTO_INCREMENT PRIMARY KEY,
--     name VARCHAR(255) NOT NULL,
--     email VARCHAR(255) NOT NULL UNIQUE,
--     password VARCHAR(255) NOT NULL,
--     created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
-- );

-- Création de la table interventions (celle qui bloquait avec l'erreur 1064)
CREATE TABLE IF NOT EXISTS intervention(
    id INT AUTO_INCREMENT PRIMARY KEY,
    description TEXT NOT NULL,    -- La virgule ici est cruciale
    duree INT NOT NULL,          -- Ici aussi
    prix DECIMAL(10, 2) NOT NULL  -- Pas de virgule ici
);

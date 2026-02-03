-- Table : users
CREATE TABLE users (
    uid ,
    contact VARCHAR(20),
    createdAt TIMESTAMP,
    email VARCHAR(100),
    username STRING
);

-- Table : voitures
CREATE TABLE voitures (
    id ,
    annee NUMBER,
    createdAt TIMESTAMP,
    marque STRING,
    modele STRING,
    updatedAt TIMESTAMP,
    userId STRING,
    FOREIGN KEY (userId) REFERENCES users(uid)
);

-- Table : types_panne
CREATE TABLE types_panne (
    id ,
    actif BOOLEAN,
    createdAt TIMESTAMP,
    description TEXT,
    dureeSeconde NUMBER,
    nom VARCHAR(100),
    prix NUMBER
);

-- Table : status_panne
CREATE TABLE status_panne (
    id ,
    actif BOOLEAN,
    code STRING,
    color VARCHAR(20),
    createdAt TIMESTAMP,
    nom STRING,
    ordre NUMBER
);

-- Table : pannes
CREATE TABLE pannes (
    id ,
    createdAt TIMESTAMP,
    dureeSeconde NUMBER,
    prix NUMBER,
    statusPanneId STRING,
    typePanneId STRING,
    typePanneNom VARCHAR(100),
    -- updatedAt TIMESTAMP,
    userId STRING,
    voitureId STRING,
    FOREIGN KEY (statusPanneId) REFERENCES status_panne(id),
    FOREIGN KEY (typePanneId) REFERENCES types_panne(id),
    FOREIGN KEY (userId) REFERENCES users(uid),
    FOREIGN KEY (voitureId) REFERENCES voitures(id)
);




 
Paiement




1 - Déclaré
2 - En file d’attente (ou En attente de traitement)
3 - En cours de traitement (ou En intervention en garage)
4 - Résolu / Réparé
-- 5 - Paiement validé (ou Paiement confirmé)
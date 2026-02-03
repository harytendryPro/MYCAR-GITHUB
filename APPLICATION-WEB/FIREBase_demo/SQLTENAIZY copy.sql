
CREATE TABLE users (
    uid ,
    contact VARCHAR(20),
    createdAt TIMESTAMP,
    email VARCHAR(100),
    username STRING
);


CREATE TABLE voitures (
    id STRING PRIMARY KEY, 
    marque VARCHAR(50) NOT NULL, 
    modele VARCHAR(50) NOT NULL, 
    immatriculation VARCHAR(15) NOT NULL UNIQUE, 
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL, 
    id_user INT NOT NULL, 
    FOREIGN KEY (id_user) REFERENCES users(uid)
);


CREATE TABLE types_panne (
    id STRING PRIMARY KEY, 
    nom VARCHAR(100) NOT NULL, 
    description TEXT, 
    dureeReparationParSeconde NUMBER, 
    prix_reparation DECIMAL(10, 2) NOT NULL, 
    complexite ENUM('faible', 'moyenne', 'élevée') DEFAULT 'moyenne' NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL
);



CREATE TABLE pannes (
    id STRING PRIMARY KEY,
    createdAt TIMESTAMP,
    id_user STRING,
    id_voiture STRING,
    actif BOOLEAN,
    FOREIGN KEY (id_user) REFERENCES users(uid),
    FOREIGN KEY (id_voiture) REFERENCES voitures(id)
);



CREATE TABLE pannes_detaille(
    id STRING PRIMARY KEY,
    id_pannes STRING,
    status ENUM('Déclaré', 'En file d’attente', 'En cours de traitement' , 'Réparé') DEFAULT 'Déclaré' NOT NULL,
    id_typePanne STRING,
    FOREIGN KEY (id_pannes) REFERENCES status_panne(id),
    FOREIGN KEY (id_typePanne) REFERENCES types_panne(id)
);


CREATE TABLE Historique_paiements (
    id ,
    createdAt TIMESTAMP,
    montant_total NUMBER,
    userId STRING,
    id_pannes STRING,
    FOREIGN KEY (userId) REFERENCES users(uid),
    FOREIGN KEY (panneId) REFERENCES pannes(id)
);









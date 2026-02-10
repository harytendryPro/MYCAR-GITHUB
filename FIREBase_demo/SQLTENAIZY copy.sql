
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
    en_reparation BOOLEAN DEFAULT FALSE NOT NULL,
    FOREIGN KEY (id_user) REFERENCES users(uid)
);

CREATE TABLE types_panne (
    id STRING PRIMARY KEY, 
    nom VARCHAR(100) NOT NULL, 
    description TEXT, 
    dureeReparationParSeconde NUMBER, 
    prix_reparation DECIMAL(10, 2) NOT NULL, 
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL
);

(nom type_panne : Frein , Vidange , Filtre , Batterie , Amortisseurs , Embrayage , Pneus , Système de refroidissement )


CREATE TABLE pannes (
    id STRING PRIMARY KEY,
    createdAt TIMESTAMP,
    id_user STRING,
    id_voiture STRING,
    status ENUM( 'En file d’attente', 'En cours de traitement' , 'Réparé' , 'payer' ) DEFAULT 'En file d’attente' NOT NULL,
    FOREIGN KEY (id_user) REFERENCES users(uid),
    FOREIGN KEY (id_voiture) REFERENCES voitures(id)
);

CREATE TABLE pannes_detaille(
    id STRING PRIMARY KEY,
    id_pannes STRING,
    status ENUM('en panne' , 'Réparé') DEFAULT 'en panne' NOT NULL,
    id_typePanne STRING,
    FOREIGN KEY (id_pannes) REFERENCES status_panne(id),
    FOREIGN KEY (id_typePanne) REFERENCES types_panne(id)
);


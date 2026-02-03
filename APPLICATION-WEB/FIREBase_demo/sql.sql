CREATE TABLE USER (
    id INT PRIMARY KEY,
    username VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
        mdp VARCHAR(255) NOT NULL,
        contact VARCHAR(15),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE VOITURE (
    id INT PRIMARY KEY,
    marque VARCHAR(50) NOT NULL,
    modele VARCHAR(50) NOT NULL,
    annee INT NOT NULL , 
    matricule VARCHAR NOT NULL 
);

CREATE TABLE VOITURE_USER (
    id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    voiture_id INT,
    PRIMARY KEY (user_id, voiture_id),
    FOREIGN KEY (user_id) REFERENCES USER(id),
    FOREIGN KEY (voiture_id) REFERENCES VOITURE(id)
);

CREATE TABLE type_panne (
    id INT PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    duree_seconde DECIMAL(1000.2) NOT NULL,
    prix DECIMAL(1000.2) NOT NULL,
    description VARCHAR(255) NOT NULL
);

(nom type_panne : Frein , Vidange , Filtre , Batterie , Amortisseurs , Embrayage , Pneus , Système de refroidissement )

create table  status_panne (
    id INT PRIMARY KEY,
    status_nom VARCHAR(100) NOT NULL 
);

( status_nom status_panne : declarer , en cours , resolu , payer ) 

CREATE TABLE panne_voiture_user (
    id INT PRIMARY KEY,
    voiture_id INT,
    type_panne_id INT,
    date_reported TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    status_panne INT NOT NULL, (DEFAULT "declarer") , 
    FOREIGN KEY (voiture_id) REFERENCES VOITURE(id),
    FOREIGN KEY (type_panne_id) REFERENCES type_panne(id)
);

┌─────────────────────────────────────────────────────────────────────────────────────┐
│                          SCHÉMA DE BASE DE DONNÉES                                  │
│                      (Gestion des Pannes Automobiles)                               │
└─────────────────────────────────────────────────────────────────────────────────────┘


                              ┌──────────────────┐
                              │      USER        │
                              ├──────────────────┤
                              │ PK: id (INT)     │
                              │    username (VC) │
                              │    email (VC)    │
                              │    created_at    │
                              └────────┬─────────┘
                                       │
                    ┌──────────────────┼──────────────────┐
                    │                  │                  │
                    │                  │                  │
        ┌───────────▼────────┐    ┌────▼──────────────────┐
        │   VOITURE_USER     │    │ panne_voiture_user    │
        │  (Junction Table)  │    ├───────────────────────┤
        ├────────────────────┤    │ PK: id (INT)          │
        │ PK: user_id (FK)   │    │ FK: voiture_id ──┐    │
        │ PK: voiture_id(FK) │    │ FK: type_panne_id─┼─┐ │
        │                    │    │ FK: user_id ──────┼─┼─┼─┐
        └────────┬───────────┘    │ FK: status_panne_id│ │ │
                 │                │ date_reported      │ │ │
                 │                │ (Many-to-Many)     │ │ │
                 │                └────────────────────┘ │ │
                 │                                       │ │
                 │               ┌───────────────────────┘ │
                 │               │                         │
        ┌────────▼────────────┐  │  ┌──────────────────────▼──┐
        │      VOITURE        │  │  │    type_panne          │
        ├─────────────────────┤  │  ├───────────────────────┤
        │ PK: id (INT)        │  │  │ PK: id (INT)          │
        │    marque (VC)      │  │  │    nom (VC)           │
        │    modele (VC)      │  │  │    duree_seconde (DEC)│
        │    annee (INT)      │  │  │    prix (DEC)         │
        └──────────────────────┘  │  │    description (VC)   │
                                   │  └──────────────────────┘
                                   │
                                   │
                    ┌──────────────▼──────────┐
                    │    status_panne        │
                    ├───────────────────────┤
                    │ PK: id (INT)          │
                    │    status_nom (VC)    │
                    │ (declarer,            │
                    │  en cours,            │
                    │  resolu)              │
                    └───────────────────────┘

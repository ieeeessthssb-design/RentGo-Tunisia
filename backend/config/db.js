// ============================================================
// config/db.js
// ------------------------------------------------------------
// Ce fichier a UN SEUL rôle : ouvrir une connexion vers votre
// base de données PostgreSQL, et la rendre disponible pour
// tout le reste du backend (routes, controllers...).
//
// On centralise ça ici pour ne pas avoir à réécrire le code de
// connexion dans chaque fichier — on "importe" juste ce fichier
// partout où on a besoin de parler à la base de données.
// ============================================================

// On importe "Pool" depuis le package "pg" (déjà installé avec npm install pg)
// Un "Pool" = une réserve de connexions réutilisables vers PostgreSQL.
// C'est plus performant qu'ouvrir/fermer une connexion à chaque requête.
const { Pool } = require('pg');

// On charge les variables d'environnement définies dans le fichier .env
// (ex: DB_USER, DB_PASSWORD...). require('dotenv').config() est déjà
// appelé dans server.js, donc process.env est déjà rempli ici.

// On crée la "Pool" en lui donnant les informations de connexion.
// Toutes ces valeurs viennent du fichier .env (jamais écrites en dur ici,
// pour la sécurité : on ne met jamais de mot de passe directement dans le code).
const pool = new Pool({
    user: process.env.DB_USER,         // nom d'utilisateur PostgreSQL (souvent "postgres")
    host: process.env.DB_HOST,         // généralement "localhost" en développement
    database: process.env.DB_NAME,     // nom de la base, ex: "rentgo_tunisia"
    password: process.env.DB_PASSWORD, // le mot de passe que vous avez choisi à l'installation
    port: process.env.DB_PORT || 5432, // 5432 = port par défaut de PostgreSQL
});

// Petit test : dès que le fichier est chargé, on vérifie que la connexion
// fonctionne, et on affiche un message clair dans le terminal.
pool.connect()
    .then((client) => {
        console.log('✅ Connecté à la base de données PostgreSQL');
        client.release(); // on relâche cette connexion de test dans le pool
    })
    .catch((err) => {
        console.error('❌ Erreur de connexion à PostgreSQL :', err.message);
    });

// On exporte "pool" pour pouvoir l'utiliser dans les autres fichiers
// avec : const pool = require('../config/db');
module.exports = pool;

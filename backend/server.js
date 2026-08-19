// ============================================================
// server.js — Point d'entrée du backend RentGo Tunisia
// ------------------------------------------------------------
// C'est LE fichier qu'on lance pour démarrer le serveur.
// Il assemble tous les morceaux : middlewares globaux + routes.
// ============================================================

const express = require('express');
const cors = require('cors');
require('dotenv').config();
// Charge le fichier .env et remplit process.env avec son contenu
// (DB_USER, JWT_SECRET, PORT...). Doit être appelé le plus tôt possible.

// On importe la connexion à la base (le fichier config/db.js se
// connecte automatiquement dès qu'on l'importe, voir ses commentaires)
require('./config/db');

// On importe nos 3 groupes de routes
const authRoutes = require('./routes/authRoutes');
const vehicleRoutes = require('./routes/vehicleRoutes');
const rentalRoutes = require('./routes/rentalRoutes');

const app = express();

// --- Middlewares globaux (s'appliquent à TOUTES les requêtes) ---

app.use(cors());
// Autorise l'app Flutter (qui tourne sur un autre "domaine"/port) à
// appeler cette API sans être bloquée par le navigateur/le système

app.use(express.json());
// Permet à Express de comprendre le JSON envoyé dans le corps des
// requêtes (req.body) — indispensable pour lire les données envoyées
// par l'app Flutter (ex: { "phoneNumber": "...", "password": "..." })

// --- Route de test, pour vérifier que le serveur tourne ---
app.get('/', (req, res) => {
    res.send('RentGo Tunisia API is running 🚴');
});

// --- Branchement des routes ---
// Toutes les routes définies dans authRoutes.js seront accessibles
// sous le préfixe /api/auth (ex: /api/auth/login, /api/auth/register)
app.use('/api/auth', authRoutes);

// Toutes les routes véhicules sous /api/vehicles
app.use('/api/vehicles', vehicleRoutes);

// Toutes les routes locations sous /api/rentals
app.use('/api/rentals', rentalRoutes);

// --- Gestion des routes inexistantes (404) ---
// Si aucune route ci-dessus ne correspond, on répond proprement
// au lieu de laisser Express planter avec une erreur brute
app.use((req, res) => {
    res.status(404).json({ message: 'Route non trouvée.' });
});

// --- Démarrage du serveur ---
const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
    console.log(`🚀 Server running on port ${PORT}`);
    console.log(`   → http://localhost:${PORT}`);
});

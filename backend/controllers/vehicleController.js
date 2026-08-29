// ============================================================
// controllers/vehicleController.js
// ------------------------------------------------------------
// Gère tout ce qui concerne les véhicules : les lister pour les
// afficher sur la carte, voir le détail d'un véhicule, et (côté
// admin) en ajouter/modifier.
// ============================================================

const pool = require('../config/db');

// --------------------------------------------------------------
// GET /api/vehicles — Liste de tous les véhicules disponibles
// --------------------------------------------------------------
// C'est cette route que l'app Flutter appelle pour afficher les
// pins (marqueurs) sur la carte OpenStreetMap.
async function getAllVehicles(req, res) {
    try {
        const result = await pool.query(
            `SELECT id, type, qr_code, status, battery_level, latitude, longitude, price_per_minute
             FROM vehicles
             WHERE status = 'available'
             ORDER BY created_at DESC`
        );

        res.status(200).json(result.rows);
    } catch (error) {
        console.error(error);
        res.status(500).json({ message: 'Erreur serveur lors de la récupération des véhicules.' });
    }
}

// --------------------------------------------------------------
// GET /api/vehicles/:id — Détail d'un véhicule précis
// --------------------------------------------------------------
async function getVehicleById(req, res) {
    // req.params.id vient de l'URL, ex: /api/vehicles/abc-123
    const { id } = req.params;

    try {
        const result = await pool.query('SELECT * FROM vehicles WHERE id = $1', [id]);

        if (result.rows.length === 0) {
            return res.status(404).json({ message: 'Véhicule introuvable.' });
        }

        res.status(200).json(result.rows[0]);
    } catch (error) {
        console.error(error);
        res.status(500).json({ message: 'Erreur serveur.' });
    }
}

// --------------------------------------------------------------
// GET /api/vehicles/qr/:qrCode — Trouver un véhicule par son QR code
// --------------------------------------------------------------
// Utilisé juste après le scan du QR code dans l'app, pour vérifier
// que le véhicule existe et qu'il est bien disponible avant de
// démarrer une location.
async function getVehicleByQrCode(req, res) {
    const { qrCode } = req.params;

    try {
        const result = await pool.query('SELECT * FROM vehicles WHERE qr_code = $1', [qrCode]);

        if (result.rows.length === 0) {
            return res.status(404).json({ message: 'QR code non reconnu.' });
        }

        const vehicle = result.rows[0];

        if (vehicle.status !== 'available') {
            return res.status(409).json({ message: 'Ce véhicule n\'est pas disponible actuellement.' });
        }

        res.status(200).json(vehicle);
    } catch (error) {
        console.error(error);
        res.status(500).json({ message: 'Erreur serveur.' });
    }
}

module.exports = { getAllVehicles, getVehicleById, getVehicleByQrCode };

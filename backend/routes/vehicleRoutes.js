// ============================================================
// routes/vehicleRoutes.js
// ============================================================

const express = require('express');
const router = express.Router();

const { getAllVehicles, getVehicleById, getVehicleByQrCode } = require('../controllers/vehicleController');
const { verifyToken } = require('../middleware/authMiddleware');

// GET /api/vehicles — liste des véhicules disponibles (pour la carte)
// Protégé par verifyToken : il faut être connecté pour voir la carte
router.get('/', verifyToken, getAllVehicles);

// GET /api/vehicles/qr/:qrCode — trouver un véhicule par son QR code
// ⚠️ Cette route DOIT être déclarée AVANT /:id, sinon Express pense
// que "qr" est une valeur de :id et ne trouve jamais la bonne route
router.get('/qr/:qrCode', verifyToken, getVehicleByQrCode);

// GET /api/vehicles/:id — détail d'un véhicule précis
router.get('/:id', verifyToken, getVehicleById);

module.exports = router;

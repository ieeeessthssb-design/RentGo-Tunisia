// ============================================================
// routes/authRoutes.js
// ------------------------------------------------------------
// Un fichier de "routes" fait le lien entre une URL + une méthode
// HTTP (GET, POST...) et la fonction du controller à exécuter.
// C'est comme un standard téléphonique : "cet appel va à ce bureau".
// ============================================================

const express = require('express');
const router = express.Router();
// express.Router() crée un "mini-serveur" indépendant qu'on va
// ensuite brancher sur le serveur principal dans server.js

const { register, verifyOtp, resendOtp, login, getMe, requestPasswordReset, resetPassword } = require('../controllers/authController');
const { verifyToken } = require('../middleware/authMiddleware');

// Quand une requête POST arrive sur /api/auth/register,
// on exécute la fonction register() du controller
router.post('/register', register);

// POST /api/auth/verify-otp
router.post('/verify-otp', verifyOtp);

// POST /api/auth/resend-otp
router.post('/resend-otp', resendOtp);

// POST /api/auth/login
router.post('/login', login);
router.post('/forgot-password', requestPasswordReset);
router.post('/reset-password', resetPassword);

// GET /api/auth/me
router.get('/me', verifyToken, getMe);

module.exports = router;

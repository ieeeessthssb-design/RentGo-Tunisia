// ============================================================
// controllers/authController.js
// ------------------------------------------------------------
// Un "controller" contient la LOGIQUE de chaque route : que
// faire quand telle requête arrive. Les fichiers "routes/"
// disent QUELLE URL déclenche QUELLE fonction ; les
// "controllers" disent CE QUE fait cette fonction.
//
// Ici : inscription, vérification du code OTP, et connexion.
// ============================================================

const pool = require('../config/db');       // notre connexion PostgreSQL
const bcrypt = require('bcrypt');           // pour hacher les mots de passe
const jwt = require('jsonwebtoken');        // pour générer les tokens de session

// --------------------------------------------------------------
// 1. INSCRIPTION — POST /api/auth/register
// --------------------------------------------------------------
// L'utilisateur envoie : nom complet, numéro de téléphone, CIN, mot de passe
async function register(req, res) {
    // req.body = les données envoyées par l'app Flutter en JSON
    const { fullName, phoneNumber, cin, password } = req.body;

    // Vérification simple : tous les champs obligatoires sont-ils remplis ?
    if (!fullName || !phoneNumber || !password) {
        return res.status(400).json({ message: 'Nom, téléphone et mot de passe sont obligatoires.' });
    }

    try {
        // On vérifie si ce numéro de téléphone existe déjà dans la base
        const existingUser = await pool.query(
            'SELECT id FROM users WHERE phone_number = $1',
            [phoneNumber]
            // $1 est un "placeholder" rempli par phoneNumber.
            // On fait TOUJOURS ça (au lieu de coller la valeur directement
            // dans la requête SQL) pour éviter les injections SQL, une
            // faille de sécurité très courante.
        );

        if (existingUser.rows.length > 0) {
            return res.status(409).json({ message: 'Ce numéro de téléphone est déjà utilisé.' });
        }

        // On hache le mot de passe avant de le stocker (jamais en clair !)
        // "10" = le nombre de "tours" de chiffrement (plus c'est haut, plus
        // c'est sécurisé mais lent ; 10 est un bon compromis standard).
        const passwordHash = await bcrypt.hash(password, 10);

        // On insère le nouvel utilisateur dans la table "users"
        const result = await pool.query(
            `INSERT INTO users (full_name, phone_number, cin, password_hash)
             VALUES ($1, $2, $3, $4)
             RETURNING id, full_name, phone_number, is_verified`,
            // RETURNING = demande à PostgreSQL de nous renvoyer les colonnes
            // de la ligne qu'on vient de créer, pratique pour confirmer
            [fullName, phoneNumber, cin || null, passwordHash]
        );

        const newUser = result.rows[0];

        // --- Génération et "envoi" du code OTP ---
        // Pour le MVP, on SIMULE l'envoi SMS : on génère un code à 6 chiffres
        // et on l'affiche dans la console du serveur au lieu de l'envoyer par
        // un vrai service SMS (payant). Plus tard vous pourrez brancher un
        // vrai fournisseur SMS ici (Twilio, etc.)
        const otpCode = Math.floor(100000 + Math.random() * 900000).toString();
        // Math.random() donne un nombre entre 0 et 1 ; on le transforme
        // en un nombre à 6 chiffres entre 100000 et 999999

        const expiresAt = new Date(Date.now() + 5 * 60 * 1000);
        // Le code expire dans 5 minutes (5 * 60 secondes * 1000 millisecondes)

        await pool.query(
            `INSERT INTO otp_codes (phone_number, code, expires_at)
             VALUES ($1, $2, $3)`,
            [phoneNumber, otpCode, expiresAt]
        );

        console.log(`📱 [SIMULATION SMS] Code OTP pour ${phoneNumber} : ${otpCode}`);

        // On répond au client (l'app Flutter) que tout s'est bien passé
        res.status(201).json({
            message: 'Inscription réussie. Un code de vérification a été envoyé.',
            user: newUser,
        });
    } catch (error) {
        console.error(error);
        res.status(500).json({ message: 'Erreur serveur lors de l\'inscription.' });
    }
}

// --------------------------------------------------------------
// 2. VÉRIFICATION OTP — POST /api/auth/verify-otp
// --------------------------------------------------------------
async function verifyOtp(req, res) {
    const { phoneNumber, code } = req.body;

    if (!phoneNumber || !code) {
        return res.status(400).json({ message: 'Numéro de téléphone et code requis.' });
    }

    try {
        // On cherche le dernier code OTP envoyé à ce numéro, non utilisé,
        // et encore valide (pas expiré)
        const result = await pool.query(
            `SELECT * FROM otp_codes
             WHERE phone_number = $1 AND code = $2
               AND is_used = FALSE AND expires_at > NOW()
             ORDER BY created_at DESC LIMIT 1`,
            [phoneNumber, code]
        );

        if (result.rows.length === 0) {
            return res.status(400).json({ message: 'Code invalide ou expiré.' });
        }

        // On marque ce code comme utilisé (pour qu'il ne puisse pas resservir)
        await pool.query('UPDATE otp_codes SET is_used = TRUE WHERE id = $1', [result.rows[0].id]);

        // On active le compte utilisateur correspondant
        await pool.query('UPDATE users SET is_verified = TRUE WHERE phone_number = $1', [phoneNumber]);

        res.status(200).json({ message: 'Compte vérifié avec succès. Vous pouvez vous connecter.' });
    } catch (error) {
        console.error(error);
        res.status(500).json({ message: 'Erreur serveur lors de la vérification.' });
    }
}

// --------------------------------------------------------------
// 3. CONNEXION — POST /api/auth/login
// --------------------------------------------------------------
async function login(req, res) {
    const { phoneNumber, password } = req.body;

    if (!phoneNumber || !password) {
        return res.status(400).json({ message: 'Téléphone et mot de passe requis.' });
    }

    try {
        const result = await pool.query('SELECT * FROM users WHERE phone_number = $1', [phoneNumber]);

        if (result.rows.length === 0) {
            // Message volontairement vague ("téléphone OU mot de passe") pour
            // ne pas révéler à un attaquant si le numéro existe ou non
            return res.status(401).json({ message: 'Téléphone ou mot de passe incorrect.' });
        }

        const user = result.rows[0];

        // On compare le mot de passe envoyé avec le hash stocké en base
        const isPasswordValid = await bcrypt.compare(password, user.password_hash);

        if (!isPasswordValid) {
            return res.status(401).json({ message: 'Téléphone ou mot de passe incorrect.' });
        }

        if (!user.is_verified) {
            return res.status(403).json({ message: 'Compte non vérifié. Veuillez valider votre code OTP.' });
        }

        if (user.is_suspended) {
            return res.status(403).json({ message: 'Ce compte a été suspendu.' });
        }

        // On génère un token JWT : une sorte de "badge d'accès" temporaire
        // que l'app Flutter va conserver et renvoyer à chaque requête pour
        // prouver qui elle est, sans avoir à renvoyer le mot de passe.
        const token = jwt.sign(
            { id: user.id, phoneNumber: user.phone_number, role: user.role },
            process.env.JWT_SECRET,
            { expiresIn: '7d' } // le token reste valide 7 jours
        );

        res.status(200).json({
            message: 'Connexion réussie.',
            token,
            user: {
                id: user.id,
                fullName: user.full_name,
                phoneNumber: user.phone_number,
                role: user.role,
            },
        });
    } catch (error) {
        console.error(error);
        res.status(500).json({ message: 'Erreur serveur lors de la connexion.' });
    }
}

// On exporte les 3 fonctions pour pouvoir les utiliser dans routes/authRoutes.js
module.exports = { register, verifyOtp, login };

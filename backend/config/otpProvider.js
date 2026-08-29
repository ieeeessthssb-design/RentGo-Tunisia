const twilio = require('twilio');

function isPlaceholder(value) {
    return !value
        || /^(your_|change_|replace_)/i.test(value)
        || /^ACx+$/i.test(value)
        || /^x+$/i.test(value)
        || value === '+15017122661';
}

function hasTwilioConfig() {
    const sid = process.env.TWILIO_ACCOUNT_SID;
    const token = process.env.TWILIO_AUTH_TOKEN;
    const from = process.env.TWILIO_FROM_NUMBER || process.env.TWILIO_PHONE_NUMBER;

    return sid?.startsWith('AC')
        && !isPlaceholder(sid)
        && !isPlaceholder(token)
        && !isPlaceholder(from);
}

function twilioSender() {
    const client = twilio(process.env.TWILIO_ACCOUNT_SID, process.env.TWILIO_AUTH_TOKEN);
    const from = process.env.TWILIO_FROM_NUMBER || process.env.TWILIO_PHONE_NUMBER;

    return {
        type: 'twilio',
        send: async (phone, otp) => {
            try {
                const message = await client.messages.create({
                    body: `Votre code RentGo-Tunisia est : ${otp}. Il expire dans 5 minutes.`,
                    from,
                    to: phone,
                });
                console.log(`✅ SMS OTP envoyé via Twilio (SID: ${message.sid})`);
            } catch (error) {
                console.error('❌ Erreur Twilio OTP :', error.message || error);
                const smsError = new Error('Impossible d\'envoyer le SMS OTP. Vérifiez la configuration Twilio et le numéro.');
                smsError.statusCode = 502;
                throw smsError;
            }
        },
    };
}

function consoleSender() {
    return {
        type: 'console',
        send: async (phone, otp) => {
            console.log(`📱 [OTP DEV] Code pour ${phone} : ${otp}`);
        },
    };
}

function getOtpProvider() {
    const mode = (process.env.OTP_DELIVERY_MODE || 'auto').toLowerCase();
    const configured = hasTwilioConfig();

    if (mode === 'twilio') {
        if (!configured) {
            const error = new Error('OTP_DELIVERY_MODE=twilio requiert une configuration Twilio valide (SID, TOKEN et FROM_NUMBER).');
            error.statusCode = 503;
            throw error;
        }
        return twilioSender();
    }

    if (mode === 'auto' && configured) {
        return twilioSender();
    }

    if (!['auto', 'console'].includes(mode)) {
        console.warn(`⚠️ OTP_DELIVERY_MODE=${mode} inconnu, mode console utilisé.`);
    }
    return consoleSender();
}

module.exports = { getOtpProvider };

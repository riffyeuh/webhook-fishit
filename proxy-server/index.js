/**
 * Fish It! Webhook Proxy Server
 * 
 * Menerima data dari Roblox game dan meneruskan ke Discord webhook
 * dengan format embed yang proper.
 * 
 * Kenapa perlu proxy?
 * - Roblox memblokir koneksi langsung ke discord.com
 * - Proxy ini bertindak sebagai perantara
 * - Juga menambahkan rate limiting dan validasi
 */

require('dotenv').config();
const express = require('express');
const fetch = require('node-fetch');
const cors = require('cors');
const rateLimit = require('express-rate-limit');

const app = express();
const PORT = process.env.PORT || 3000;
const DISCORD_WEBHOOK_URL = process.env.DISCORD_WEBHOOK_URL;
const API_SECRET = process.env.API_SECRET;

// Middleware
app.use(cors());
app.use(express.json({ limit: '1mb' }));

// Rate limiting - max 10 requests per minute per IP
const limiter = rateLimit({
    windowMs: 60 * 1000, // 1 menit
    max: 10,
    message: { error: 'Too many requests, please try again later.' },
    standardHeaders: true,
    legacyHeaders: false,
});

app.use('/api/webhook', limiter);

// Logging middleware
app.use((req, res, next) => {
    const timestamp = new Date().toISOString();
    console.log(`[${timestamp}] ${req.method} ${req.path}`);
    next();
});

/**
 * Health check endpoint
 */
app.get('/', (req, res) => {
    res.json({
        status: 'online',
        service: 'Fish It! Webhook Proxy',
        version: '1.0.0',
        timestamp: new Date().toISOString()
    });
});

app.get('/health', (req, res) => {
    res.json({ status: 'healthy' });
});

/**
 * Main webhook endpoint
 * Menerima data dari Roblox dan forward ke Discord
 */
app.post('/api/webhook', async (req, res) => {
    try {
        // Validasi webhook URL
        if (!DISCORD_WEBHOOK_URL) {
            console.error('DISCORD_WEBHOOK_URL not configured!');
            return res.status(500).json({ error: 'Webhook URL not configured' });
        }

        // Optional: Validasi API secret
        if (API_SECRET && API_SECRET !== 'your-secret-key-here') {
            const authHeader = req.headers['x-api-key'] || req.headers['authorization'];
            if (authHeader !== API_SECRET) {
                return res.status(401).json({ error: 'Unauthorized' });
            }
        }

        const payload = req.body;

        // Validasi payload
        if (!payload || (!payload.embeds && !payload.content)) {
            return res.status(400).json({ error: 'Invalid payload: must contain embeds or content' });
        }

        // Forward ke Discord
        const discordResponse = await fetch(DISCORD_WEBHOOK_URL, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
            },
            body: JSON.stringify(payload),
        });

        if (discordResponse.ok || discordResponse.status === 204) {
            console.log('✅ Webhook forwarded successfully to Discord');
            return res.status(200).json({ success: true, message: 'Webhook sent to Discord' });
        }

        // Handle Discord rate limiting
        if (discordResponse.status === 429) {
            const retryAfter = discordResponse.headers.get('retry-after');
            console.warn(`⚠️ Discord rate limited. Retry after: ${retryAfter}s`);
            return res.status(429).json({
                error: 'Discord rate limited',
                retryAfter: retryAfter
            });
        }

        // Other errors
        const errorBody = await discordResponse.text();
        console.error(`❌ Discord error ${discordResponse.status}: ${errorBody}`);
        return res.status(discordResponse.status).json({
            error: 'Discord webhook failed',
            status: discordResponse.status,
            details: errorBody
        });

    } catch (error) {
        console.error('❌ Server error:', error.message);
        return res.status(500).json({ error: 'Internal server error', details: error.message });
    }
});

/**
 * Custom embed endpoint - Format data ikan menjadi embed yang bagus
 * Endpoint alternatif yang menerima data mentah dan memformat sendiri
 */
app.post('/api/fish-catch', async (req, res) => {
    try {
        if (!DISCORD_WEBHOOK_URL) {
            return res.status(500).json({ error: 'Webhook URL not configured' });
        }

        const {
            playerName,
            displayName,
            fishName,
            fishWeight,
            fishMutation,
            fishRarity,
            sellPrice,
            fishImage,
            serverType
        } = req.body;

        // Validasi required fields
        if (!playerName || !fishName) {
            return res.status(400).json({ error: 'Missing required fields: playerName, fishName' });
        }

        // Mutation emoji mapping
        const mutationEmojis = {
            'None': '',
            'Albino': '🤍',
            'Golden': '✨',
            'Negative': '🖤',
            'Translucent': '💎',
            'Giant': '🔥',
            'Tiny': '🔹',
            'Sparkling': '⭐',
            'Radioactive': '☢️',
            'Frozen': '❄️',
        };

        const mutationEmoji = mutationEmojis[fishMutation] || '🧬';
        const mutationDisplay = fishMutation === 'None' ? 'Tanpa Mutasi' : `${mutationEmoji} ${fishMutation}`;

        // Rarity color mapping
        const rarityColors = {
            'Common': 0x808080,
            'Uncommon': 0x00FF00,
            'Rare': 0x0080FF,
            'Epic': 0x8000FF,
            'Legendary': 0xFF8000,
            'Mythical': 0xFF0080,
            'Secret': 0xFFD700,
        };

        const embedColor = rarityColors[fishRarity] || 0xFFD700;

        // Format harga
        const formattedPrice = sellPrice
            ? `$${Number(sellPrice).toLocaleString('id-ID')}`
            : 'N/A';

        // Buat Discord embed
        const embed = {
            title: '🎣 SECRET FISH CAUGHT! 🎣',
            description: `> Seseorang menangkap ikan **${fishRarity || 'Secret'}** yang langka!`,
            color: embedColor,
            fields: [
                {
                    name: '👤 Pemain',
                    value: `**${displayName || playerName}** (@${playerName})`,
                    inline: true
                },
                {
                    name: '🐟 Nama Ikan',
                    value: `**${fishName}**`,
                    inline: true
                },
                {
                    name: '📊 Rarity',
                    value: `**${fishRarity || 'Secret'}**`,
                    inline: true
                },
                {
                    name: '⚖️ Berat',
                    value: `**${Number(fishWeight || 0).toFixed(2)} kg**`,
                    inline: true
                },
                {
                    name: '🧬 Mutasi',
                    value: `**${mutationDisplay}**`,
                    inline: true
                },
                {
                    name: '💰 Harga Jual',
                    value: `**${formattedPrice}**`,
                    inline: true
                },
            ],
            footer: {
                text: `Fish It! | ${serverType || 'Private Server'} | ${new Date().toLocaleString('id-ID', { timeZone: 'Asia/Jakarta' })}`
            },
            timestamp: new Date().toISOString()
        };

        // Tambahkan gambar jika ada
        if (fishImage) {
            embed.thumbnail = { url: fishImage };
            embed.image = { url: fishImage };
        }

        const payload = {
            content: fishRarity === 'Secret' ? '🚨 **SECRET FISH ALERT!** 🚨' : null,
            embeds: [embed]
        };

        // Forward ke Discord
        const discordResponse = await fetch(DISCORD_WEBHOOK_URL, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(payload),
        });

        if (discordResponse.ok || discordResponse.status === 204) {
            console.log(`✅ Fish catch notification sent: ${fishName} by ${playerName}`);
            return res.status(200).json({ success: true });
        }

        if (discordResponse.status === 429) {
            const retryAfter = discordResponse.headers.get('retry-after');
            return res.status(429).json({ error: 'Rate limited', retryAfter });
        }

        const errorBody = await discordResponse.text();
        return res.status(discordResponse.status).json({ error: errorBody });

    } catch (error) {
        console.error('❌ Error:', error.message);
        return res.status(500).json({ error: error.message });
    }
});

// Start server
app.listen(PORT, () => {
    console.log('╔══════════════════════════════════════════════╗');
    console.log('║   🐟 Fish It! Webhook Proxy Server v1.0     ║');
    console.log('╠══════════════════════════════════════════════╣');
    console.log(`║   Port: ${PORT}                                ║`);
    console.log(`║   Status: Running                            ║`);
    console.log(`║   Webhook: ${DISCORD_WEBHOOK_URL ? '✅ Configured' : '❌ NOT SET'}          ║`);
    console.log('╚══════════════════════════════════════════════╝');
    console.log('');
    console.log('Endpoints:');
    console.log(`  GET  /           - Health check`);
    console.log(`  POST /api/webhook    - Raw webhook forward`);
    console.log(`  POST /api/fish-catch - Formatted fish catch notification`);
    console.log('');
});

module.exports = app;

# 🐟 Fish It! Secret Fish Webhook Notifier

Sistem notifikasi otomatis yang mengirimkan alert ke Discord setiap kali ada pemain yang menangkap **ikan Secret** di Private Server game [Fish It!](https://www.roblox.com/games/121864768012064) di Roblox.

---

## 📋 Fitur

- ✅ Deteksi otomatis tangkapan ikan Secret
- ✅ Notifikasi Discord dengan embed yang informatif
- ✅ Menampilkan: Username, Display Name, Nama Ikan, Berat, Mutasi, Harga Jual, Gambar
- ✅ Rate limiting untuk mencegah spam
- ✅ Webhook proxy (karena Roblox memblokir akses langsung ke Discord)
- ✅ Siap deploy ke Vercel (gratis)

---

## 🏗️ Arsitektur

```
┌──────────────┐     HTTP POST      ┌──────────────────┐     HTTP POST      ┌─────────────┐
│  Roblox Game │  ───────────────►  │  Proxy Server    │  ───────────────►  │   Discord   │
│  (Fish It!)  │                    │  (Vercel/VPS)    │                    │   Webhook   │
└──────────────┘                    └──────────────────┘                    └─────────────┘
```

---

## 🚀 Cara Setup

### Langkah 1: Setup Discord Webhook

1. Buka Discord server kamu
2. Pergi ke **Server Settings** → **Integrations** → **Webhooks**
3. Klik **New Webhook**
4. Beri nama (contoh: "Fish It! Notifier")
5. Pilih channel untuk notifikasi
6. **Copy Webhook URL** → simpan untuk nanti

---

### Langkah 2: Deploy Proxy Server ke Vercel (GRATIS)

#### Opsi A: Deploy via Vercel CLI

```bash
# 1. Clone/download folder proxy-server
cd proxy-server

# 2. Install Vercel CLI
npm install -g vercel

# 3. Login ke Vercel
vercel login

# 4. Deploy
vercel

# 5. Set environment variable
vercel env add DISCORD_WEBHOOK_URL
# Paste webhook URL dari Langkah 1

# 6. Redeploy
vercel --prod
```

#### Opsi B: Deploy via Vercel Dashboard

1. Push repo ini ke GitHub
2. Buka [vercel.com](https://vercel.com) dan login
3. Klik **"New Project"** → Import dari GitHub
4. Pilih folder `proxy-server` sebagai root directory
5. Di **Environment Variables**, tambahkan:
   - `DISCORD_WEBHOOK_URL` = webhook URL dari Langkah 1
6. Klik **Deploy**
7. Catat URL yang diberikan Vercel (contoh: `https://fishit-webhook.vercel.app`)

#### Opsi C: Jalankan di VPS sendiri

```bash
cd proxy-server
cp .env.example .env
# Edit .env dan masukkan DISCORD_WEBHOOK_URL
npm install
npm start
```

---

### Langkah 3: Setup Script di Roblox

1. Buka **Roblox Studio**
2. Buka game Private Server Fish It! kamu (atau buat place baru)
3. Pergi ke **Game Settings** → **Security** → Aktifkan **"Allow HTTP Requests"**
4. Di **Explorer**, buat **Script** baru di `ServerScriptService`
5. Copy isi file `roblox/FishCatchWebhook.lua` ke script tersebut
6. **PENTING:** Ganti `WEBHOOK_PROXY_URL` di baris konfigurasi:

```lua
WEBHOOK_PROXY_URL = "https://your-vercel-url.vercel.app/api/webhook",
```

Ganti dengan URL Vercel kamu dari Langkah 2.

7. Publish game

---

### Langkah 4: Testing

Di Roblox Studio Command Bar, jalankan:

```lua
_G.TestWebhook("NamaPlayer", "Orca", 55.5, "Golden")
```

Jika berhasil, kamu akan melihat notifikasi di Discord channel!

---

## 📁 Struktur File

```
webhook-fishit/
├── README.md                 # Dokumentasi ini
├── .gitignore
├── roblox/
│   └── FishCatchWebhook.lua  # Script Roblox (taruh di ServerScriptService)
└── proxy-server/
    ├── index.js              # Express server (proxy webhook)
    ├── package.json          # Dependencies
    ├── vercel.json           # Config deployment Vercel
    └── .env.example          # Template environment variables
```

---

## 📨 Format Notifikasi Discord

Setiap notifikasi akan tampil seperti ini:

```
🚨 SECRET FISH ALERT! 🚨

┌─────────────────────────────────────┐
│  🎣 SECRET FISH CAUGHT! 🎣          │
│                                     │
│  👤 Pemain: PlayerName (@username)  │
│  🐟 Nama Ikan: Orca                │
│  📊 Rarity: Secret                 │
│  ⚖️ Berat: 55.50 kg               │
│  🧬 Mutasi: ✨ Golden              │
│  💰 Harga Jual: $275.000           │
│                                     │
│  [Gambar Ikan]                      │
│                                     │
│  Fish It! | Private Server          │
└─────────────────────────────────────┘
```

---

## ⚙️ Konfigurasi Tambahan

### Menambahkan Ikan Secret Baru

Edit bagian `FISH_DATABASE` di script Lua:

```lua
["Nama Ikan Baru"] = {
    image = "https://link-gambar-ikan.png",
    basePrice = 100000
}
```

### Menambahkan Mutasi Baru

Edit bagian `MUTATIONS` di script Lua:

```lua
["NamaMutasi"] = { multiplier = 2.0, emoji = "🌟" }
```

### Filter Rarity

Secara default hanya ikan Secret yang di-notify. Untuk menambah rarity lain:

```lua
NOTIFY_RARITIES = {
    ["Secret"] = true,
    ["Legendary"] = true,  -- uncomment ini
    ["Mythical"] = true,   -- atau ini
}
```

---

## ⚠️ Catatan Penting

1. **Script ini untuk Private Server** - Kamu hanya bisa menjalankan custom script di game yang kamu miliki atau private server dengan akses developer.

2. **Struktur Game Bisa Berubah** - Jika developer Fish It! update game, path RemoteEvent bisa berubah. Kamu perlu menyesuaikan bagian `possiblePaths` di script Lua.

3. **HttpService Harus Aktif** - Pastikan "Allow HTTP Requests" sudah diaktifkan di Game Settings.

4. **Rate Limiting** - Proxy server membatasi 10 request per menit per IP untuk mencegah spam.

5. **Gambar Ikan** - Kamu perlu mengganti placeholder image URL di `FISH_DATABASE` dengan URL gambar ikan yang sebenarnya (bisa upload ke Imgur atau gunakan link dari wiki game).

---

## 🛠️ Troubleshooting

| Masalah | Solusi |
|---------|--------|
| Tidak ada notifikasi | Cek apakah HttpService aktif dan URL proxy benar |
| Error 401 Unauthorized | Cek API_SECRET di proxy dan script cocok |
| Error 429 Rate Limited | Tunggu beberapa detik, Discord membatasi request |
| "Could not find catch event" | Sesuaikan `possiblePaths` dengan struktur game |
| Proxy error 500 | Cek apakah DISCORD_WEBHOOK_URL sudah diset di environment |

---

## 📄 License

MIT License - Bebas digunakan dan dimodifikasi.

---

## 🤝 Kontribusi

Silakan fork dan sesuaikan dengan kebutuhan server Discord kamu!

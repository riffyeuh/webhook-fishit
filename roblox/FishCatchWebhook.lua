--[[
    Fish It! Secret Fish Webhook Notifier
    Game ID: 121864768012064
    
    INSTRUKSI PEMASANGAN:
    1. Letakkan script ini di ServerScriptService
    2. Pastikan HttpService sudah di-enable di Game Settings > Security
    3. Ganti WEBHOOK_PROXY_URL dengan URL proxy server kamu
    4. Script ini akan mendeteksi ketika pemain mendapatkan ikan Secret
       dan mengirim notifikasi ke Discord
    
    CATATAN: Script ini menggunakan pendekatan "hook" pada inventory/backpack
    pemain. Karena Fish It! adalah game buatan developer lain, kamu perlu
    menyesuaikan cara deteksi berdasarkan struktur game yang ada di private server.
]]--

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

----------------------------------------------------------------------
-- KONFIGURASI (GANTI SESUAI KEBUTUHAN)
----------------------------------------------------------------------
local CONFIG = {
    -- URL webhook proxy server (WAJIB DIGANTI)
    WEBHOOK_PROXY_URL = "https://your-webhook-proxy.vercel.app/api/webhook",
    
    -- Warna embed Discord (hex -> decimal)
    EMBED_COLOR_SECRET = 16766720, -- Gold/Emas untuk Secret fish
    
    -- Cooldown antara notifikasi (detik) untuk mencegah spam
    COOLDOWN_SECONDS = 3,
    
    -- Game info
    GAME_NAME = "Fish It!",
    GAME_ID = 121864768012064,
    
    -- Rarity filter - hanya kirim notif untuk rarity ini
    NOTIFY_RARITIES = {
        ["Secret"] = true,
        -- Tambahkan rarity lain jika mau:
        -- ["Legendary"] = true,
        -- ["Mythical"] = true,
    }
}

----------------------------------------------------------------------
-- DATA IKAN SECRET (sesuaikan dengan ikan di game Fish It!)
-- Tambahkan/ubah sesuai ikan yang ada di game
----------------------------------------------------------------------
local FISH_DATABASE = {
    -- Format: [NamaIkan] = { image = "URL gambar", basePrice = hargaDasar }
    ["Orca"] = {
        image = "https://i.imgur.com/placeholder_orca.png",
        basePrice = 50000
    },
    ["Golden Koi"] = {
        image = "https://i.imgur.com/placeholder_golden_koi.png",
        basePrice = 75000
    },
    ["Phantom Ray"] = {
        image = "https://i.imgur.com/placeholder_phantom_ray.png",
        basePrice = 100000
    },
    ["Abyssal Leviathan"] = {
        image = "https://i.imgur.com/placeholder_leviathan.png",
        basePrice = 150000
    },
    ["Crystal Jellyfish"] = {
        image = "https://i.imgur.com/placeholder_crystal_jelly.png",
        basePrice = 80000
    },
    ["Shadow Shark"] = {
        image = "https://i.imgur.com/placeholder_shadow_shark.png",
        basePrice = 120000
    },
    -- Tambahkan ikan secret lainnya di sini
}

----------------------------------------------------------------------
-- MUTATION DATA
----------------------------------------------------------------------
local MUTATIONS = {
    ["None"] = { multiplier = 1.0, emoji = "" },
    ["Albino"] = { multiplier = 1.5, emoji = "🤍" },
    ["Golden"] = { multiplier = 2.0, emoji = "✨" },
    ["Negative"] = { multiplier = 1.8, emoji = "🖤" },
    ["Translucent"] = { multiplier = 1.6, emoji = "💎" },
    ["Giant"] = { multiplier = 2.5, emoji = "🔥" },
    ["Tiny"] = { multiplier = 1.3, emoji = "🔹" },
    ["Sparkling"] = { multiplier = 2.2, emoji = "⭐" },
}

----------------------------------------------------------------------
-- COOLDOWN TRACKING
----------------------------------------------------------------------
local lastNotification = {}

----------------------------------------------------------------------
-- FUNGSI UTILITAS
----------------------------------------------------------------------

-- Kirim data ke webhook proxy
local function sendToWebhook(data)
    local success, response = pcall(function()
        return HttpService:RequestAsync({
            Url = CONFIG.WEBHOOK_PROXY_URL,
            Method = "POST",
            Headers = {
                ["Content-Type"] = "application/json"
            },
            Body = HttpService:JSONEncode(data)
        })
    end)
    
    if not success then
        warn("[Webhook] Failed to send: " .. tostring(response))
    elseif response.StatusCode ~= 200 and response.StatusCode ~= 204 then
        warn("[Webhook] HTTP Error: " .. tostring(response.StatusCode) .. " - " .. tostring(response.Body))
    else
        print("[Webhook] Notification sent successfully!")
    end
    
    return success
end

-- Cek cooldown
local function isOnCooldown(playerName)
    local lastTime = lastNotification[playerName]
    if lastTime and (os.time() - lastTime) < CONFIG.COOLDOWN_SECONDS then
        return true
    end
    return false
end

-- Hitung harga jual berdasarkan berat dan mutasi
local function calculateSellPrice(fishName, weight, mutation)
    local fishData = FISH_DATABASE[fishName]
    local basePrice = fishData and fishData.basePrice or 10000
    local mutationData = MUTATIONS[mutation] or MUTATIONS["None"]
    
    -- Formula: basePrice * (weight / 10) * mutationMultiplier
    local price = math.floor(basePrice * (weight / 10) * mutationData.multiplier)
    return price
end

-- Format angka dengan separator
local function formatNumber(num)
    local formatted = tostring(num)
    local k
    while true do
        formatted, k = string.gsub(formatted, "^(-?%d+)(%d%d%d)", '%1.%2')
        if k == 0 then break end
    end
    return formatted
end

----------------------------------------------------------------------
-- FUNGSI UTAMA: Kirim notifikasi ikan Secret
----------------------------------------------------------------------
function notifySecretFish(player, fishData)
    -- Cek cooldown
    if isOnCooldown(player.Name) then
        return
    end
    
    -- Update cooldown
    lastNotification[player.Name] = os.time()
    
    -- Ambil data ikan
    local fishName = fishData.Name or "Unknown Fish"
    local fishWeight = fishData.Weight or 0
    local fishMutation = fishData.Mutation or "None"
    local fishRarity = fishData.Rarity or "Secret"
    local fishImage = fishData.Image or (FISH_DATABASE[fishName] and FISH_DATABASE[fishName].image) or ""
    
    -- Hitung harga jual
    local sellPrice = fishData.SellPrice or calculateSellPrice(fishName, fishWeight, fishMutation)
    
    -- Mutation info
    local mutationData = MUTATIONS[fishMutation] or MUTATIONS["None"]
    local mutationDisplay = fishMutation
    if mutationData.emoji ~= "" then
        mutationDisplay = mutationData.emoji .. " " .. fishMutation
    end
    
    -- Buat payload webhook
    local webhookPayload = {
        embeds = {
            {
                title = "🎣 SECRET FISH CAUGHT! 🎣",
                description = "Seseorang baru saja menangkap ikan **Secret** di Private Server!",
                color = CONFIG.EMBED_COLOR_SECRET,
                thumbnail = {
                    url = fishImage
                },
                fields = {
                    {
                        name = "👤 Pemain",
                        value = string.format("**%s** (@%s)", player.DisplayName, player.Name),
                        inline = true
                    },
                    {
                        name = "🐟 Nama Ikan",
                        value = string.format("**%s**", fishName),
                        inline = true
                    },
                    {
                        name = "📊 Rarity",
                        value = string.format("**%s**", fishRarity),
                        inline = true
                    },
                    {
                        name = "⚖️ Berat",
                        value = string.format("**%.2f kg**", fishWeight),
                        inline = true
                    },
                    {
                        name = "🧬 Mutasi",
                        value = string.format("**%s**", mutationDisplay),
                        inline = true
                    },
                    {
                        name = "💰 Harga Jual",
                        value = string.format("**$%s**", formatNumber(sellPrice)),
                        inline = true
                    },
                },
                image = {
                    url = fishImage
                },
                footer = {
                    text = string.format("%s | Private Server", CONFIG.GAME_NAME)
                },
                timestamp = DateTime.now():ToIsoDate()
            }
        }
    }
    
    -- Kirim ke webhook (dalam thread terpisah agar tidak blocking)
    task.spawn(function()
        sendToWebhook(webhookPayload)
    end)
end

----------------------------------------------------------------------
-- METODE DETEKSI
-- Pilih salah satu metode di bawah sesuai dengan struktur game Fish It!
----------------------------------------------------------------------

--[[
    METODE 1: Hook RemoteEvent (Rekomendasi)
    Cari RemoteEvent yang di-fire ketika pemain menangkap ikan.
    Biasanya ada di ReplicatedStorage atau di dalam folder game.
    
    Uncomment dan sesuaikan kode di bawah:
]]--

-- Tunggu game load
task.wait(5)

-- Coba cari event catch fish (sesuaikan path-nya)
local function setupCatchListener()
    -- Cari di ReplicatedStorage untuk RemoteEvent terkait fishing
    -- Path ini HARUS disesuaikan dengan struktur game Fish It!
    local catchEvent = nil
    
    -- Opsi 1: Cari berdasarkan nama event
    local possiblePaths = {
        "Events/FishCaught",
        "Remotes/FishCaught", 
        "RemoteEvents/CatchFish",
        "Fishing/CatchEvent",
        "GameEvents/FishCaught",
    }
    
    for _, path in ipairs(possiblePaths) do
        local event = ReplicatedStorage:FindFirstChild(path, true)
        if event and (event:IsA("RemoteEvent") or event:IsA("RemoteFunction")) then
            catchEvent = event
            print("[Webhook] Found catch event at: " .. path)
            break
        end
    end
    
    if catchEvent then
        if catchEvent:IsA("RemoteEvent") then
            catchEvent.OnServerEvent:Connect(function(player, data)
                -- Filter hanya Secret rarity
                if data and data.Rarity and CONFIG.NOTIFY_RARITIES[data.Rarity] then
                    notifySecretFish(player, {
                        Name = data.Name or data.FishName or "Unknown",
                        Weight = data.Weight or data.FishWeight or 0,
                        Mutation = data.Mutation or data.FishMutation or "None",
                        Rarity = data.Rarity or "Secret",
                        SellPrice = data.SellPrice or data.Price or nil,
                        Image = data.Image or data.FishImage or nil,
                    })
                end
            end)
            print("[Webhook] Catch listener active (RemoteEvent)")
        end
    else
        warn("[Webhook] Could not find catch event. Using fallback method...")
        setupFallbackListener()
    end
end

--[[
    METODE 2: Fallback - Monitor chat/notifications
    Beberapa game menampilkan pesan di chat ketika Secret fish ditangkap
]]--
local function setupFallbackListener()
    -- Monitor semua pemain untuk perubahan pada leaderstats atau inventory
    local function monitorPlayer(player)
        -- Coba monitor backpack atau inventory folder
        local character = player.Character or player.CharacterAdded:Wait()
        
        -- Cek apakah ada folder khusus untuk ikan yang ditangkap
        local function checkForFishFolder()
            -- Sesuaikan path folder ikan
            local possibleFolders = {
                player:FindFirstChild("FishInventory"),
                player:FindFirstChild("Inventory"),
                player:FindFirstChild("Fish"),
                player:FindFirstChild("Catches"),
            }
            
            for _, folder in ipairs(possibleFolders) do
                if folder then
                    folder.ChildAdded:Connect(function(newFish)
                        -- Cek apakah ini ikan Secret
                        local rarity = newFish:FindFirstChild("Rarity")
                        if rarity and CONFIG.NOTIFY_RARITIES[rarity.Value] then
                            local weight = newFish:FindFirstChild("Weight")
                            local mutation = newFish:FindFirstChild("Mutation")
                            local price = newFish:FindFirstChild("SellPrice") or newFish:FindFirstChild("Price")
                            
                            notifySecretFish(player, {
                                Name = newFish.Name,
                                Weight = weight and weight.Value or 0,
                                Mutation = mutation and mutation.Value or "None",
                                Rarity = rarity.Value,
                                SellPrice = price and price.Value or nil,
                            })
                        end
                    end)
                    print("[Webhook] Monitoring fish folder for: " .. player.Name)
                    return true
                end
            end
            return false
        end
        
        -- Coba setup monitoring
        task.wait(3) -- Tunggu data player load
        if not checkForFishFolder() then
            warn("[Webhook] Could not find fish folder for: " .. player.Name)
        end
    end
    
    -- Monitor semua pemain yang join
    Players.PlayerAdded:Connect(monitorPlayer)
    
    -- Monitor pemain yang sudah ada
    for _, player in ipairs(Players:GetPlayers()) do
        task.spawn(monitorPlayer, player)
    end
end

----------------------------------------------------------------------
-- METODE 3: Manual Trigger (untuk testing)
-- Bisa dipanggil dari Command Bar di Studio
----------------------------------------------------------------------
_G.TestWebhook = function(playerName, fishName, weight, mutation)
    local player = Players:FindFirstChild(playerName)
    if not player then
        warn("Player not found: " .. playerName)
        return
    end
    
    notifySecretFish(player, {
        Name = fishName or "Test Fish",
        Weight = weight or 99.99,
        Mutation = mutation or "Golden",
        Rarity = "Secret",
    })
    print("Test webhook sent!")
end

----------------------------------------------------------------------
-- INISIALISASI
----------------------------------------------------------------------
print("[Webhook] Fish It! Secret Fish Notifier v1.0")
print("[Webhook] Game ID: " .. CONFIG.GAME_ID)
print("[Webhook] Initializing catch listener...")

setupCatchListener()

print("[Webhook] System ready! Monitoring for Secret fish catches...")
print("[Webhook] Test command: _G.TestWebhook('PlayerName', 'Orca', 50.5, 'Golden')")

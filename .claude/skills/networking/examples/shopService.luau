-- src/server/services/shopService.luau
-- Validate intent -> check server-side facts -> write player data.
local Data = require("@game/ReplicatedStorage/Shared/data").server
local remotes = require("@game/ReplicatedStorage/Shared/remotes")

-- prices live on the server; the client only sends an id
local CATALOG: { [string]: number } = {
    rod = 100,
    bait = 10,
}
local COOLDOWN = 0.25

local lastPurchase: { [Player]: number } = {}

local function onBuyItem(player: Player, ...: unknown)
    -- 1. shape
    local itemId = remotes.assert(remotes.buyItem, ...)

    -- 2. meaning
    local price = CATALOG[itemId]
    if not price then
        return
    end
    local now = os.clock()
    if now - (lastPurchase[player] or 0) < COOLDOWN then
        return
    end
    local data = Data[player]
    if not data or data.coins() < price then
        return
    end

    -- 3. act (writes save + replicate to this player)
    lastPurchase[player] = now
    data.coins(function(coins)
        return coins - price
    end)
    data.inventory.Insert(itemId)
end

local function start()
    remotes.buyItem.OnServerEvent:Connect(onBuyItem)
end

local function removePlayer(player: Player)
    lastPurchase[player] = nil
end

return {
    start = start,
    removePlayer = removePlayer,
}

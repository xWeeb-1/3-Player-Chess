-- Server-authoritative, non-persistent game state as Charm signals.
-- (Persistent player data lives in DataServiceTyped, not here.)
--
-- Example:
--   local Charm = require("@game/ReplicatedStorage/Packages/Charm")
--   local getRound, setRound = Charm.signal({ state = "lobby", endsAt = 0 } :: types.Round)

local chessStore = require("./chessStore")

-- Sync key -> getter for one player. Keys must match the client's appStore.syncSetters.
-- Shared state uses a fixed key; per-player state needs a unique key (`thing/{player.UserId}`).
local function syncGetters(player: Player): { [string]: (() -> any) | {} }
    return {
        -- round = getRound,

        -- chess
        [`chess/{player.UserId}`] = chessStore.getLobbyView(player),
    }
end

return {
    syncGetters = syncGetters,
}

-- Client mirror of server game state (Charm), written only by CharmSync.
-- Read it inside Vide through VideCharm's useSignalState(getter).
--
-- Example:
--   local Charm = require("@game/ReplicatedStorage/Packages/Charm")
--   local getRound, setRound = Charm.signal(nil :: types.Round?)
--   local isPlaying = Charm.computed(function()
--       local round = getRound()
--       return round ~= nil and round.state == "playing"
--   end)

-- Sync key -> setter. Keys must match the server's gameStore.syncGetters exactly.
local syncSetters: { [string]: ((any) -> any) | {} } = {
    -- round = setRound,
}

return {
    syncSetters = syncSetters,
}

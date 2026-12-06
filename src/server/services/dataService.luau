-- Loads player profiles (DataServiceTyped) and hosts profile migrations.
-- Read/write player data elsewhere with Data[player].field() / Data[player].field(value).
local Data = require("@game/ReplicatedStorage/Shared/data").server

local function start()
    -- Runs after a profile loads, before it replicates. `data` is the raw table.
    -- Put renamed/removed-field migrations here; keep them idempotent and permanent.
    function Data.Service:onPlayerInit(_player, _data)
        print("Loaded", _player, "data: ", _data)
    end
end

return {
    start = start,
}

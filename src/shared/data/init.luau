-- Persistent player data (DataServiceTyped over ProfileStore).
-- Server: require(...).server -> Data[player].field()   Client: require(...).client -> Data.field()
local DataServiceTyped = require("@game/ReplicatedStorage/Packages/DataServiceTyped")
local template = require("@self/template")

export type Profile = typeof(template)

return DataServiceTyped({
    template = template,
    profileStoreIndex = "devVersion0", -- "production" when published; bump dev only if dev data breaks
    useMock = true, -- remove when published
})

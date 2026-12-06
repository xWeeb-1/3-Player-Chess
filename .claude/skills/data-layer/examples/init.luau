-- src/shared/data/init.luau
-- Server: require(...).server   Client: require(...).client
local DataServiceTyped = require("@game/ReplicatedStorage/Packages/DataServiceTyped")
local template = require("@self/template")

export type Profile = typeof(template)

return DataServiceTyped({
    template = template,
    profileStoreIndex = "devVersion0", -- "production" when published; bump dev only if dev data breaks
    useMock = true, -- remove when published
})

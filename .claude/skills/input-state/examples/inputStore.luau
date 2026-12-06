-- src/client/stores/inputStore.luau
-- Raw input state only. Written by Inputs.luau action callbacks, read reactively elsewhere.
local Vide = require("@game/ReplicatedStorage/Packages/Vide")

local mousePos = Vide.source(Vector2.zero)
local sprint = Vide.source(false)
local throttle = Vide.source(0) -- Direction1D: -1..1

return {
    mousePos = mousePos,
    sprint = sprint,
    throttle = throttle,
}

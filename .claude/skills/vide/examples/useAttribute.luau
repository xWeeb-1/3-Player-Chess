-- src/shared/hooks/useAttribute.luau
-- Reactive view of an Instance attribute. Must be called inside a Vide scope.
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local useEventListener = require("./useEventListener")

local function useAttribute<T>(instance: Instance, name: string, default: T): () -> T
    local value = Vide.source((instance:GetAttribute(name) :: T?) or default)

    useEventListener(instance:GetAttributeChangedSignal(name), function()
        value((instance:GetAttribute(name) :: T?) or default)
    end)

    return value
end

return useAttribute

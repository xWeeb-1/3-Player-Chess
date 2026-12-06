-- src/shared/hooks/useData.luau (ships with the template)
-- Turns a DataServiceTyped client value into a Vide source. Call inside a Vide scope.
--   local coins = useData(Data.coins)
local Vide = require("@game/ReplicatedStorage/Packages/Vide")

-- Structural mirror of DataServiceTyped's ValueBase<T>; its exported Value<T> is a type
-- function that can't reduce while T is still generic.
type DataValue<T> = ((...any) -> T) & {
    Changed: ((T, T, string?) -> ()) -> () -> (),
}

local function useData<T>(value: DataValue<T>): () -> T
    local state = Vide.source(value())

    Vide.cleanup(value.Changed(function(newValue: T)
        state(newValue)
    end))

    return state
end

return useData

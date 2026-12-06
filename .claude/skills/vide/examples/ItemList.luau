-- src/client/components/ItemList.luau
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local images = require("@game/ReplicatedStorage/Shared/assets/images")
local px = require("../utils/px")

local create = Vide.create
local indexes = Vide.indexes
local show = Vide.show

type Item = { name: string, count: number }

type Props = {
    items: () -> { Item },
    position: UDim2 | () -> UDim2,
}

local function ItemList(props: Props)
    local isEmpty = function()
        return #props.items() == 0
    end

    return create "ImageLabel" {
        Name = "ItemList",
        Image = images.displayBox,
        BackgroundTransparency = 1,
        Position = props.position,
        Size = px.offset(320, 400),

        create "UIListLayout" {
            Padding = px.udim(0, 6),
        },

        show(isEmpty, function()
            return create "TextLabel" {
                Text = "Empty",
                TextSize = px(24),
                BackgroundTransparency = 1,
                Size = px.udim2(1, 0, 0, 32),
            }
        end),

        -- one row per index; `item` is a getter, so rows update in place
        indexes(props.items, function(item, index)
            return create "TextLabel" {
                LayoutOrder = index,
                Text = function()
                    return `{item().name} x{item().count}`
                end,
                TextSize = px(24),
                BackgroundTransparency = 1,
                Size = px.udim2(1, 0, 0, 32),
            }
        end),
    }
end

return ItemList

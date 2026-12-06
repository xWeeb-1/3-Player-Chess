-- src/client/components/Toggle.luau
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local px = require("../utils/px")

local create = Vide.create
local spring = Vide.spring

type Props = {
    text: string,
    position: UDim2 | () -> UDim2,
    value: Vide.Source<boolean>, -- two-way: parent owns the state, Toggle flips it
    onChanged: ((boolean) -> ())?,
}

type Visual = "idle" | "hover" | "pressed"

local ACCENT: { [Visual]: Color3 } = {
    idle = Color3.fromHex("#47361e"),
    hover = Color3.fromHex("#fbfb9b"),
    pressed = Color3.fromHex("#f0f000"),
}

local function Toggle(props: Props)
    local hovering = Vide.source(false)
    local holding = Vide.source(false)

    -- one derived visual state drives every animated property
    local visual = Vide.derive(function(): Visual
        return if holding()
            then "pressed"
            elseif hovering() or props.value() then "hover"
            else "idle"
    end)

    local accent = spring(function()
        return ACCENT[visual()]
    end, 0.1, 1)

    return create "TextButton" {
        Name = "Toggle",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = props.position,
        Size = spring(function()
            return if visual() == "pressed" then px.offset(198, 57)() else px.offset(188, 47)()
        end, 0.2, 0.5),
        Text = props.text,
        TextSize = px(28),
        TextColor3 = accent,

        create "UIStroke" {
            Thickness = px.scale(4),
            Color = accent,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        },

        MouseEnter = function()
            hovering(true)
        end,
        MouseLeave = function()
            hovering(false)
            holding(false)
        end,
        MouseButton1Down = function()
            holding(true)
        end,
        MouseButton1Up = function()
            holding(false)
        end,
        Activated = function()
            local nextValue = not props.value()
            props.value(nextValue)
            if props.onChanged then
                props.onChanged(nextValue)
            end
        end,
    }
end

return Toggle

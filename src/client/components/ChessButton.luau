-- Text button used across the chess screens.
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local chessUi = require("../utils/chessUi")
local colors = require("@game/ReplicatedStorage/Shared/utils/colors")
local px = require("../utils/px")

local create = Vide.create
local derive = Vide.derive
local source = Vide.source
local spring = Vide.spring

local COLORS = chessUi.COLORS

type Props = {
    text: string | () -> string,
    size: UDim2 | () -> UDim2,
    position: (UDim2 | () -> UDim2)?,
    anchorPoint: Vector2?,
    layoutOrder: number?,
    primary: boolean?, -- accent coloured call to action
    onActivated: () -> (),
}

type Visual = "idle" | "hover" | "pressed"

local function ChessButton(props: Props)
    local hovering = source(false)
    local holding = source(false)

    local visual = derive(function(): Visual
        return if holding() then "pressed" elseif hovering() then "hover" else "idle"
    end)

    local base = if props.primary then COLORS.accent else COLORS.panelLight
    local background = spring(function()
        local state = visual()
        return if state == "pressed"
            then colors.darken(base, 0.15)
            elseif state == "hover" then colors.lighten(base, 0.12)
            else base
    end, 0.1, 1)

    return create "TextButton" {
        Name = "ChessButton",
        AutoButtonColor = false,
        AnchorPoint = props.anchorPoint,
        Position = props.position,
        Size = props.size,
        LayoutOrder = props.layoutOrder,
        BackgroundColor3 = background,
        Text = props.text,
        FontFace = chessUi.FONT_BOLD,
        TextSize = px(26),
        TextColor3 = if props.primary then COLORS.backdrop else COLORS.text,

        create "UICorner" {
            CornerRadius = px.udim(0, 10),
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
            props.onActivated()
        end,
    }
end

return ChessButton

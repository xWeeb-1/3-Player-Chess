-- One seat toggle in the lobby's seat picker: seat number, the colour it opens with, and
-- whether it is free, picked, held by this player in the queue, or taken by someone else.
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local chessMatch = require("@game/ReplicatedStorage/Shared/chess/match")
local chessUi = require("../utils/chessUi")
local colors = require("@game/ReplicatedStorage/Shared/utils/colors")
local px = require("../utils/px")
local types = require("@game/ReplicatedStorage/Shared/types")

local create = Vide.create
local derive = Vide.derive
local source = Vide.source
local spring = Vide.spring

local COLORS = chessUi.COLORS

-- "chosen" covers both a pick before queueing and a seat held in the queue
type Look = "open" | "chosen" | "taken"
type Visual = "idle" | "hover" | "pressed"

type Props = {
    seat: types.ChessSeat,
    state: () -> types.ChessSeatState,
    picked: () -> boolean,
    layoutOrder: number?,
    onActivated: () -> (),
}

local function ChessSeatButton(props: Props)
    local hovering = source(false)
    local holding = source(false)

    local look = derive(function(): Look
        local state = props.state()
        if state == "taken" then
            return "taken"
        end
        return if state == "mine" or props.picked() then "chosen" else "open"
    end)

    local visual = derive(function(): Visual
        if look() == "taken" then
            return "idle"
        end
        return if holding() then "pressed" elseif hovering() then "hover" else "idle"
    end)

    local background = spring(function()
        local current = look()
        local base = if current == "chosen"
            then COLORS.accent
            elseif current == "taken" then COLORS.panel
            else COLORS.panelLight
        local state = visual()
        return if state == "pressed"
            then colors.darken(base, 0.15)
            elseif state == "hover" then colors.lighten(base, 0.12)
            else base
    end, 0.1, 1)

    local textColor = function()
        local current = look()
        return if current == "chosen"
            then COLORS.backdrop
            elseif current == "taken" then COLORS.textMuted
            else COLORS.text
    end

    -- the colour this seat plays on its first move (seat 1 white, 2 black, 3 white)
    local firstColor = chessUi.colorName(chessMatch.colorForPly(props.seat))

    return create "TextButton" {
        Name = `Seat{props.seat}`,
        AutoButtonColor = false,
        LayoutOrder = props.layoutOrder,
        Size = px.offset(96, 72),
        BackgroundColor3 = background,
        Text = "",

        create "UICorner" {
            CornerRadius = px.udim(0, 10),
        },

        create "TextLabel" {
            Name = "SeatName",
            Position = px.offset(0, 10),
            Size = px.udim2(1, 0, 0, 28),
            BackgroundTransparency = 1,
            Text = `Seat {props.seat}`,
            FontFace = chessUi.FONT_BOLD,
            TextSize = px(24),
            TextColor3 = textColor,
        },

        create "TextLabel" {
            Name = "Detail",
            Position = px.offset(0, 40),
            Size = px.udim2(1, 0, 0, 20),
            BackgroundTransparency = 1,
            Text = function()
                local state = props.state()
                return if state == "taken"
                    then "Taken"
                    elseif state == "mine" then "You"
                    else firstColor
            end,
            FontFace = chessUi.FONT,
            TextSize = px(17),
            TextColor3 = textColor,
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

return ChessSeatButton

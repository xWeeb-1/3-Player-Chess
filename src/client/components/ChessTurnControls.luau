-- The move timer and the resign button under the players list. Resign asks for a second
-- click within a few seconds so a stray click can't knock you out. Once you are out and the
-- others play on, the button leaves the match and queues you for a new one instead.
-- The server runs the real clock; the countdown here only shows it.
local Players = game:GetService("Players")

local ChessButton = require("./ChessButton")
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local chessUi = require("../utils/chessUi")
local px = require("../utils/px")
local remotes = require("@game/ReplicatedStorage/Shared/remotes")
local types = require("@game/ReplicatedStorage/Shared/types")
local usePolled = require("@game/ReplicatedStorage/Shared/hooks/usePolled")

local create = Vide.create
local derive = Vide.derive
local source = Vide.source

local COLORS = chessUi.COLORS
local CONFIRM_SECONDS = 3
local LOW_TIME_SECONDS = 10

type Props = {
    view: () -> types.ChessMatchView,
    layoutOrder: number?,
}

local function ChessTurnControls(props: Props)
    local now = usePolled(function()
        return workspace:GetServerTimeNow()
    end)

    local secondsLeft = derive(function(): number?
        local endsAt = props.view().turnEndsAt
        if not endsAt then
            return nil
        end
        return math.max(0, math.ceil(endsAt - now()))
    end)

    -- whether this client still holds a seat that is playing
    local stillPlaying = derive(function()
        local view = props.view()
        for seat, userId in view.seats do
            if userId == Players.LocalPlayer.UserId and view.seatStates[seat] == "playing" then
                return true
            end
        end
        return false
    end)

    -- when the first resign click happened; a second click before CONFIRM_SECONDS resigns
    local confirmingSince = source(nil :: number?)
    local confirming = derive(function()
        local since = confirmingSince()
        return since ~= nil and now() - since < CONFIRM_SECONDS
    end)

    local buttonText = function(): string
        if not stillPlaying() then
            return "Leave and find a match"
        end
        return if confirming() then "Click again to resign" else "Resign"
    end

    local function onActivated()
        if not stillPlaying() then
            remotes.joinChessQueue:FireServer({}) -- first free seat; also leaves this match
        elseif confirming() then
            confirmingSince(nil)
            remotes.resignChess:FireServer()
        else
            confirmingSince(now())
        end
    end

    return create "Frame" {
        Name = "ChessTurnControls",
        LayoutOrder = props.layoutOrder,
        Size = px.udim2(1, 0, 0, 104),
        BackgroundTransparency = 1,
        Visible = function()
            return props.view().result == nil
        end,

        create "UIListLayout" {
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = px.udim(0, 12),
        },

        create "TextLabel" {
            Name = "Timer",
            LayoutOrder = 1,
            Size = px.udim2(1, 0, 0, 36),
            BackgroundTransparency = 1,
            Text = function()
                local left = secondsLeft()
                if not left then
                    return ""
                end
                local mover = props.view().seats[props.view().turnSeat]
                local who = if chessUi.isLocalPlayer(mover)
                    then "Your time"
                    else `{chessUi.playerName(mover)}'s time`
                return `{who}: {chessUi.formatSeconds(left)}`
            end,
            TextTruncate = Enum.TextTruncate.AtEnd,
            FontFace = chessUi.FONT_BOLD,
            TextSize = px(26),
            TextColor3 = function()
                local left = secondsLeft()
                return if left and left <= LOW_TIME_SECONDS then COLORS.check else COLORS.text
            end,
            TextXAlignment = Enum.TextXAlignment.Left,
        },

        ChessButton {
            layoutOrder = 2,
            size = px.udim2(1, 0, 0, 56),
            text = buttonText,
            onActivated = onActivated,
        },
    }
end

return ChessTurnControls

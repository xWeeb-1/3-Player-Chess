-- Shown when the player has no match: pick seats and join the queue, or cancel while waiting.
-- With no seat picked, Find match takes any free seat. Several seats can be picked only when
-- the server allows it (synced as `multiSeat`: Studio, or config.chess.multiSeatOutsideStudio).
-- The client never decides this itself, so it can't offer a join the server would drop.
local ChessButton = require("./ChessButton")
local ChessSeatButton = require("./ChessSeatButton")
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local chessMatch = require("@game/ReplicatedStorage/Shared/chess/match")
local chessUi = require("../utils/chessUi")
local px = require("../utils/px")
local remotes = require("@game/ReplicatedStorage/Shared/remotes")
local types = require("@game/ReplicatedStorage/Shared/types")

local create = Vide.create
local source = Vide.source

local COLORS = chessUi.COLORS

type Props = {
    queued: () -> boolean,
    seats: () -> { types.ChessSeatState },
    multiSeat: () -> boolean,
}

local function listSeats(seats: { number }): string
    local names = {}
    for _, seat in seats do
        table.insert(names, tostring(seat))
    end
    return table.concat(names, " and ")
end

local function ChessLobby(props: Props)
    local picked = source({} :: { [number]: boolean })

    -- picks that are still free, in seat order
    local function openPicks(): { number }
        local seats = props.seats()
        local list = {}
        for seat = 1, chessMatch.SEATS do
            if picked()[seat] and seats[seat] == "open" then
                table.insert(list, seat)
            end
        end
        return list
    end

    local function mySeats(): { number }
        local list = {}
        for seat, state in props.seats() do
            if state == "mine" then
                table.insert(list, seat)
            end
        end
        return list
    end

    local function toggle(seat: number)
        if props.queued() or props.seats()[seat] ~= "open" then
            return
        end
        local isPicked = picked()[seat] == true
        local nextPicks = if props.multiSeat() then table.clone(picked()) else {}
        nextPicks[seat] = if isPicked then nil else true
        picked(nextPicks)
    end

    local seatButtons = {}
    for seat = 1, chessMatch.SEATS do
        seatButtons[seat] = ChessSeatButton {
            seat = seat,
            layoutOrder = seat,
            state = function()
                return props.seats()[seat] or "open"
            end,
            picked = function()
                return picked()[seat] == true
            end,
            onActivated = function()
                toggle(seat)
            end,
        }
    end

    return create "Frame" {
        Name = "ChessLobby",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = px.offset(640, 360),
        BackgroundColor3 = COLORS.panel,

        create "UICorner" {
            CornerRadius = px.udim(0, 16),
        },
        create "UIPadding" {
            PaddingTop = px.udim(0, 32),
            PaddingBottom = px.udim(0, 32),
            PaddingLeft = px.udim(0, 40),
            PaddingRight = px.udim(0, 40),
        },
        create "UIListLayout" {
            SortOrder = Enum.SortOrder.LayoutOrder,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            Padding = px.udim(0, 16),
        },

        create "TextLabel" {
            Name = "Title",
            LayoutOrder = 1,
            Size = px.udim2(1, 0, 0, 48),
            BackgroundTransparency = 1,
            Text = "Three Player Chess",
            FontFace = chessUi.FONT_BOLD,
            TextSize = px(40),
            TextColor3 = COLORS.text,
        },

        create "TextLabel" {
            Name = "Info",
            LayoutOrder = 2,
            Size = px.udim2(1, 0, 0, 110),
            BackgroundTransparency = 1,
            Text = function()
                if props.queued() then
                    local seats = mySeats()
                    local noun = if #seats > 1 then "seats" else "seat"
                    return `Waiting in {noun} {listSeats(seats)}. The match starts when all three seats are filled.`
                end
                local pick = if props.multiSeat()
                    then "Pick one or more seats (testing), or none for any free seat."
                    else "Pick a seat, or none for any free seat."
                return `Three players share one board and take turns. Colours alternate, so you play both white and black. Whoever delivers checkmate wins. {pick}`
            end,
            TextWrapped = true,
            FontFace = chessUi.FONT,
            TextSize = px(22),
            TextColor3 = COLORS.textMuted,
        },

        create "Frame" {
            Name = "Controls",
            LayoutOrder = 3,
            Size = px.udim2(1, 0, 0, 72),
            BackgroundTransparency = 1,

            create "UIListLayout" {
                FillDirection = Enum.FillDirection.Horizontal,
                SortOrder = Enum.SortOrder.LayoutOrder,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = px.udim(0, 10),
            },

            seatButtons,

            ChessButton {
                layoutOrder = chessMatch.SEATS + 1,
                size = px.offset(220, 72),
                primary = true,
                text = function()
                    return if props.queued() then "Cancel" else "Find match"
                end,
                onActivated = function()
                    if props.queued() then
                        remotes.leaveChessQueue:FireServer()
                    else
                        remotes.joinChessQueue:FireServer(openPicks())
                    end
                end,
            },
        },
    }
end

return ChessLobby

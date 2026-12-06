-- The three seats: who sits there, whose turn it is and which colour each plays next, or
-- how a knocked out seat left the match.
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local chessMatch = require("@game/ReplicatedStorage/Shared/chess/match")
local chessUi = require("../utils/chessUi")
local px = require("../utils/px")
local rules = require("@game/ReplicatedStorage/Shared/chess/rules")
local types = require("@game/ReplicatedStorage/Shared/types")

local create = Vide.create
local derive = Vide.derive
local spring = Vide.spring

local COLORS = chessUi.COLORS

type Props = {
    view: () -> types.ChessMatchView,
    layoutOrder: number?,
}

local function ChessPlayers(props: Props)
    -- the colour to move, read from the synced position
    local turn = derive(function(): types.ChessColor
        local position = rules.fromFen(props.view().fen)
        return if position then position.turn else "white"
    end)

    local rows = {}
    for seat = 1, chessMatch.SEATS do
        local userId = function()
            return props.view().seats[seat]
        end
        local isTurn = function()
            local view = props.view()
            return view.result == nil and view.turnSeat == seat
        end
        local status = function(): types.ChessSeatStatus
            return props.view().seatStates[seat] or "playing"
        end
        -- a knocked out seat keeps showing the colour it would have played
        local nextColor = function(): types.ChessColor
            local view = props.view()
            return chessMatch.nextColorForSeat(turn(), view.turnSeat, view.seatStates, seat)
                or chessMatch.colorForPly(chessMatch.nextPlyForSeat(view.ply, seat))
        end

        rows[seat] = create "Frame" {
            Name = `Seat{seat}`,
            LayoutOrder = seat,
            Size = px.udim2(1, 0, 0, 72),
            BackgroundColor3 = spring(function()
                return if isTurn() then COLORS.panelLight else COLORS.panel
            end, 0.2, 1),

            create "UICorner" {
                CornerRadius = px.udim(0, 10),
            },
            create "UIStroke" {
                Thickness = px.scale(2),
                Color = COLORS.accent,
                Transparency = function()
                    return if isTurn() then 0 else 1
                end,
            },

            -- a king in the colour this seat plays next
            create "TextLabel" {
                Name = "Color",
                Position = px.offset(10, 0),
                Size = px.udim2(0, 52, 1, 0),
                BackgroundTransparency = 1,
                Text = chessUi.GLYPHS.king,
                TextSize = px(46),
                TextColor3 = function()
                    return chessUi.pieceColor(nextColor())
                end,
                TextTransparency = function()
                    return if status() == "playing" then 0 else 0.7
                end,

                create "UIStroke" {
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
                    Thickness = px.scale(1.5),
                    Color = function()
                        return chessUi.pieceOutline(nextColor())
                    end,
                },
            },

            create "TextLabel" {
                Name = "PlayerName",
                Position = px.offset(72, 10),
                Size = px.udim2(1, -84, 0, 28),
                BackgroundTransparency = 1,
                Text = function()
                    local id = userId()
                    local you = if chessUi.isLocalPlayer(id) then " (you)" else ""
                    return `{chessUi.playerName(id)}{you}`
                end,
                TextTruncate = Enum.TextTruncate.AtEnd,
                FontFace = chessUi.FONT_BOLD,
                TextSize = px(24),
                TextColor3 = COLORS.text,
                TextXAlignment = Enum.TextXAlignment.Left,
            },

            create "TextLabel" {
                Name = "Detail",
                Position = px.offset(72, 38),
                Size = px.udim2(1, -84, 0, 22),
                BackgroundTransparency = 1,
                Text = function()
                    local result = props.view().result
                    if result and result.winner == seat then
                        return "Winner"
                    elseif status() ~= "playing" then
                        return chessUi.SEAT_STATUS[status()]
                    elseif isTurn() then
                        return `Moving as {chessUi.colorName(nextColor())}`
                    end
                    return `Plays {chessUi.colorName(nextColor())} next`
                end,
                FontFace = chessUi.FONT,
                TextSize = px(20),
                TextColor3 = function()
                    return if isTurn() then COLORS.accent else COLORS.textMuted
                end,
                TextXAlignment = Enum.TextXAlignment.Left,
            },
        }
    end

    return create "Frame" {
        Name = "ChessPlayers",
        LayoutOrder = props.layoutOrder,
        Size = px.udim2(1, 0, 0, 72 * chessMatch.SEATS + 10 * (chessMatch.SEATS - 1)),
        BackgroundTransparency = 1,

        create "UIListLayout" {
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = px.udim(0, 10),
        },

        rows,
    }
end

return ChessPlayers

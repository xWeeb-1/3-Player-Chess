-- A seated player's match: the board on the left, status and players on the right.
-- On your turn, click one of your pieces to see its legal moves, then a highlighted square
-- to send the move. The server checks every move again; the client only asks.
local Players = game:GetService("Players")

local ChessBoard = require("./ChessBoard")
local ChessPlayers = require("./ChessPlayers")
local ChessPromotion = require("./ChessPromotion")
local ChessResult = require("./ChessResult")
local ChessSounds = require("./ChessSounds")
local ChessTurnControls = require("./ChessTurnControls")
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local chessUi = require("../utils/chessUi")
local px = require("../utils/px")
local remotes = require("@game/ReplicatedStorage/Shared/remotes")
local rules = require("@game/ReplicatedStorage/Shared/chess/rules")
local types = require("@game/ReplicatedStorage/Shared/types")

local create = Vide.create
local derive = Vide.derive
local show = Vide.show
local source = Vide.source

local COLORS = chessUi.COLORS
local BOARD_SIZE = 720
local PANEL_WIDTH = 380
local GAP = 28

type Cell = types.ChessCell
type Move = types.ChessMove

-- Picks are tagged with the ply they were made on, so they clear themselves once a move lands.
type Selection = { cell: Cell, ply: number }
type PendingPromotion = { from: Cell, to: Cell, ply: number }

type Props = {
    match: () -> types.ChessMatchView?,
}

local function ChessMatch(props: Props)
    -- keep the last match while this screen is being torn down
    local lastView: types.ChessMatchView? = nil
    local view = derive(function(): types.ChessMatchView
        lastView = props.match() or lastView
        return lastView :: types.ChessMatchView
    end)

    local position = derive(function(): types.ChessPosition
        return rules.fromFen(view().fen) or rules.newPosition()
    end)

    -- the seat to move, when this client holds it (a Studio tester may hold several seats)
    local myTurnSeat = derive(function(): number?
        local current = view()
        if current.result ~= nil then
            return nil
        end
        local seat = current.turnSeat
        return if current.seats[seat] == Players.LocalPlayer.UserId then seat else nil
    end)

    local isMyTurn = derive(function()
        return myTurnSeat() ~= nil
    end)

    local holdsManySeats = derive(function()
        local count = 0
        for _, userId in view().seats do
            if userId == Players.LocalPlayer.UserId then
                count += 1
            end
        end
        return count > 1
    end)

    local checkCell = derive(function(): Cell?
        local current = position()
        return if rules.isInCheck(current, current.turn)
            then rules.findKing(current, current.turn)
            else nil
    end)

    local selection = source(nil :: Selection?)
    local pending = source(nil :: PendingPromotion?)

    local selected = derive(function(): Cell?
        local picked = selection()
        return if picked and picked.ply == view().ply and isMyTurn() then picked.cell else nil
    end)

    local promotion = derive(function(): PendingPromotion?
        local picked = pending()
        return if picked and picked.ply == view().ply and isMyTurn() then picked else nil
    end)

    local movesFromSelected = derive(function(): { Move }
        local from = selected()
        if not from then
            return {}
        end
        local moves = {}
        for _, move in rules.legalMoves(position()) do
            if move.from == from then
                table.insert(moves, move)
            end
        end
        return moves
    end)

    local targets = derive(function(): { [Cell]: boolean }
        local set = {}
        for _, move in movesFromSelected() do
            set[move.to] = true
        end
        return set
    end)

    local function sendMove(from: Cell, to: Cell, promoteTo: types.ChessPieceKind?)
        remotes.playChessMove:FireServer(from, to, promoteTo)
        selection(nil)
        pending(nil)
    end

    local function onSquare(cell: Cell)
        if not isMyTurn() or promotion() then
            return
        end
        local from = selected()
        if from and targets()[cell] then
            for _, move in movesFromSelected() do
                if move.to == cell and move.promotion then
                    pending({ from = from, to = cell, ply = view().ply })
                    return
                end
            end
            sendMove(from, cell, nil)
            return
        end
        local piece = position().board[cell]
        if piece and piece.color == position().turn and from ~= cell then
            selection({ cell = cell, ply = view().ply })
        else
            selection(nil)
        end
    end

    local status = function(): string
        local current = view()
        if current.result then
            return "Match over"
        end
        local color = chessUi.colorName(position().turn)
        if isMyTurn() then
            local check = if checkCell() then " You're in check!" else ""
            local seat = if holdsManySeats() then ` (seat {myTurnSeat()})` else ""
            return `Your move as {color}{seat}.{check}`
        end
        local mover = current.seats[current.turnSeat]
        return `{chessUi.playerName(mover)} is moving as {color}.`
    end

    return create "Frame" {
        Name = "ChessMatch",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = px.offset(BOARD_SIZE + GAP + PANEL_WIDTH, BOARD_SIZE),
        BackgroundTransparency = 1,

        ChessSounds {
            view = view,
            position = position,
        },

        create "Frame" {
            Name = "BoardArea",
            Size = px.offset(BOARD_SIZE, BOARD_SIZE),
            BackgroundTransparency = 1,

            ChessBoard {
                position = position,
                ply = function()
                    return view().ply
                end,
                selected = selected,
                targets = targets,
                lastMove = function()
                    return view().lastMove
                end,
                checkCell = checkCell,
                onSquare = onSquare,
            },

            show(promotion, function()
                return ChessPromotion {
                    color = function()
                        return position().turn
                    end,
                    onPick = function(kind)
                        local picked = promotion()
                        if picked then
                            sendMove(picked.from, picked.to, kind)
                        end
                    end,
                    onCancel = function()
                        pending(nil)
                    end,
                }
            end),

            show(function()
                return view().result ~= nil
            end, function()
                return ChessResult {
                    view = view,
                }
            end),
        },

        create "Frame" {
            Name = "SidePanel",
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.fromScale(1, 0),
            Size = px.udim2(0, PANEL_WIDTH, 1, 0),
            BackgroundColor3 = COLORS.panel,

            create "UICorner" {
                CornerRadius = px.udim(0, 16),
            },
            create "UIPadding" {
                PaddingTop = px.udim(0, 24),
                PaddingBottom = px.udim(0, 24),
                PaddingLeft = px.udim(0, 20),
                PaddingRight = px.udim(0, 20),
            },
            create "UIListLayout" {
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = px.udim(0, 16),
            },

            create "TextLabel" {
                Name = "Status",
                LayoutOrder = 1,
                Size = px.udim2(1, 0, 0, 64),
                BackgroundTransparency = 1,
                Text = status,
                TextWrapped = true,
                FontFace = chessUi.FONT_BOLD,
                TextSize = px(26),
                TextColor3 = function()
                    return if isMyTurn() then COLORS.accent else COLORS.text
                end,
                TextXAlignment = Enum.TextXAlignment.Left,
            },

            ChessPlayers {
                layoutOrder = 2,
                view = view,
            },

            ChessTurnControls {
                layoutOrder = 3,
                view = view,
            },

            create "TextLabel" {
                Name = "Hint",
                LayoutOrder = 4,
                Size = px.udim2(1, 0, 0, 80),
                BackgroundTransparency = 1,
                Text = "Click one of your pieces to see where it can go, then click a highlighted square. White is always at the bottom.",
                TextWrapped = true,
                FontFace = chessUi.FONT,
                TextSize = px(18),
                TextColor3 = COLORS.textMuted,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Top,
            },
        },
    }
end

return ChessMatch

-- The 8x8 board, always seen from white's side (rank 1 at the bottom) for every player.
-- It never turns, so all three players see the same board.
-- When a move lands, the moved piece (and the rook, when castling) slides to its new square.
local ChessSlide = require("./ChessSlide")
local ChessSquare = require("./ChessSquare")
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local chessUi = require("../utils/chessUi")
local px = require("../utils/px")
local rules = require("@game/ReplicatedStorage/Shared/chess/rules")
local types = require("@game/ReplicatedStorage/Shared/types")

local create = Vide.create
local derive = Vide.derive
local effect = Vide.effect
local source = Vide.source
local untrack = Vide.untrack
local values = Vide.values

-- spring period of a slide; the slide is removed (and the square shows the piece) a bit later
local SLIDE_PERIOD = 0.18
local SLIDE_HOLD = SLIDE_PERIOD * 1.4

type Cell = types.ChessCell

type Slide = { piece: types.ChessPiece, from: Cell, to: Cell }

type Props = {
    position: () -> types.ChessPosition,
    ply: () -> number, -- moves played so far; a rise means a new move to animate
    selected: () -> Cell?,
    targets: () -> { [Cell]: boolean },
    lastMove: () -> types.ChessMove?,
    checkCell: () -> Cell?, -- king of the side to move, when it is in check
    onSquare: (Cell) -> (),
}

-- The pieces that moved in `move`, read from the position after it.
-- The king's two-square step is a castle, so its rook slides too.
local function slidesFor(position: types.ChessPosition, move: types.ChessMove): { Slide }
    local piece = position.board[move.to]
    if not piece then
        return {}
    end
    local slides: { Slide } = { { piece = piece, from = move.from, to = move.to } }

    local step = rules.fileOf(move.to) - rules.fileOf(move.from)
    if piece.kind == "king" and math.abs(step) == 2 then
        local rank = rules.rankOf(move.to)
        local rookFrom = rules.cellOf(if step > 0 then 8 else 1, rank)
        local rookTo = rules.cellOf(rules.fileOf(move.to) - math.sign(step), rank)
        local rook = position.board[rookTo]
        if rook then
            table.insert(slides, { piece = rook, from = rookFrom, to = rookTo })
        end
    end
    return slides
end

local function ChessBoard(props: Props)
    local slides = source({} :: { Slide })

    -- Start a slide whenever the ply goes up; the first ply seen (joining mid-match) is skipped.
    -- Tracks the position, which is rebuilt on every match update; ply and move come from that
    -- same update, read untracked.
    local seenPly: number? = nil
    effect(function()
        local position = props.position()
        untrack(function()
            local ply = props.ply()
            local move = props.lastMove()
            if seenPly and ply > seenPly and move then
                local started = slidesFor(position, move)
                slides(started)
                task.delay(SLIDE_HOLD, function()
                    if slides() == started then
                        slides({})
                    end
                end)
            end
            seenPly = ply
        end)
    end)

    -- destination squares hide their piece while it is still on its way
    local arriving = derive(function(): { [Cell]: boolean }
        local set = {}
        for _, slide in slides() do
            set[slide.to] = true
        end
        return set
    end)

    local squares = {}
    for slot = 1, 64 do
        -- slot 1 is the top-left square on screen
        local row = (slot - 1) // 8
        local column = (slot - 1) % 8

        local cell: Cell = rules.cellOf(column + 1, 8 - row)

        squares[slot] = ChessSquare {
            cell = function()
                return cell
            end,
            position = UDim2.fromScale(column / 8, row / 8),
            size = UDim2.fromScale(1 / 8, 1 / 8),
            showFile = row == 7,
            showRank = column == 0,
            piece = function()
                return if arriving()[cell] then nil else props.position().board[cell]
            end,
            target = function()
                return props.targets()[cell] == true
            end,
            mark = function(): ChessSquare.Mark
                local lastMove = props.lastMove()
                if props.selected() == cell then
                    return "selected"
                elseif props.checkCell() == cell then
                    return "check"
                elseif lastMove and (lastMove.from == cell or lastMove.to == cell) then
                    return "lastMove"
                end
                return "none"
            end,
            onActivated = function()
                props.onSquare(cell)
            end,
        }
    end

    return create "Frame" {
        Name = "ChessBoard",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = chessUi.COLORS.darkSquare,
        ClipsDescendants = true,

        create "UIStroke" {
            Thickness = px.scale(4),
            Color = chessUi.COLORS.panelLight,
        },

        squares,

        values(slides, function(slide)
            return ChessSlide {
                piece = slide.piece,
                from = slide.from,
                to = slide.to,
                period = SLIDE_PERIOD,
            }
        end),
    }
end

return ChessBoard

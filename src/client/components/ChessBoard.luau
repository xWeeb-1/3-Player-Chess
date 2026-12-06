-- The 8x8 board, turned so `orientation`'s pieces sit at the bottom.
-- The 64 squares are created once; each one's cell follows the orientation.
local ChessSquare = require("./ChessSquare")
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local chessUi = require("../utils/chessUi")
local px = require("../utils/px")
local rules = require("@game/ReplicatedStorage/Shared/chess/rules")
local types = require("@game/ReplicatedStorage/Shared/types")

local create = Vide.create
local derive = Vide.derive

type Cell = types.ChessCell

type Props = {
    position: () -> types.ChessPosition,
    orientation: () -> types.ChessColor,
    selected: () -> Cell?,
    targets: () -> { [Cell]: boolean },
    lastMove: () -> types.ChessMove?,
    checkCell: () -> Cell?, -- king of the side to move, when it is in check
    onSquare: (Cell) -> (),
}

local function ChessBoard(props: Props)
    local squares = {}
    for slot = 1, 64 do
        -- slot 1 is the top-left square on screen
        local row = (slot - 1) // 8
        local column = (slot - 1) % 8

        local cell = derive(function(): Cell
            return if props.orientation() == "white"
                then rules.cellOf(column + 1, 8 - row)
                else rules.cellOf(8 - column, row + 1)
        end)

        squares[slot] = ChessSquare {
            cell = cell,
            position = UDim2.fromScale(column / 8, row / 8),
            size = UDim2.fromScale(1 / 8, 1 / 8),
            showFile = row == 7,
            showRank = column == 0,
            piece = function()
                return props.position().board[cell()]
            end,
            target = function()
                return props.targets()[cell()] == true
            end,
            mark = function(): ChessSquare.Mark
                local here = cell()
                local lastMove = props.lastMove()
                if props.selected() == here then
                    return "selected"
                elseif props.checkCell() == here then
                    return "check"
                elseif lastMove and (lastMove.from == here or lastMove.to == here) then
                    return "lastMove"
                end
                return "none"
            end,
            onActivated = function()
                props.onSquare(cell())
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
    }
end

return ChessBoard

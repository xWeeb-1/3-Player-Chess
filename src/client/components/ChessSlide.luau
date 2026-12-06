-- A piece gliding over the board from one square to another after a move lands.
-- ChessBoard hides the piece on the destination square until the slide is removed.
local ChessPiece = require("./ChessPiece")
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local rules = require("@game/ReplicatedStorage/Shared/chess/rules")
local types = require("@game/ReplicatedStorage/Shared/types")

local create = Vide.create
local source = Vide.source
local spring = Vide.spring

type Props = {
    piece: types.ChessPiece,
    from: types.ChessCell,
    to: types.ChessCell,
    period: number, -- spring period in seconds
}

-- top-left corner of a square, board always seen from white's side
local function cellPosition(cell: types.ChessCell): UDim2
    return UDim2.fromScale((rules.fileOf(cell) - 1) / 8, (8 - rules.rankOf(cell)) / 8)
end

local function ChessSlide(props: Props)
    -- a spring starts at its first target (the old square); flipping this sends it on
    local arrived = source(false)
    local position = spring(function()
        return cellPosition(if arrived() then props.to else props.from)
    end, props.period, 1)
    task.defer(function()
        arrived(true)
    end)

    return create "Frame" {
        Name = "Slide",
        Position = position,
        Size = UDim2.fromScale(1 / 8, 1 / 8),
        BackgroundTransparency = 1,
        ZIndex = 5,

        ChessPiece {
            piece = function()
                return props.piece
            end,
            glyphSize = 66,
            zIndex = 5,
        },
    }
end

return ChessSlide

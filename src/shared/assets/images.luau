-- Image asset ids. Source art lives in /assets (not synced).
-- Ids are uploaded and filled in by a person, never invented:
--   buttonBg = "rbxassetid://<id>",
local images: { [string]: string } = {
    -- chess: one image per piece, named chess<Color><Kind> (art in assets/chess/pieces).
    -- A piece without an id is drawn as its Unicode glyph.
    chessWhiteKing = "rbxassetid://122088865271419",
    chessWhiteQueen = "rbxassetid://113691751786808",
    chessWhiteRook = "rbxassetid://83132137265724",
    chessWhiteBishop = "rbxassetid://104809024773826",
    chessWhiteKnight = "rbxassetid://71012755072988",
    chessWhitePawn = "rbxassetid://116563005660993",
    chessBlackKing = "rbxassetid://109323520154865",
    chessBlackQueen = "rbxassetid://103722233737682",
    chessBlackRook = "rbxassetid://140534864565517",
    chessBlackBishop = "rbxassetid://80002103324286",
    chessBlackKnight = "rbxassetid://121780486284262",
    chessBlackPawn = "rbxassetid://97337815620184",
}

return images

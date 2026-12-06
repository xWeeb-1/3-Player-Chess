-- Sound asset ids. Ids are uploaded and filled in by a person, never invented:
--   click = { asset = "rbxassetid://<id>", volume = 0.5 },
type Sound = {
    asset: string,
    volume: number,
}

local sounds: { [string]: Sound } = {
    -- chess: played by ChessSounds (files in assets/chess/sounds). A sound without an id is
    -- skipped.
    chessMove = { asset = "rbxassetid://93953763210664", volume = 0.6 },
    chessCapture = { asset = "rbxassetid://138638967780727", volume = 0.7 },
    chessCheck = { asset = "rbxassetid://95168634443447", volume = 0.6 },
    chessGameOver = { asset = "rbxassetid://113824228295802", volume = 0.7 },
}

return sounds

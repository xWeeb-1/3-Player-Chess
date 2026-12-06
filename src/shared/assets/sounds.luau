-- Sound asset ids. Ids are uploaded and filled in by a person, never invented:
--   click = { asset = "rbxassetid://<id>", volume = 0.5 },
type Sound = {
    asset: string,
    volume: number,
}

local sounds: { [string]: Sound } = {}

return sounds

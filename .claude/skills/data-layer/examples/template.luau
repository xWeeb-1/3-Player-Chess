-- src/shared/data/template.luau
-- Default profile. Every persisted field needs a default; JSON-safe values only.
return {
    coins = 0,
    inventory = {} :: { string },
    settings = {
        musicVolume = 0.5,
    },
}

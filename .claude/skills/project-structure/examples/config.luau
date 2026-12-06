-- src/shared/config.luau
-- Gameplay tuning numbers. Readable by the client: nothing secret here.
-- Keep each system to <= 3 values.

return {
    camera = {
        edgeZone = 0.05, -- fraction of viewport width that triggers panning
        panSpeed = 1,
    },

    fishing = {
        reelSeconds = 3,
        maxLineLength = 40,
    },
}

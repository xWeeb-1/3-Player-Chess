-- Gameplay tuning numbers, grouped per system. Readable by the client: nothing secret here.
-- Keep each system to <= 3 values.
return {
    -- chess
    chess = {
        -- One player may hold several seats (e.g. 1 and 3) in Studio for testing. Off in live
        -- servers because one person playing two seats can gang up on the third.
        multiSeatOutsideStudio = false,
    },

    -- camera = {
    --     edgeZone = 0.05,
    -- },
}

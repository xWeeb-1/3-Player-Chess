-- Gameplay tuning numbers, grouped per system. Readable by the client: nothing secret here.
-- Keep each system to <= 3 values.
return {
    -- chess
    chess = {
        -- One player may hold several seats (e.g. 1 and 3) in Studio for testing. Off in live
        -- servers because one person playing two seats can gang up on the third. A Team Test
        -- server counts as live (its IsStudio() is false): set true while team testing.
        multiSeatOutsideStudio = false,
        -- Seconds each player has for a move. Running out knocks that player out.
        moveSeconds = 60,
    },

    -- camera = {
    --     edgeZone = 0.05,
    -- },
}

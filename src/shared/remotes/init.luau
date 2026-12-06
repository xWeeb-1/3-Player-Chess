-- The ONLY place remotes are defined. Remotes are matched by creation order, so never
-- define them conditionally or anywhere else. Clients send intent; the server validates
-- every argument with remotes.assert(remote, ...) before acting.
local CharmSync = require("@game/ReplicatedStorage/Packages/CharmSync")
local gt = require("@game/ReplicatedStorage/Packages/gt")
local lib = require("@self/lib")
local types = require("@game/ReplicatedStorage/Shared/types")

-- chess
local CHESS_CELL = gt.number({ integer = true, range = "[1, 64]" })
local CHESS_PROMOTION = gt.optional(
    gt.union(gt.literal("queen"), gt.literal("rook"), gt.literal("bishop"), gt.literal("knight"))
)

return {
    assert = lib.assert,

    -- server -> client
    patch = lib.event(gt.anyTable() :: { CharmSync.SyncPayload }), -- CharmSync state patches

    -- client -> server
    ready = lib.event(), -- client registered its sync setters; start syncing
    -- buyItem = lib.event(gt.string({ bytes = "[1, 32]" })),

    -- chess (client -> server)
    joinChessQueue = lib.event(), -- queue for the next match (also leaves a finished one)
    leaveChessQueue = lib.event(),
    -- from, to, promotion (only when a pawn reaches the last rank)
    playChessMove = lib.event(
        CHESS_CELL,
        CHESS_CELL,
        (CHESS_PROMOTION :: any) :: types.ChessPieceKind?
    ),
}

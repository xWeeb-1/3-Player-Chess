-- src/shared/types.luau
-- Types that more than one feature (or both client and server) need.
-- Feature-private types stay in the feature's own module.

export type FisherStatus = "idle" | "luring" | "reeling"

export type Fisher = {
    status: FisherStatus,
    lineLength: number,
}

export type Round = {
    state: "lobby" | "playing" | "ended",
    endsAt: number,
}

export type Cleanup = () -> ()

-- A ModuleScript must return exactly one value; types-only modules return {}.
return {}

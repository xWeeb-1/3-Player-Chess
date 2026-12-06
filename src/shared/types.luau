-- Types that more than one feature (or both client and server) need.
-- Feature-private types stay in the feature's own module.

export type Cleanup = () -> ()

-- A ModuleScript must return exactly one value; types-only modules return {}.
return {}

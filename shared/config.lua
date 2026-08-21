--- NEX.dev LifeSim - server owner configuration.
--- This is the only file an owner should ever need to edit.

Config = {}

Config.Debug = false

--- 'auto' | 'qbcore' | 'qbox' | 'esx' | 'standalone'
Config.Framework = 'auto'

--- Command and keybind used to open LifeSim.
Config.Command = 'lifesim'
Config.Keybind = 'F7'

-------------------------------------------------------------------------------
-- CLOCK
-------------------------------------------------------------------------------
-- LifeSim needs one canonical clock that survives restarts and offline periods.
-- 'real'   - server wall time. Schedules behave like real life. Recommended.
-- 'ingame' - GTA world clock. Fast, resets on restart, turns schedules into a loop.
Config.Clock = {
    Source = 'real',

    --- Hours offset applied to UTC for display and for schedule times.
    --- All players share this one world clock; per-player timezones would
    --- fracture shared events.
    UtcOffsetHours = 0,

    --- 12h clock in the UI ("09:00 AM") vs 24h ("09:00").
    TwelveHour = true,
}

-------------------------------------------------------------------------------
-- LIFE ENGINE
-------------------------------------------------------------------------------
Config.Engine = {
    Enabled = true,

    --- Seconds between engine ticks. Each tick evaluates exactly one bucket.
    TickSeconds = 60,

    --- Players are hashed into buckets. Effective per-player evaluation
    --- interval is TickSeconds * Buckets (default: one pass every 5 minutes).
    Buckets = 5,

    --- Hard cap on simultaneously open (non-terminal) events per character.
    MaxActiveEvents = 3,

    --- Minimum seconds between two generated events for the same character.
    EventCooldownSeconds = 900,

    --- Seconds a player must be connected before the engine considers them.
    --- Prevents firing events at someone who just spawned in.
    MinSessionSeconds = 120,

    --- Template fatigue: a template seen recently is down-weighted so long-lived
    --- characters keep seeing fresh content.
    Fatigue = {
        WindowHours = 72,
        PenaltyPerSeen = 0.35,  -- multiplier subtracted per recent sighting
        FloorMultiplier = 0.05, -- never fully excluded
    },

    --- Drive accumulation per hour of inactivity in that area.
    DriveRates = {
        work_pressure = 4.0,
        social_pressure = 2.5,
    },

    --- Drive value at which the engine starts looking for a relieving event.
    DriveThresholds = {
        work_pressure = 45,
        social_pressure = 40,
        obligation_debt = 25,
    },

    DriveMax = 100,
}

-------------------------------------------------------------------------------
-- SCHEDULE
-------------------------------------------------------------------------------
Config.Schedule = {
    Enabled = true,

    --- Days ahead that recurring rules are materialized into occurrences.
    MaterializeDaysAhead = 2,

    --- Minutes after start time a player may still arrive and be marked ATTENDED.
    GraceMinutes = 10,

    --- Arriving after grace but before the end time is marked LATE.
    --- Missing entirely applies obligation debt and relationship tension.
    MissedObligationDebt = 12,
}

-------------------------------------------------------------------------------
-- RELATIONSHIPS
-------------------------------------------------------------------------------
Config.Relationships = {
    Enabled = true,

    --- Axis bounds. Relationship "level" is derived from these, never stored.
    Min = -100,
    Max = 100,

    --- Lazy decay applied on read, per full day since last interaction.
    --- No background job ever touches these rows.
    DecayPerDay = {
        trust = 0.4,
        familiarity = 0.1,
        affinity = 0.8,
        tension = 1.5, -- tension cools fastest
    },

    --- Decay never pushes an axis past these floors.
    DecayFloor = {
        trust = 0,
        familiarity = 0,
        affinity = 0,
        tension = 0,
    },
}

-------------------------------------------------------------------------------
-- LIFE EVENTS
-------------------------------------------------------------------------------
Config.LifeEvents = {
    Enabled = true,

    --- Radius in metres for a `goto` objective to count as reached.
    ArrivalRadius = 25.0,

    --- Seconds a player must remain inside the radius before arrival counts.
    ArrivalDwellSeconds = 3,

    --- Server-side plausibility guard. If a player position moves faster than
    --- this (m/s) between checks, arrival signals are rejected.
    MaxPlausibleSpeed = 90.0,
}

-------------------------------------------------------------------------------
-- ECONOMY
-------------------------------------------------------------------------------
-- Any script that pays money gets farmed. Payouts are OFF by default so the
-- owner opts in deliberately after reviewing the numbers.
Config.Economy = {
    PayoutsEnabled = false,

    --- Account credited by event rewards.
    DefaultAccount = 'bank',

    --- Hard ceiling on total LifeSim payout per character per rolling hour.
    MaxPayoutPerHour = 5000,

    --- Multiplier applied to a category payout after each completion inside the
    --- diminishing window. 1.0 disables diminishing returns.
    DiminishingFactor = 0.75,
    DiminishingWindowHours = 6,

    --- Log every money movement with its originating event for owner audit.
    AuditLog = true,
}

-------------------------------------------------------------------------------
-- DATABASE
-------------------------------------------------------------------------------
Config.DB = {
    --- Seconds between batched flushes of dirty player state.
    FlushSeconds = 30,

    --- History and notification retention. 0 disables pruning.
    HistoryRetentionDays = 180,
    NotificationRetentionDays = 30,
}

-------------------------------------------------------------------------------
-- OFFLINE CATCH-UP
-------------------------------------------------------------------------------
-- Life continues while logged off, but returning after a long absence must not
-- bury the player under consequences.
Config.Catchup = {
    Enabled = true,

    --- Beyond this, lapsed commitments collapse into one summary feed entry.
    MaxDetailedDays = 3,

    --- Cap on individually reported missed occurrences.
    MaxDetailedMissed = 6,
}

-------------------------------------------------------------------------------
-- THEME
-------------------------------------------------------------------------------
-- Injected into the NUI at initialization and written to CSS variables.
-- Changing values here restyles the entire interface. Never edit React source.
Config.Theme = {
    Background         = '#050505',
    BackgroundAlt      = '#0B0B0B',

    Surface            = '#101010',
    SurfaceAlt         = '#151515',

    Foreground         = '#F5F5F5',
    ForegroundAlt      = '#A3A3A3',
    Muted              = '#666666',

    Border             = '#242424',

    Primary            = '#FFFFFF',
    PrimaryForeground  = '#000000',

    Accent             = '#FFFFFF',
    AccentForeground   = '#000000',

    Success            = '#FFFFFF',
    Warning            = '#FFFFFF',
    Error              = '#FFFFFF',
}

--- Non-colour visual tokens. Same injection pipeline as Config.Theme.
Config.Style = {
    --- 'sharp' | 'soft' | 'round'
    Radius = 'soft',

    --- 'compact' | 'comfortable'
    Density = 'comfortable',

    --- 0.0 disables all elevation shadows.
    ShadowIntensity = 1.0,

    --- Motion scale. 0.0 disables animation entirely (accessibility / low-end).
    MotionScale = 1.0,
}

Config.Locale = 'en'

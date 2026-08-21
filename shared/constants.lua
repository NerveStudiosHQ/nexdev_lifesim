--- NEX.dev LifeSim - shared constants.
--- Values here are protocol-level: changing a string breaks persisted rows.

LifeSim = LifeSim or {}

LifeSim.RESOURCE = 'nexdev_lifesim'
LifeSim.VERSION = '1.0.0'

--- Life event instance lifecycle.
LifeSim.EventStatus = {
    OFFERED   = 'OFFERED',
    ACCEPTED  = 'ACCEPTED',
    ACTIVE    = 'ACTIVE',
    COMPLETED = 'COMPLETED',
    FAILED    = 'FAILED',
    DECLINED  = 'DECLINED',
    ABANDONED = 'ABANDONED',
    EXPIRED   = 'EXPIRED',
    IGNORED   = 'IGNORED',
}

--- Statuses that can never transition again.
LifeSim.EventTerminal = {
    COMPLETED = true,
    FAILED    = true,
    DECLINED  = true,
    ABANDONED = true,
    EXPIRED   = true,
    IGNORED   = true,
}

--- Legal state machine edges. The server rejects anything not listed here.
LifeSim.EventTransitions = {
    -- COMPLETED is legal straight from OFFERED: some events resolve entirely in
    -- the decision, with no world objective to travel to.
    OFFERED  = {
        ACCEPTED = true,
        DECLINED = true,
        COMPLETED = true,
        EXPIRED = true,
        IGNORED = true,
    },
    ACCEPTED = { ACTIVE = true, ABANDONED = true, EXPIRED = true, FAILED = true },
    ACTIVE   = { COMPLETED = true, FAILED = true, ABANDONED = true, EXPIRED = true },
}

--- Schedule occurrence lifecycle.
LifeSim.OccurrenceStatus = {
    SCHEDULED = 'SCHEDULED',
    ATTENDED  = 'ATTENDED',
    LATE      = 'LATE',
    MISSED    = 'MISSED',
    COMPLETED = 'COMPLETED',
    CANCELLED = 'CANCELLED',
}

--- Life feed entry kinds. Drives icon and accent selection in the UI.
LifeSim.FeedKind = {
    WORK      = 'WORK',
    SOCIAL    = 'SOCIAL',
    PERSONAL  = 'PERSONAL',
    MONEY     = 'MONEY',
    SCHEDULE  = 'SCHEDULE',
    EVENT     = 'EVENT',
    MILESTONE = 'MILESTONE',
    SYSTEM    = 'SYSTEM',
}

--- Event template categories.
LifeSim.EventCategory = {
    WORK     = 'WORK',
    SOCIAL   = 'SOCIAL',
    PERSONAL = 'PERSONAL',
    CIVIC    = 'CIVIC',
}

--- Pressure/drive keys tracked on every profile.
LifeSim.Drive = {
    WORK_PRESSURE   = 'work_pressure',
    SOCIAL_PRESSURE = 'social_pressure',
    OBLIGATION_DEBT = 'obligation_debt',
    OPPORTUNITY     = 'opportunity',
}

LifeSim.RelationshipTarget = {
    CHARACTER = 'character',
    NPC       = 'npc',
}

--- Normalized money accounts. Adapters map these onto framework account names.
LifeSim.MoneyAccount = {
    CASH = 'cash',
    BANK = 'bank',
}

LifeSim.ObjectiveType = {
    GOTO     = 'goto',
    WINDOW   = 'window',
    INTERACT = 'interact',
    DURATION = 'duration',
    DELIVER  = 'deliver',
}

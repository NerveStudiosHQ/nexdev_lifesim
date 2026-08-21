--- NEX.dev LifeSim - default routines.
---
--- Seeded once per character when their job first matches. A character is never
--- forced to follow a routine; ignoring one has its own consequences.
---
--- days is a weekday bitmask: 1 Sunday, 2 Monday, 4 Tuesday, 8 Wednesday,
--- 16 Thursday, 32 Friday, 64 Saturday.

LifeSim = LifeSim or {}

local WEEKDAYS = 2 + 4 + 8 + 16 + 32
local WEEKEND = 1 + 64

---@class LifeSimRoutine
---@field key string unique per job, used to avoid seeding twice
---@field title string
---@field category string
---@field days integer bitmask
---@field startMinute integer 0..1439
---@field durationMin integer
---@field anchor? string
---@field actor? string archetype id who notices when you do not show up

---@type table<string, LifeSimRoutine[]>
LifeSim.Routines = {
    mechanic = {
        {
            key = 'mechanic_shift',
            title = 'Shift at Downtown Auto',
            category = 'WORK',
            days = WEEKDAYS,
            startMinute = 9 * 60,
            durationMin = 8 * 60,
            anchor = 'downtown_auto',
            actor = 'shop_owner',
        },
    },

    ambulance = {
        {
            key = 'ems_shift',
            title = 'Shift at Pillbox',
            category = 'WORK',
            days = WEEKDAYS,
            startMinute = 8 * 60,
            durationMin = 9 * 60,
            anchor = 'pillbox_hospital',
            actor = 'dispatcher',
        },
    },

    --- Applied to every character regardless of job.
    ['*'] = {
        {
            key = 'weekend_catchup',
            title = 'Catch up with James',
            category = 'SOCIAL',
            days = WEEKEND,
            startMinute = 19 * 60,
            durationMin = 120,
            anchor = 'del_perro_pier',
            actor = 'old_friend',
        },
    },
}

--- Routines that apply to a job, including the universal ones.
---@param job string
---@return LifeSimRoutine[]
function LifeSim.GetRoutines(job)
    local out = {}

    for _, routine in ipairs(LifeSim.Routines['*'] or {}) do
        out[#out + 1] = routine
    end

    for _, routine in ipairs(LifeSim.Routines[job] or {}) do
        out[#out + 1] = routine
    end

    return out
end

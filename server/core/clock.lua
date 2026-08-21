--- NEX.dev LifeSim - canonical clock.
---
--- LifeSim needs one clock that survives restarts and offline periods, so the
--- world time is real server time. Everything is stored in UTC and shifted by
--- Config.Clock.UtcOffsetHours only for display and schedule arithmetic, which
--- keeps one shared world clock for every player regardless of their timezone.

LifeSim = LifeSim or {}
LifeSim.Clock = {}

local Clock = LifeSim.Clock

local DAY_SECONDS = 86400

--- Seconds the host local time is ahead of UTC. Computed once; a server that
--- crosses a DST boundary is restarted far more often than that matters.
local hostUtcOffset = (function()
    local now = os.time()
    local utc = os.date('!*t', now)
    utc.isdst = false

    return os.difftime(now, os.time(utc))
end)()

--- Configured world offset in seconds.
---@return integer
local function worldOffset()
    return math.floor((Config.Clock.UtcOffsetHours or 0) * 3600)
end

--- Current world time as a UTC unix timestamp.
---@return integer
function Clock.now()
    return os.time()
end

--- Formats a timestamp for a DATETIME column. Always UTC.
---@param timestamp? integer
---@return string
function Clock.toSql(timestamp)
    return os.date('!%Y-%m-%d %H:%M:%S', timestamp or os.time())
end

--- Parses a DATETIME string from the database back into a UTC unix timestamp.
---@param value string?
---@return integer?
function Clock.fromSql(value)
    if type(value) ~= 'string' then return nil end

    local y, m, d, hh, mm, ss = value:match('^(%d+)-(%d+)-(%d+)[T ](%d+):(%d+):(%d+)')
    if not y then return nil end

    local fields = {
        year = tonumber(y),
        month = tonumber(m),
        day = tonumber(d),
        hour = tonumber(hh),
        min = tonumber(mm),
        sec = tonumber(ss),
        isdst = false,
    }

    -- os.time interprets the fields as host local time, so add the host offset
    -- back to recover the true UTC timestamp.
    return os.time(fields) + hostUtcOffset
end

--- Calendar fields for the shared world clock (UTC plus the configured offset).
---@param timestamp? integer
---@return osdate
function Clock.parts(timestamp)
    return os.date('!*t', (timestamp or os.time()) + worldOffset())
end

--- Minutes elapsed since midnight world time. 0..1439.
---@param timestamp? integer
---@return integer
function Clock.minuteOfDay(timestamp)
    local parts = Clock.parts(timestamp)

    return parts.hour * 60 + parts.min
end

--- Day of week, 1 = Sunday through 7 = Saturday, matching os.date.
---@param timestamp? integer
---@return integer
function Clock.dayOfWeek(timestamp)
    return Clock.parts(timestamp).wday
end

--- UTC timestamp of the most recent world midnight.
---@param timestamp? integer
---@return integer
function Clock.dayStart(timestamp)
    local ts = timestamp or os.time()

    return ts - ((ts + worldOffset()) % DAY_SECONDS)
end

--- UTC timestamp for a specific minute of a specific world day.
---@param dayStart integer UTC timestamp from Clock.dayStart
---@param minute integer 0..1439
---@return integer
function Clock.atMinute(dayStart, minute)
    return dayStart + (minute * 60)
end

--- Whole hours between two timestamps, never negative.
---@param from integer
---@param to? integer
---@return number
function Clock.hoursBetween(from, to)
    local delta = (to or os.time()) - from

    return delta > 0 and (delta / 3600) or 0
end

--- Clock payload sent to the NUI. Formatting stays in React; the server only
--- ships facts.
---@return { unix: integer, minuteOfDay: integer, dayOfWeek: integer, offsetHours: number, twelveHour: boolean }
function Clock.payload()
    local now = Clock.now()

    return {
        unix = now,
        minuteOfDay = Clock.minuteOfDay(now),
        dayOfWeek = Clock.dayOfWeek(now),
        offsetHours = Config.Clock.UtcOffsetHours or 0,
        twelveHour = Config.Clock.TwelveHour == true,
    }
end

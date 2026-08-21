--- NEX.dev LifeSim - per source rate limiting.
--- Every client entry point passes through here before any work is done.

LifeSim = LifeSim or {}
LifeSim.RateLimit = {}

local RateLimit = LifeSim.RateLimit

--- buckets[source][key] = { count = integer, windowStart = milliseconds }
---@type table<integer, table<string, { count: integer, windowStart: integer }>>
local buckets = {}

--- Returns true when the call is allowed, false when the limit is exceeded.
---@param source integer
---@param key string
---@param maxCalls integer
---@param windowMs integer
---@return boolean allowed
function RateLimit.check(source, key, maxCalls, windowMs)
    local now = GetGameTimer()
    local perSource = buckets[source]

    if not perSource then
        perSource = {}
        buckets[source] = perSource
    end

    local bucket = perSource[key]

    if not bucket or (now - bucket.windowStart) >= windowMs then
        perSource[key] = { count = 1, windowStart = now }
        return true
    end

    if bucket.count >= maxCalls then
        return false
    end

    bucket.count = bucket.count + 1

    return true
end

--- Drops all buckets for a source.
---@param source integer
function RateLimit.clear(source)
    buckets[source] = nil
end

AddEventHandler('playerDropped', function()
    RateLimit.clear(source)
end)

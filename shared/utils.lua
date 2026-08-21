--- NEX.dev LifeSim - shared pure utilities. No side effects, no state.

LifeSim = LifeSim or {}
LifeSim.Utils = {}

local Utils = LifeSim.Utils

--- Clamps n into [min, max].
---@param n number
---@param min number
---@param max number
---@return number
function Utils.clamp(n, min, max)
    if n < min then return min end
    if n > max then return max end
    return n
end

--- Rounds to the given number of decimal places (default 0).
---@param n number
---@param places? integer
---@return number
function Utils.round(n, places)
    local mult = 10 ^ (places or 0)
    return math.floor(n * mult + 0.5) / mult
end

--- True when the value is a #RRGGBB or RRGGBB colour string.
---@param value any
---@return boolean
function Utils.isHexColor(value)
    return type(value) == 'string' and value:match('^#?%x%x%x%x%x%x$') ~= nil
end

--- Converts "#101010" into "16 16 16".
--- Space separated channels are what lets the NUI write rgb(var(--x) / 0.5)
--- without color-mix(), which does not exist in Chromium 103.
---@param hex string
---@return string? channels
function Utils.hexToRgbChannels(hex)
    if not Utils.isHexColor(hex) then return nil end

    local clean = hex:gsub('^#', '')
    local r = tonumber(clean:sub(1, 2), 16)
    local g = tonumber(clean:sub(3, 4), 16)
    local b = tonumber(clean:sub(5, 6), 16)

    return ('%d %d %d'):format(r, g, b)
end

--- Stable non-cryptographic hash of a string. Used for engine bucket
--- assignment, so it must stay identical across restarts.
---@param str string
---@return integer
function Utils.hashString(str)
    local hash = 5381

    for i = 1, #str do
        hash = (hash * 33 + str:byte(i)) % 4294967296
    end

    return hash
end

--- Shallow copy.
---@generic T: table
---@param source T
---@return T
function Utils.copy(source)
    local out = {}
    for k, v in pairs(source) do out[k] = v end
    return out
end

--- Returns the number of key/value pairs in a table.
---@param tbl table
---@return integer
function Utils.count(tbl)
    local n = 0
    for _ in pairs(tbl) do n = n + 1 end
    return n
end

--- Weighted pick over an array of { weight = number, ... } entries.
--- Returns the chosen entry, or nil when every weight is zero.
---@param entries table[]
---@return table?
function Utils.weightedPick(entries)
    local total = 0.0

    for i = 1, #entries do
        local w = entries[i].weight
        if w and w > 0 then total = total + w end
    end

    if total <= 0 then return nil end

    local roll = math.random() * total
    local cursor = 0.0

    for i = 1, #entries do
        local w = entries[i].weight
        if w and w > 0 then
            cursor = cursor + w
            if roll <= cursor then return entries[i] end
        end
    end

    return entries[#entries]
end

--- Trims surrounding whitespace.
---@param str string
---@return string
function Utils.trim(str)
    return (str:gsub('^%s*(.-)%s*$', '%1'))
end

--- Truncates to a maximum length. Used before writing user-visible text into
--- VARCHAR columns.
---@param str string
---@param max integer
---@return string
function Utils.truncate(str, max)
    if #str <= max then return str end
    return str:sub(1, max)
end

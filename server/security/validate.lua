--- NEX.dev LifeSim - payload guards.
--- Client payloads are shaped by whatever the client feels like sending, so
--- every field is coerced and bounded before it reaches core logic.

LifeSim = LifeSim or {}
LifeSim.Validate = {}

local Validate = LifeSim.Validate

--- Returns the value as an integer inside bounds, or nil.
---@param value any
---@param min? integer
---@param max? integer
---@return integer?
function Validate.integer(value, min, max)
    local number = tonumber(value)

    if type(number) ~= 'number' or number ~= number or number % 1 ~= 0 then
        return nil
    end

    if min and number < min then return nil end
    if max and number > max then return nil end

    return math.floor(number)
end

--- Returns a non empty string no longer than maxLength, or nil.
---@param value any
---@param maxLength integer
---@return string?
function Validate.string(value, maxLength)
    if type(value) ~= 'string' then return nil end
    if value == '' or #value > maxLength then return nil end

    return value
end

---@param value any
---@return table?
function Validate.table(value)
    return type(value) == 'table' and value or nil
end

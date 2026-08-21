--- NEX.dev LifeSim - batched write queue.
---
--- Player state lives in memory for the whole session. Writes are coalesced by
--- (character, slice) and flushed on a timer, on disconnect and on resource
--- stop, so a busy server never issues one query per gameplay tick.

LifeSim = LifeSim or {}
LifeSim.Queue = {}

local Queue = LifeSim.Queue

---@type table<string, fun(characterId: string)>
local savers = {}

--- dirty[slice][characterId] = true
---@type table<string, table<string, boolean>>
local dirty = {}

--- Registers the function that persists one slice for one character.
---@param slice string
---@param saver fun(characterId: string)
function Queue.registerSaver(slice, saver)
    savers[slice] = saver
    dirty[slice] = dirty[slice] or {}
end

--- Marks a slice of a character as needing persistence.
---@param slice string
---@param characterId string
function Queue.markDirty(slice, characterId)
    local bucket = dirty[slice]

    if not bucket then
        error(('no saver registered for slice "%s"'):format(tostring(slice)))
    end

    bucket[characterId] = true
end

--- Persists everything currently marked dirty for one character.
---@param characterId string
function Queue.flushCharacter(characterId)
    for slice, bucket in pairs(dirty) do
        if bucket[characterId] then
            bucket[characterId] = nil

            local ok, err = pcall(savers[slice], characterId)

            if not ok then
                lib.print.error(('failed saving slice "%s" for %s: %s')
                    :format(slice, characterId, err))
            end
        end
    end
end

--- Persists every dirty slice for every character.
---@return integer written
function Queue.flushAll()
    local written = 0

    for slice, bucket in pairs(dirty) do
        for characterId in pairs(bucket) do
            bucket[characterId] = nil

            local ok, err = pcall(savers[slice], characterId)

            if ok then
                written = written + 1
            else
                lib.print.error(('failed saving slice "%s" for %s: %s')
                    :format(slice, characterId, err))
            end
        end
    end

    return written
end

--- Starts the flush timer. Called once from server boot.
function Queue.start()
    CreateThread(function()
        local interval = math.max(5, Config.DB.FlushSeconds or 30) * 1000

        while true do
            Wait(interval)

            local ok, err = pcall(Queue.flushAll)

            if not ok then
                lib.print.error(('write queue flush failed: %s'):format(err))
            end
        end
    end)
end

AddEventHandler('onResourceStop', function(resource)
    if resource ~= LifeSim.RESOURCE then return end

    Queue.flushAll()
end)

AddEventHandler('txAdmin:events:serverShuttingDown', function()
    Queue.flushAll()
end)

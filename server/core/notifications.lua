--- NEX.dev LifeSim - notification inbox.
--- Short lived, unlike the life feed. Tells the player what happened while they
--- were doing something else.

LifeSim = LifeSim or {}
LifeSim.Notifications = {}

local Notifications = LifeSim.Notifications
local Clock = LifeSim.Clock
local Utils = LifeSim.Utils

local LIST_LIMIT = 50

---@param row table
---@return table
local function toEntry(row)
    return {
        id = row.id,
        kind = row.kind,
        title = row.title,
        body = row.body,
        createdAt = Clock.fromSql(row.created_at) or Clock.now(),
        read = row.read_at ~= nil,
        eventId = row.event_id,
    }
end

---@param characterId string
---@param kind string
---@param title string
---@param body? string
---@param eventId? integer
---@return table entry
function Notifications.add(characterId, kind, title, body, eventId)
    local createdAt = Clock.now()

    local id = MySQL.insert.await([[
        INSERT INTO `nexdev_lifesim_notifications`
            (`character_id`, `kind`, `title`, `body`, `event_id`, `created_at`)
        VALUES (?, ?, ?, ?, ?, ?)
    ]], {
        characterId,
        Utils.truncate(kind, 32),
        Utils.truncate(title, 120),
        body and Utils.truncate(body, 255) or nil,
        eventId,
        Clock.toSql(createdAt),
    })

    return {
        id = id,
        kind = kind,
        title = title,
        body = body,
        createdAt = createdAt,
        read = false,
        eventId = eventId,
    }
end

---@param characterId string
---@return table[]
function Notifications.list(characterId)
    local rows = MySQL.query.await([[
        SELECT `id`, `kind`, `title`, `body`, `event_id`, `created_at`, `read_at`
        FROM `nexdev_lifesim_notifications`
        WHERE `character_id` = ?
        ORDER BY `created_at` DESC, `id` DESC
        LIMIT ?
    ]], { characterId, LIST_LIMIT }) or {}

    local out = {}

    for i = 1, #rows do
        out[i] = toEntry(rows[i])
    end

    return out
end

--- Marks one notification read. Scoped by character so an id from another
--- player is a no-op rather than a leak.
---@param characterId string
---@param id integer
---@return boolean changed
function Notifications.markRead(characterId, id)
    local affected = MySQL.update.await([[
        UPDATE `nexdev_lifesim_notifications`
        SET `read_at` = ?
        WHERE `id` = ? AND `character_id` = ? AND `read_at` IS NULL
    ]], { Clock.toSql(), id, characterId })

    return (affected or 0) > 0
end

---@param characterId string
---@return integer changed
function Notifications.markAllRead(characterId)
    return MySQL.update.await([[
        UPDATE `nexdev_lifesim_notifications`
        SET `read_at` = ?
        WHERE `character_id` = ? AND `read_at` IS NULL
    ]], { Clock.toSql(), characterId }) or 0
end

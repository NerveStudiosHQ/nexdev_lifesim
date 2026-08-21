--- NEX.dev LifeSim - NPC contacts.
---
--- An archetype is a template for a person. It is instantiated per character on
--- first meaningful contact, so "the shop owner" is your shop owner, with your
--- history attached to them.

LifeSim = LifeSim or {}

---@class LifeSimArchetype
---@field id string
---@field name string
---@field role string
---@field anchor? string default location this person is found at
---@field jobs? string[] jobs this contact is relevant to; nil means any

---@type table<string, LifeSimArchetype>
LifeSim.Archetypes = {
    shop_owner = {
        id = 'shop_owner',
        name = 'Marcus Reed',
        role = 'Shop owner',
        anchor = 'downtown_auto',
        jobs = { 'mechanic' },
    },

    old_friend = {
        id = 'old_friend',
        name = 'James Ortiz',
        role = 'Old friend',
        anchor = 'del_perro_pier',
    },

    neighbour = {
        id = 'neighbour',
        name = 'Dana Whitlock',
        role = 'Neighbour',
        anchor = 'mirror_park',
    },

    dispatcher = {
        id = 'dispatcher',
        name = 'Ruth Alvarez',
        role = 'Dispatcher',
        anchor = 'legion_square',
    },
}

---@param id string?
---@return LifeSimArchetype?
function LifeSim.GetArchetype(id)
    if type(id) ~= 'string' then return nil end

    return LifeSim.Archetypes[id]
end

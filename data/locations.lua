--- NEX.dev LifeSim - world anchors.
---
--- Shared: the server verifies arrivals against these coordinates and the
--- client registers detection points from the same table, so the two can never
--- disagree about where a place is.

LifeSim = LifeSim or {}

---@class LifeSimLocation
---@field label string
---@field coords vector3
---@field radius? number metres, defaults to Config.LifeEvents.ArrivalRadius

---@type table<string, LifeSimLocation>
LifeSim.Locations = {
    downtown_auto = {
        label = 'Downtown Auto',
        coords = vec3(-337.2, -136.6, 39.0),
        radius = 30.0,
    },

    bennys_garage = {
        label = "Benny's Garage",
        coords = vec3(-205.6, -1310.4, 31.3),
        radius = 30.0,
    },

    legion_square = {
        label = 'Legion Square',
        coords = vec3(215.8, -810.2, 30.7),
        radius = 40.0,
    },

    del_perro_pier = {
        label = 'Del Perro Pier',
        coords = vec3(-1850.1, -1240.5, 8.6),
        radius = 40.0,
    },

    vespucci_diner = {
        label = 'Vespucci Diner',
        coords = vec3(-1194.4, -893.6, 13.9),
        radius = 25.0,
    },

    pillbox_hospital = {
        label = 'Pillbox Hospital',
        coords = vec3(298.6, -584.6, 43.3),
        radius = 30.0,
    },

    legion_bank = {
        label = 'Legion Square Bank',
        coords = vec3(150.2, -1040.2, 29.4),
        radius = 25.0,
    },

    mirror_park = {
        label = 'Mirror Park',
        coords = vec3(1064.6, -712.8, 57.0),
        radius = 45.0,
    },
}

---@param id string?
---@return LifeSimLocation?
function LifeSim.GetLocation(id)
    if type(id) ~= 'string' then return nil end

    return LifeSim.Locations[id]
end

---@param id string?
---@return string? label
function LifeSim.LocationLabel(id)
    local location = LifeSim.GetLocation(id)

    return location and location.label or nil
end

--- NEX.dev LifeSim - framework detection.
--- Resolves exactly one adapter and initializes it. Called once during boot.

--- Detection order matters: Qbox exposes QBCore compatible events, so it must
--- be checked before qb-core.
local ORDER = { 'qbox', 'qbcore', 'esx' }

--- Resolves and initializes the framework adapter.
---@return LifeSimAdapter
function LifeSim.DetectFramework()
    local configured = (Config.Framework or 'auto'):lower()

    if configured ~= 'auto' then
        local adapter = LifeSim.Adapters[configured]

        if not adapter then
            error(('Config.Framework is "%s", which is not a known adapter'):format(configured))
        end

        if not adapter.isPresent() then
            error(('Config.Framework is "%s" but that framework is not started')
                :format(configured))
        end

        adapter.init()
        LifeSim.Framework = adapter

        return adapter
    end

    for i = 1, #ORDER do
        local adapter = LifeSim.Adapters[ORDER[i]]

        if adapter and adapter.isPresent() then
            adapter.init()
            LifeSim.Framework = adapter

            return adapter
        end
    end

    local standalone = LifeSim.Adapters.standalone
    standalone.init()
    LifeSim.Framework = standalone

    return standalone
end

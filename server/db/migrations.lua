--- NEX.dev LifeSim - versioned schema migrations.
---
--- A commercial resource ships updates, so a single install.sql would break
--- every existing installation on the next release. Each migration runs once
--- and is recorded in nexdev_lifesim_migrations.

LifeSim = LifeSim or {}
LifeSim.Migrations = {}

--- Ordered migration list. Append, never renumber.
local MIGRATIONS = {
    { version = 1, file = 'sql/001_init.sql' },
}

--- Splits a migration file into individual statements.
--- oxmysql executes one statement per call, and multi-statement support is
--- disabled on most servers.
---@param sql string
---@return string[]
local function splitStatements(sql)
    local statements = {}
    local buffer = {}

    for line in (sql .. '\n'):gmatch('(.-)\r?\n') do
        local trimmed = LifeSim.Utils.trim(line)

        -- Whole-line comments only. Trailing comments are not used in our files
        -- and stripping them naively would corrupt string literals.
        if trimmed ~= '' and trimmed:sub(1, 2) ~= '--' then
            buffer[#buffer + 1] = line
        end
    end

    local cleaned = table.concat(buffer, '\n')

    for statement in cleaned:gmatch('([^;]+)') do
        local trimmed = LifeSim.Utils.trim(statement)

        if trimmed ~= '' then
            statements[#statements + 1] = trimmed
        end
    end

    return statements
end

local function ensureMigrationTable()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `nexdev_lifesim_migrations` (
            `version`    SMALLINT UNSIGNED NOT NULL,
            `applied_at` DATETIME NOT NULL,
            PRIMARY KEY (`version`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
end

---@return table<integer, boolean>
local function appliedVersions()
    local rows = MySQL.query.await('SELECT `version` FROM `nexdev_lifesim_migrations`') or {}
    local applied = {}

    for i = 1, #rows do
        applied[rows[i].version] = true
    end

    return applied
end

--- Runs every pending migration. Blocking by design: nothing else may touch the
--- database until the schema is current.
---@return integer applied count
function LifeSim.Migrations.run()
    ensureMigrationTable()

    local applied = appliedVersions()
    local count = 0

    for i = 1, #MIGRATIONS do
        local migration = MIGRATIONS[i]

        if not applied[migration.version] then
            local sql = LoadResourceFile(LifeSim.RESOURCE, migration.file)

            if not sql then
                error(('migration %d is missing its file "%s"')
                    :format(migration.version, migration.file))
            end

            local statements = splitStatements(sql)

            for s = 1, #statements do
                local ok, err = pcall(MySQL.query.await, statements[s])

                if not ok then
                    error(('migration %d failed on statement %d: %s')
                        :format(migration.version, s, err))
                end
            end

            MySQL.insert.await(
                'INSERT INTO `nexdev_lifesim_migrations` (`version`, `applied_at`) VALUES (?, ?)',
                { migration.version, os.date('!%Y-%m-%d %H:%M:%S') }
            )

            lib.print.info(('applied migration %d (%s)'):format(migration.version, migration.file))
            count = count + 1
        end
    end

    return count
end

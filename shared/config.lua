Config = {
    command = {
        name = 'disablenpc'
    },

    persistence = {
        enabled = true,
        file = 'settings.json' -- file di salvataggio impostazioni
    },

    permissions = {
        ace = 'ardenhub.disablenpc',
        frameworkFallback = true,
        framework = 'auto', -- 'auto', 'esx', 'qbcore'
        allowedGroups = {
            'god',
            'owner',
            'superadmin',
            'admin'
        }
    },

    -- Valori iniziali sincronizzati all'avvio; le densita vanno da 0.0 (nessuno spawn) a 1.0 (default GTA)
    settings = {
        enabled = true,
        pedsEnabled = true,
        pedDensity = 0.15,
        scenarioDensity = 0.15,
        trafficEnabled = true,
        vehicleDensity = 0.15,
        randomVehicleDensity = 0.15,
        parkedVehicleDensity = 0.0,
        disableCops = false,
        disableDispatch = true,
        disableWantedLevel = true,
        disableRandomBoats = true,
        disableGarbageTrucks = true,
        cleanupEnabled = false,
        cleanupPeds = true,
        cleanupVehicles = false,
        cleanupRadius = 150.0 -- metri (25.0 - 500.0)
    },

    cleanup = {
        interval = 30000, -- millisecondi (minimo 5000)
        ignoreNetworked = true,
        skipMissionEntities = true,
        whitelistModels = {
            's_m_y_cop_01',
            's_f_y_cop_01',
            's_m_y_sheriff_01',
            's_m_y_hwaycop_01'
        }
    },

    -- In caso di sovrapposizione prevale la zona con priority piu alta
    zones = {
        enabled = true,
        checkInterval = 1000, -- millisecondi (minimo 250)
        defaultSettings = {},
        definitions = {
            {
                name = 'Los Santos',
                center = { x = 150.0, y = -1000.0 },
                radius = 3200.0,
                priority = 10,
                settings = {}
            },
            {
                name = 'Sandy Shores',
                center = { x = 1850.0, y = 3700.0 },
                radius = 1400.0,
                priority = 20,
                settings = {
                    pedDensity = 0.25,
                    vehicleDensity = 0.25,
                    randomVehicleDensity = 0.2
                }
            },
            {
                name = 'Paleto Bay',
                center = { x = -400.0, y = 6000.0 },
                radius = 1400.0,
                priority = 20,
                settings = {
                    pedDensity = 0.2,
                    vehicleDensity = 0.2,
                    randomVehicleDensity = 0.15
                }
            }
        }
    }
}

# ArDenHub - DisableNPC 2.0

An optimized FiveM resource for real-time population, traffic, emergency services, zone-profile, and conservative entity cleanup management with an integrated NUI dashboard.

## Features

- **NUI Control Center (`/disablenpc`)**: Modern dark dashboard for live server-wide adjustments without restarting the resource
- **Ped & Traffic Control**: Independent toggles and real-time density multipliers (`0.00` to `1.00`) for pedestrians, scenario peds, traffic, random vehicles, and parked vehicles, plus quick presets (`Zero NPC`, `RP Leggero`, `Moderato`, `Vanilla`)
- **Police & Special Vehicles**: Toggle NPC cops, dispatch, max wanted level (`0` or `5`), random boats, and garbage trucks
- **Zone-Aware Overrides**: Define circular zones in [`shared/config.lua`](shared/config.lua) with priority resolution and partial setting overrides
- **Conservative Cleanup Manager**: Automatic or manual local radius cleanup that protects networked entities, mission entities, occupied vehicles, players, and whitelisted models
- **Live Telemetry**: Client FPS, frame time (`ms`), and active `CPed` / `CVehicle` pool counters while the dashboard is open
- **Persistent JSON Settings**: Runtime changes are automatically saved to `settings.json` (or saved on demand with **Salva**) and reloaded on server/resource restart
- **Permission System**: ACE permission (`ardenhub.disablenpc`) with optional ESX / QBCore (and Qbox bridge) group fallback
- **Server & Client Exports**: Programmatic `SetEnabled` and `IsEnabled` APIs

## Installation

1. Place the resource folder inside your server's `resources` directory.
2. Add the resource to your `server.cfg`:
   ```cfg
   ensure ardenhub_disablenpc
   ```
3. Grant dashboard access via ACE permissions in `server.cfg` (or rely on framework group fallback):
   ```cfg
   add_ace group.admin ardenhub.disablenpc allow
   ```
4. Customize defaults, whitelist models, and zones in [`shared/config.lua`](shared/config.lua).

## Configuration

All configuration lives in [`shared/config.lua`](shared/config.lua):

- `Config.command.name`: Command used in-game to open the dashboard (default: `'disablenpc'`).
- `Config.persistence`:
  - `enabled`: Enables/disables automatic JSON persistence (default: `true`).
  - `file`: JSON filename inside the resource directory where runtime settings are saved (default: `'settings.json'`).
- `Config.permissions`:
  - `ace`: ACE permission node checked first (default: `'ardenhub.disablenpc'`).
  - `frameworkFallback`: Enables framework group checking when ACE is not granted.
  - `framework`: `'auto'`, `'esx'`, or `'qbcore'`.
  - `allowedGroups`: List of allowed framework groups (`'god'`, `'owner'`, `'superadmin'`, `'admin'`).
- `Config.settings`: Initial default runtime settings synchronized across all connected clients. When `Config.persistence.enabled` is `true` and `settings.json` exists, saved values override `Config.settings` at startup (use **Ripristina** in the dashboard to revert to `Config.settings`).
- `Config.cleanup`: Cleanup interval, safety flags (`ignoreNetworked`, `skipMissionEntities`), and `whitelistModels`.
- `Config.zones`: Enables/disables zone profiles, polling interval, fallback `defaultSettings`, and zone `definitions` (`name`, `center`, `radius`, `priority`, `settings`).

## Usage

### Command

- `/disablenpc` — Opens the NUI dashboard for authorized players.

### Exports

**Server**

```lua
exports['ardenhub_disablenpc']:SetEnabled(true)
local isEnabled = exports['ardenhub_disablenpc']:IsEnabled()
```

**Client**

```lua
exports['ardenhub_disablenpc']:SetEnabled(false)
local isEnabled = exports['ardenhub_disablenpc']:IsEnabled()
```

> Replace `ardenhub_disablenpc` with your actual resource folder name if renamed.

## File Structure

- [`fxmanifest.lua`](fxmanifest.lua) — Resource manifest
- [`shared/config.lua`](shared/config.lua) — Shared configuration, defaults, cleanup options, and zone profiles
- [`client/state.lua`](client/state.lua) — Client runtime and environment state store
- [`client/zones.lua`](client/zones.lua) — Zone detection and priority-based override resolution
- [`client/performance.lua`](client/performance.lua) — Frame time, FPS, and entity pool telemetry
- [`client/cleanup.lua`](client/cleanup.lua) — Conservative ped and vehicle cleanup logic
- [`client/control.lua`](client/control.lua) — Native population/density/dispatch frame loop
- [`client/main.lua`](client/main.lua) — NUI lifecycle, callbacks, and client exports
- [`server/permissions.lua`](server/permissions.lua) — ACE and ESX/QBCore permission checks
- [`server/main.lua`](server/main.lua) — Authoritative state sync, validation, rate limiting, command, and server exports
- [`ui/index.html`](ui/index.html), [`ui/app.css`](ui/app.css), [`ui/app.js`](ui/app.js) — Dashboard UI

## Credits

Developed by [arduinodenis.it](https://arduinodenis.it)

## License

This project is licensed under the MIT License — see [`LICENSE`](LICENSE).

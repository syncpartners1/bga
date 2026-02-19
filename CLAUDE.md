# ABN Games — BGA + Roblox Development

## Project Overview

Dual-platform game development workspace:
- **Board Game Arena (BGA)** — PHP + JavaScript + MySQL (web-based board game platform)
- **Roblox** — Luau (Lua 5.1+) (3D/2D game platform with 380M+ monthly users)

> Note: BGA does NOT use Lua. BGA uses PHP (server), JavaScript (client), and MySQL. Lua/Luau is exclusively for the Roblox side.

---

## Repository Structure

```
bga/                        ← root of this repo
├── CLAUDE.md               ← agent config (this file)
├── .env                    ← credentials (never commit)
├── .gitignore
├── .vscode/
│   └── sftp.json           ← VSCode SFTP extension config (auto-upload to BGA Studio)
├── bga/
│   └── abngame/            ← BGA game files (rename to your game's ID)
│       ├── Game.php        ← server-side game logic (PHP)
│       ├── states.inc.php  ← game state machine
│       ├── material.inc.php← static game data (cards, tokens, etc.)
│       ├── gameinfos.inc.php← game metadata
│       ├── dbmodel.sql     ← database schema
│       ├── gameoptions.json← game options
│       ├── stats.json      ← end-game statistics
│       ├── abngame.js      ← client-side interface (JS)
│       ├── abngame.view.php← page layout
│       ├── abngame_abngame.tpl ← HTML template
│       └── img/            ← game assets
└── roblox/
    ├── default.project.json← Rojo project config
    └── src/
        ├── ServerScriptService/
        │   └── GameManager.server.lua  ← server logic
        ├── ReplicatedStorage/
        │   └── Modules/
        │       ├── GameModule.lua      ← shared logic
        │       └── Constants.lua       ← shared constants
        └── StarterPlayerScripts/
            └── PlayerController.client.lua  ← client logic
```

---

## Connections & Credentials

> All credentials are stored in `.env`. Never hardcode or commit passwords.

### BGA Studio
| Item | Value |
|------|-------|
| SFTP server | `1.studio.boardgamearena.com` (port 2022) |
| SFTP user | `ABNGames` |
| Studio URL | https://studio.boardgamearena.com/ |
| PhpMyAdmin | https://studio.boardgamearena.com/db/ |

### BGA Test Accounts (Studio only)
Use `ABNGames0` as the primary login on BGA Studio. Accounts `ABNGames0`–`ABNGames9` are available for multiplayer testing.

---

## Tech Stack

### BGA Platform
| Layer | Technology |
|-------|-----------|
| Server logic | PHP 8.x |
| Client interface | JavaScript (vanilla) / TypeScript |
| Database | MySQL (access via PhpMyAdmin or BGA framework) |
| Templates | Smarty TPL / PHP views |
| Styling | CSS / SCSS |

### Roblox Platform
| Layer | Technology |
|-------|-----------|
| All scripting | Luau (Lua 5.1-derived, statically typed) |
| Project sync | Rojo (file-based project manager) |
| Server | Scripts in `ServerScriptService` |
| Client | LocalScripts in `StarterPlayerScripts` |
| Shared | ModuleScripts in `ReplicatedStorage` |

---

## Development Workflow

### BGA Development
1. Edit PHP/JS files locally under `bga/abngame/`
2. The VSCode SFTP extension auto-uploads on save (configure `.vscode/sftp.json`)
3. Open https://studio.boardgamearena.com/ and click your game to test
4. Use PhpMyAdmin to inspect/debug the database
5. For JS changes: reload the page (F5)
6. For PHP/state machine changes: start a new game

### Roblox Development
1. Install [Rojo](https://rojo.space/) plugin in Roblox Studio
2. Run `rojo serve` in the `roblox/` directory
3. Connect Rojo in Roblox Studio to sync `.lua` files
4. Test in Roblox Studio (use Play Solo or server-client test)
5. Publish via Roblox Studio → File → Publish to Roblox

---

## Agent Configuration (Claude Code)

### How to Use Subagents
When working in this codebase, Claude Code can delegate tasks to specialized agents:

```
# Research BGA APIs or Roblox services
Task(subagent_type="general-purpose") → documentation lookup, API research

# Explore the codebase
Task(subagent_type="Explore") → find files, understand architecture

# Plan new features
Task(subagent_type="Plan") → design state machines, plan DB schema

# Run git/shell commands
Task(subagent_type="Bash") → git operations, SFTP sync, file management
```

### Recommended Agent Workflows

#### Adding a new BGA game action
1. **Plan**: Design the state transition in `states.inc.php`
2. **Edit** `Game.php` → add action handler method
3. **Edit** `dbmodel.sql` → add any new tables/columns
4. **Edit** `abngame.js` → add client-side action and notification handler
5. Test at studio.boardgamearena.com

#### Adding a new Roblox feature
1. **Plan**: Decide if logic is server, client, or shared
2. Server logic → `ServerScriptService/GameManager.server.lua`
3. Shared data/functions → `ReplicatedStorage/Modules/GameModule.lua`
4. Client UI/input → `StarterPlayerScripts/PlayerController.client.lua`
5. Use `RemoteEvents` / `RemoteFunctions` for server-client communication

---

## Key BGA Concepts

### State Machine
Every BGA game is driven by a finite state machine in `states.inc.php`:
- **State types**: `activeplayer`, `multipleactiveplayer`, `game`, `manager`
- State 1 = game setup, State 99 = game end
- States define: who acts, what UI shows, what PHP method fires

### PHP Game Methods
- `setupNewGame()` — initialize board, deal cards, set scores
- `getAllDatas()` — return all game state to client on page load
- `argPlayerTurn()` — return data for the current state
- `stateTransition()` — automatic state transitions
- `actPlayerAction()` — handle a player action (prefixed with `act`)

### JS Client Methods
- `setup()` — build the initial game interface
- `onEnteringState()` — react to entering a new game state
- `onLeavingState()` — clean up when leaving a state
- `updatePlayerOrdering()` — update player display order
- `setupNotifications()` — map notification types to handler methods

---

## Key Roblox/Luau Concepts

### Script Types
- **Script** (`.server.lua`) — runs on server only
- **LocalScript** (`.client.lua`) — runs on each client
- **ModuleScript** (`.lua`) — shared library, loaded with `require()`

### Server-Client Communication
```lua
-- Server fires event to client
local remoteEvent = ReplicatedStorage.RemoteEvents.MyEvent
remoteEvent:FireClient(player, data)

-- Client listens
remoteEvent.OnClientEvent:Connect(function(data)
    -- handle event
end)

-- Client calls server function
local remoteFunction = ReplicatedStorage.RemoteFunctions.GetData
local result = remoteFunction:InvokeServer(args)
```

### Services
```lua
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
```

---

## Key Documentation Links

### BGA
- Main docs: https://en.doc.boardgamearena.com/Main_Page
- Studio setup: https://en.doc.boardgamearena.com/Studio
- Game overview: https://en.doc.boardgamearena.com/Game_development_overview
- State machine: https://en.doc.boardgamearena.com/Your_game_state_machine:_states.inc.php
- Game.php reference: https://en.doc.boardgamearena.com/Main_game_logic:_yourgamename.game.php
- JS interface: https://en.doc.boardgamearena.com/Game_interface_logic:_yourgamename.js
- Reversi tutorial: https://en.doc.boardgamearena.com/Tutorial_reversi
- Developer forum: https://boardgamearena.com/forum/viewforum.php?f=12
- BGA Type Safe Template: https://en.doc.boardgamearena.com/BGA_Type_Safe_Template

### Roblox / Luau
- Creator docs: https://create.roblox.com/docs
- Luau reference: https://create.roblox.com/docs/luau
- Scripting overview: https://create.roblox.com/docs/scripting/overview
- Rojo project tool: https://rojo.space/docs/
- Lua style guide: https://roblox.github.io/lua-style-guide/

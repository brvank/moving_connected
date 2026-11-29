# Moving Connected — Project Documentation

Comprehensive technical documentation for **Moving Connected**, a 2D multi-avatar navigation puzzle game developed in Godot 4.

---

## 1. Overview & Core Concept

**Moving Connected** is a sci-fi cybernetic multi-avatar navigation puzzle game.
- **Theme:** High-tech sci-fi cybernetic aesthetic featuring holographic tactical matrices, quantum laser tethers, cyber drones, antimatter phase gates, and neon containment barriers.
- **Simultaneous Input:** All players receive identical movement inputs (`ui_left`, `ui_right`, `ui_up`, `ui_down`) and move in unison at the same speed.
- **Visual Connection:** All players are linked by a quantum plasma `Line2D` polygon that stretches dynamically between them.
- **Scalable Avatars & Exits:** Supports an arbitrary number of quantum avatars ($N$) and extraction portals specified via JSON.
- **Level Objective:** Every extraction pad must be occupied simultaneously by a distinct avatar (1-to-1 matching) to achieve extraction. Players must be inside the exit point boundaries rather than merely touching their outer edge.
- **Hazards & Puzzles:** Players must negotiate kinetic barriers, shifting bulkheads, quantum signal gates (matrix terminals), and lethal radiation fields (static, moving, and timed).
- **Camera Tracking:** Smooth physics camera centered on player centroid with dynamic auto-zoom and bounds clamping.
- **Multi-Level Architecture:** Hierarchical sector structure grouped by world (Sectors 1–4), driven by a global `GameManager` singleton.
- **Game Flow Modals:** In-game popup dialogs for **Containment Breach** (retry, sectors, abort), **Extraction Successful** (next chamber, replay, sectors, abort), and **System Stasis** (pause).

---

## 2. Controls & Keybindings

| Action | Input Mapping | Description |
|---|---|---|
| `ui_left` | Left Arrow / A / D-pad Left | Moves all players left |
| `ui_right` | Right Arrow / D / D-pad Right | Moves all players right |
| `ui_up` | Up Arrow / W / D-pad Up | Moves all players up |
| `ui_down` | Down Arrow / S / D-pad Down | Moves all players down |
| `Touch Controls` | On-screen 4-button D-Pad (Top, Down, Left, Right) | Responsive directional touch controls on bottom-left, sized to half the screen height with multi-touch & sliding support |
| `Speed Drag Meter` | Vertical drag meter on right side | Adjusts movement speed dynamically (25% to 100%) for fixed-speed directional buttons |
| `switch_camera` | `Tab` (Physical Key 4194306), Joypad Button 9, Joypad Axis | Cycles camera focus to the next player avatar |

---

## 3. Project Directory Map

```
moving-connected/
├── project.godot                     # Engine settings, main scene, autoloads, input mapping
├── icon.svg                          # Default Godot icon used as player sprite texture
├── PROJECT_DOCUMENTATION.md          # Technical documentation & architecture guide
│
├── game_manager/
│   └── game_manager.gd               # Autoload singleton managing worlds, levels, and scene flows
│
├── sound_manager/
│   └── sound_manager.gd              # Autoload singleton managing BGM, thruster loop, and SFX
│
├── audio/
│   ├── bgm/
│   │   └── cyber_ambience.wav        # Seamless looping sci-fi synth-pulse ambient soundtrack
│   └── sfx/                          # High-tech UI, thruster, portal, gate, and victory/game-over sounds
│
│
├── screens/
│   ├── main_menu/
│   │   ├── main_menu.gd              # Homepage logic: Play (-> Level Select) & Exit
│   │   └── main_menu.tscn            # Homepage UI scene
│   │
│   └── level_select/
│       ├── level_select.gd           # Level selection screen logic
│       └── level_select.tscn         # World 1 & 2 level selection tiles
│
├── levels_data/
│   ├── level.json                    # Default / fallback level layout
│   ├── level_data_doc.txt            # Schema explanation and format definitions
│   ├── world_1/
│   │   ├── level_1_1.json            # World 1, Level 1 (2 players, basic obstacles)
│   │   └── level_1_2.json            # World 1, Level 2 (2 players, signal gate + timed hazard)
│   └── world_2/
│       ├── level_2_1.json            # World 2, Level 1 (3 players, moving & timed hazards)
│       └── level_2_2.json            # World 2, Level 2 (3 players, cross-activating signal gates)
│
├── util/
│   └── file_names.gd                 # Global path constants (FileNames class)
│
├── file_io_manager/
│   └── file_io.gd                    # Static file loader utility (FileIO class)
│
├── game_data_manager/
│   ├── level_data_parser.gd          # Parses raw JSON into typed LevelData (LevelDataParser class)
│   └── sub_classes/
│       ├── level_data.gd             # Container DTO for all level properties (LevelData)
│       ├── single_point_position.gd  # Vector2 wrapper with optional direction (SinglePointPosition)
│       ├── two_point_position.gd     # Bounding box coordinates (TwoPointPosition)
│       └── signal_gate_data.gd       # Block and switch vector pairs (SignalGateData)
│
├── game_components/
│   ├── player/
│   │   ├── player.gd                 # CharacterBody2D movement controller
│   │   └── player.tscn               # Reusable player avatar scene
│   │
│   ├── ui/
│   │   ├── game_dialogs.gd           # Modal overlay script (Game Over & Level Complete)
│   │   ├── game_dialogs.tscn         # CanvasLayer UI overlay
│   │   ├── touch_controls.gd         # Touch controls CanvasLayer overlay (4-button D-Pad & SpeedMeter)
│   │   ├── touch_controls.tscn       # Touch controls scene with DPad and SpeedMeter
│   │   ├── speed_meter.gd            # Cybernetic speed drag meter controller
│   │   ├── virtual_joystick.gd       # Drag-to-move virtual joystick (optional)
│   │   └── virtual_joystick.gd.uid
│   │
│   └── obstacles/
│       ├── fixed_block/
│       │   ├── fixed_block.gd        # Static solid obstacle
│       │   └── fixed_block.tscn
│       ├── shifting_block/
│       │   ├── shifting_block.gd     # Solid obstacle moving via Tween
│       │   └── shifting_block.tscn
│       ├── exit_point/
│       │   ├── exit_point.gd         # Area2D goal with occupancy detection & color swap
│       │   └── exit_point.tscn
│       ├── signal_gate/
│       │   ├── signal_gate.gd        # Node2D managing StaticBody2D gate + Area2D switch
│       │   └── signal_gate.tscn
│       └── danger_zone/
│           ├── fixed_danger_zone.gd    # Static lethal area (triggers Game Over)
│           ├── fixed_danger_zone.tscn
│           ├── shifting_danger_zone.gd # Patrolling lethal area
│           ├── shifting_danger_zone.tscn
│           ├── timed_danger_zone.gd    # Pulsing on/off lethal area
│           └── timed_danger_zone.tscn
│
├── prototype/
│   ├── prototype.tscn                # Gameplay scene (GameLauncher, Line2D, Env)
│   └── line_2d.gd                    # Connects all active player nodes dynamically
│
└── game_launcher/
    └── game_launcher.gd              # Orchestrates scene instantiation, camera, and win/fail rules
```

---

## 4. Level Data Schema (`levels_data/world_X/level_X_Y.json`)

Levels are authored in standard JSON loaded at runtime:

```json
{
  "w": [[0, 0], [1000, 600]],
  "p": [[200, 250], [200, 450]],
  "e": [[850, 200], [850, 450]],
  "o": {
    "fb": [[400, 250], [400, 400], [600, 200], [600, 450]],
    "sb": [[500, 320, 0]],
    "sg": [[700, 300, 300, 450]],
    "fd": [],
    "sd": [],
    "td": [[500, 320]]
  }
}
```

### Key Reference

| Key | Format | Type | Description |
|---|---|---|---|
| `w` | `[[left, top], [right, bottom]]` | `TwoPointPosition` | Playable arena bounding box. Used to construct border walls and set camera limits. |
| `p` | `[[x1, y1], [x2, y2], ...]` | `Array[SinglePointPosition]` | Initial spawn coordinates for $N$ player avatars. |
| `e` | `[[x1, y1], [x2, y2], ...]` | `Array[SinglePointPosition]` | Coordinates for $N$ exit points. |
| `o.fb` | `[[x, y], ...]` | `Array[SinglePointPosition]` | Fixed blocks (static solid obstacles). |
| `o.sb` | `[[x, y, d], ...]` | `Array[SinglePointPosition]` | Shifting blocks (moving solid obstacles). `d`: `0 = vertical`, `1 = horizontal`. |
| `o.sg` | `[[bx, by, sx, sy], ...]` | `Array[SignalGateData]` | Signal gates. `bx, by` = Gate block position; `sx, sy` = Switch trigger position. |
| `o.fd` | `[[x, y], ...]` | `Array[SinglePointPosition]` | Fixed danger zones (static lethal areas). |
| `o.sd` | `[[x, y, d], ...]` | `Array[SinglePointPosition]` | Shifting danger zones (moving lethal areas). `d`: `0 = vertical`, `1 = horizontal`. |
| `o.td` | `[[x, y], ...]` | `Array[SinglePointPosition]` | Timed danger zones (pulsing lethal areas). |

> **Note on Directions:** In both `sb` (shifting blocks) and `sd` (shifting danger zones), `d = 0` indicates vertical motion, and `d = 1` indicates horizontal motion.

---

## 5. Architectural Components & Mechanics

### 5.1 Game Manager (`game_manager/game_manager.gd`)
Registered as an Autoload singleton (`GameManager`):
- Tracks `current_world` and `current_level`.
- Resolves level file paths dynamically: `res://levels_data/world_%d/level_%d_%d.json`.
- **Persistent Disk Saving (`user://save_data.json`):**
  - Targets Android internal storage sandbox (`user://`) without requiring additional Android storage permissions.
  - Automatically loads on launch via `load_progress()` in `_ready()`.
  - Persists `_completed_levels` and `_unlocked_levels` to disk immediately upon level completion via `complete_level()`.
  - Includes self-healing integrity check on load to guarantee unlocked progression consistency.
- **Progression Locking:**
  - `is_level_unlocked(world, level)`: Verifies whether a stage is accessible. Higher levels cannot be played until previous levels are completed.
  - `is_world_unlocked(world)`: World $W > 1$ remains locked until the final level of World $W-1$ is completed and Level $(W, 1)$ is unlocked.
  - `load_level(world, level)`: Enforces level unlock check; prevents unauthorized level access.
- `load_level(world, level)`: Transitions to `prototype.tscn` to play the selected level if unlocked.
- `restart_current_level()`: Reloads the active level.
- `get_next_level_info()` / `get_next_level_for(world, level)`: Checks if next level exists in current world or next world.
- `load_next_level()`: Seamlessly transitions to the next available unlocked level.
- Navigation helpers: `go_to_level_select()`, `go_to_main_menu()`.

### 5.2 Game Launcher (`game_launcher/game_launcher.gd`)
Root orchestrator of gameplay inside `prototype.tscn`:
1. **Reads JSON:** Fetches data via `GameManager.get_current_level_json_data()`.
2. **Dialogs Overlay:** Instantiates `GameDialogs` as a `CanvasLayer` (layer 10) so modals remain fixed on screen.
3. **Walls Construction:** Generates 4 boundary walls sized and positioned to `levelData.windowSize`.
4. **Player Spawning:** Dynamically instantiates $N$ player scenes based on `"p"`.
5. **Camera Setup & Cycling:** Attaches `Camera2D` to player 1, sets limits to arena bounds, and cycles focus between players upon pressing `Tab`.
6. **Connecting Line:** Binds all player nodes to `Line2D` to draw the enclosing polygon.
7. **Win Condition:** Verifies all exit points are occupied by unique players. On completion, disables player movement and presents the Level Complete dialog.
8. **Loss Condition:** On contact with any danger zone, disables player movement and presents the Game Over dialog.

### 5.3 UI & Screen Flows
- **Homepage (`screens/main_menu/`):**
  - "Play" button -> transitions to Level Select screen.
  - "Exit" button -> quits application.
- **Level Select (`screens/level_select/`):**
  - Grouped by World 1 and World 2.
  - Clicking any level tile passes world and level number to `GameManager.load_level(world, level)`.
  - "< Back" button returns to Homepage.
- **In-Game Modals (`game_components/ui/game_dialogs.tscn`):**
  - **Game Over Dialog:** "Retry" (restarts level if lives > 0; opens refill consent dialog if 0 lives), "Levels" (level select), "Home" (main menu), plus live energy cell status and "⚡ REFILL ALL 5 (WATCH AD) ⚡" button.
  - **Level Complete Dialog:** "Next Level" (loads next stage), "Retry", "Levels", "Home".
  - **Lives Refill Dialog (`game_components/ui/lives_refill_dialog.tscn`):** Consent popup prompt asking the player to watch a rewarded ad to recharge all 5 lives immediately.

### 5.4 Lives & Energy Recovery System (`game_manager/lives_manager.gd`)
Registered as an Autoload singleton (`LivesManager`):
- **Starting & Maximum Lives:** Player begins with 5 energy cells (max 5).
- **Consumption on Level Start:** On each level start (entering or retrying a chamber), 1 life is deducted. Failing a level does not deduct additional lives.
- **Auto-Recovery Timer:**
  - Whenever lives fall below 5, a 5-minute (300 seconds) recovery countdown starts.
  - Every 5 minutes, 1 energy cell is restored automatically until reaching 5.
  - Time elapsed while the game application is closed is automatically calculated and credited upon launch.
- **AdMob Rewarded Refill:**
  - Users can restore all 5 energy cells instantly at any time via Rewarded Ads.
  - Per AdMob policy and UX requirements, a dedicated user consent popup (`LivesRefillDialog`) is shown first.
  - Upon user consent and successful ad completion, all 5 lives are refilled immediately.

### 5.5 AdMob Integration (`admob_manager/admob_manager.gd`)
Registered as an Autoload singleton (`AdMobManager`):
- Uses Google Mobile Ads SDK through the Poing Studios Godot AdMob plugin (`addons/admob`).
- Android App ID configured in Project Settings: `ca-app-pub-8757366923362108~8548308814`.
- **Test vs. Production Modes**:
  - **Development Mode (`is_test_mode = true` or debug builds)**:
    - Uses Google's official safe test ad unit IDs (`ca-app-pub-3940256099942544/5224354917`).
    - Inside Godot editor: Uses the built-in Poing Studios UI mock player.
    - Prevents policy strikes and accidental self-clicks during local testing.
  - **Deployment / Production Mode (`is_test_mode = false`)**:
    - Configure production rewarded ad unit ID under `ProjectSettings -> admob/rewarded/ad_unit_id` or `project.godot`.
    - Set `admob/general/test_mode = false` in `project.godot` (or export preset).
- Preloads rewarded ads on startup and automatically re-caches after each dismissal.
- Full support for mobile runtime, in-editor mock testing, and desktop fallback simulation.

### 5.6 Game Components Reference
- **Player (`game_components/player/`):** `CharacterBody2D` (32×32) moving with normalized direction * 300.0 px/s.
- **Line2D (`prototype/line_2d.gd`):** Dynamic polygon connecting all active avatars.
- **Exit Points (`game_components/obstacles/exit_point/`):**
  - Size: 50×50 px.
  - Dark teal/green base when unoccupied, turns bright cyan with accelerated core pulse when a player is completely inside the pad. Triggers level completion when all distinct players are inside their respective exit points.
- **Signal Gate (`game_components/obstacles/signal_gate/`):**
  - Gate block (20×50, solid purple).
  - Remote switch (20×20, green). Stepping on the switch opens the gate (disables collision).
- **Danger Zones (`game_components/obstacles/danger_zone/`):**
  - Red hazards triggering Game Over on player collision.
  - Fixed, shifting (tween patrol), and timed (2s active / 2s inactive cycle).

---

## 6. Developer Guidelines for Future Extensions

### Adding New Worlds and Levels
1. Create a new folder under `res://levels_data/world_X/`.
2. Add JSON files matching the pattern `level_X_Y.json` (e.g. `level_3_1.json`).
3. Add a corresponding button in `screens/level_select/level_select.tscn` connecting to `_on_level_selected(X, Y)`.
4. `GameManager.get_next_level_info()` will automatically detect and link levels across worlds.

### Adding New Obstacles
1. Create scene and script under `res://game_components/obstacles/<new_obstacle>/`.
2. Register path in `util/file_names.gd`.
3. Add data class or array in `game_data_manager/sub_classes/level_data.gd`.
4. Parse in `game_data_manager/level_data_parser.gd`.
5. Spawn in `game_launcher/game_launcher.gd`.

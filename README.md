# LAST ONE STANDING

A complete 3D mobile-portrait survival game for **Slapjam #4: Monthly AI Game Jam** (theme: **10 SECONDS**), built with **Godot 4.8 / GDScript** and the **GL Compatibility** renderer.

---

## Game Premise

You are one of **20 contestants** in a mysterious survival playground. A giant robotic doll counts down from **10** with her back turned. When she counts, you may run. When she turns around for **3 seconds**, you must freeze. Move beyond the permitted threshold during red light and you are eliminated. Reach the finish line and outlast 19 AI contestants to become the **Last One Standing**.

Cinematic intro with typewriter narration, skip button, 5 distinct AI personality types, local finite-state / utility decision-making, procedural 3D characters and audio, touch + keyboard controls, and mobile portrait 720 × 1280 layout.

---

## How to Run

1. Install **Godot 4.8** (standard or Flatpak).
2. Open `project.godot` in Godot.
3. Press **F5** to play from the main menu.
4. For Web export: install the Godot 4.8 export templates, then **Project → Export → Web (Single-threaded)** to `export/web/index.html`.

No external assets, plugins, internet connection, or C# are required at runtime. All meshes, animations, and audio are generated procedurally in GDScript.

---

## Controls

| Action | Touch / Mouse | Keyboard |
| --- | --- | --- |
| Move | Virtual joystick (lower left) | `WASD` or Arrow keys |
| Sprint | Hold **RUN** (lower right) while moving | Hold `Shift` (optional; joystick/keyboard alone moves at base speed) |
| Pause | **❚❚** button (top right) | `Esc` (via UI) |
| Skip intro | **SKIP »** | Click/tap |

- **RUN** is a sprint modifier: it increases speed from 4.8 to 6.2 units/s while you provide directional input.
- During **RED LIGHT**, release all movement immediately; deceleration takes ~0.4s and is covered by the brief doll turn grace period.

---

## Game Rules & Timing

| Parameter | Default | Configurable in |
| --- | --- | --- |
| Green light duration | **10.0 s** | `GameManager.green_duration` / `PhaseManager.green_duration` |
| Red light duration | **3.0 s** | `GameManager.red_duration` / `PhaseManager.red_duration` |
| Movement violation threshold | **0.035 units / physics tick** | `EliminationManager.DEFAULT_THRESHOLD` |
| Contestants | **1 player + 19 NPCs** | `GameController._spawn_contestants()` |
| Track length | **132 units** (≈3 successful green lights to finish with sprint) | `GameController.finish_line_z` |

- Green light counts down **10 → 1** with ticking during the last 3 seconds.
- The doll rotates her head/body to face away on green and snaps toward the contestants on red, with a warning alarm and red HUD tint.
- Eliminated contestants stay on the field in a fallen pose and are tinted dark red.
- Idle animations and head bobbing never trigger elimination: only actual horizontal world-space displacement is measured.

---

## AI Contestants (19 NPCs)

Each NPC has an individual name, speed, risk tolerance, reaction time, freeze accuracy, early-stop margin, lateral bias, and panic level. Five personality archetypes are distributed across the roster:

1. **Speedster** – high speed, aggressive bursts, takes risks, slower to react.
2. **Cautious** – slow, stops early, high freeze accuracy, low elimination risk.
3. **Strategist** – watches the countdown, times stops efficiently, fast reactions.
4. **Panicked** – variable reaction delays, stumbles, escalates after pressure.
5. **Opportunist** – adapts pace based on progress, mimics successful early stops.

Decision logic lives in `scripts/npc_ai.gd` (finite-state + utility scoring) and `scripts/npc_controller.gd`. No network or external AI API calls occur during gameplay.

---

## Project Structure

```
LAST_ONE_STANDING/
├── project.godot                 # 720x1280 portrait, GL Compatibility, autoloads, input map
├── export_presets.cfg            # Web single-threaded export preset
├── icon.svg
├── scenes/
│   ├── main_menu.tscn            # Title, Play, How to Play, Settings, Credits
│   ├── intro.tscn                # Cinematic intro, typewriter narration, doll, 20 entrants
│   ├── game.tscn                 # World, camera, phase manager, gameplay HUD & results panels
│   ├── player.tscn               # Human contestant
│   ├── npc.tscn                  # AI contestant
│   ├── doll.tscn                 # Giant robotic doll + platform + tree
│   └── results.tscn              # Standalone results screen
├── scripts/
│   ├── game_manager.gd           # Autoload: phase/timing/state/statistics
│   ├── audio_manager.gd          # Autoload: procedural synthesized SFX & music, volumes
│   ├── character_builder.gd      # Procedural stylized humanoid meshes + animations
│   ├── game_controller.gd        # World construction, spawning, input, game loop
│   ├── phase_manager.gd          # Exact 10s green / 3s red cycle & countdown ticks
│   ├── player_controller.gd      # Smooth movement, collision, elimination, finish
│   ├── npc_controller.gd         # NPC FSM, movement, animation, elimination
│   ├── npc_ai.gd                 # Personality configuration & utility decisions
│   ├── doll_controller.gd        # Dramatic head turn, count/scan poses
│   ├── elimination_manager.gd    # Movement-threshold violation checks
│   ├── camera_controller.gd      # Portrait-friendly follow framing
│   ├── ui_manager.gd             # HUD & results formatting
│   ├── main_menu.gd              # Menu interactions
│   ├── intro_controller.gd       # Cinematic camera + typewriter
│   └── results_controller.gd     # Standalone results screen logic
├── ui/                           # Modular UI scene components
├── assets/                       # Organized asset directories (procedural, no external files needed)
├── export/web/                   # HTML5 browser build
├── tests/                        # Headless automated test harnesses
└── ITCH_IO_SUBMISSION.md         # Itch.io copy, controls, credits, cover concept
```

---

## Audio

`AudioManager` synthesizes all sound at runtime into `AudioStreamWAV` resources (no missing files, no autoplay dependency failures):

- **Background music:** 3 looping tracks (menu, tense intro, gameplay)
- **Environmental / action soundscape:** looping eerie wind + low drone, crowd murmur that fades with survivors, doll mechanical servo turn with clunk, typewriter/key clicks during intro narration, heavier player sprint footfalls vs. normal steps, layered distant NPC running footsteps
- **Countdown:** 10 distinct robotic number calls (10→1), urgent ticks in the last 3 seconds, green-light GO chirp, red-light warning alarm
- **Outcomes:** elimination burst + dramatic impact sting, victory fanfare, game-over descend, UI button clicks

Music and SFX volumes are adjustable in **Settings** on the main menu.

---

## Testing

Automated headless tests live in `tests/`:

```bash
godot --headless --path . -s tests/test_game.gd      # core loop, 19 NPCs, 10s/3s timing, elimination
godot --headless --path . -s tests/test_victory.gd   # full 3-cycle win by reaching finish line
godot --headless --path . -s tests/test_scenes.gd    # menu, intro, keyboard, pause
godot --headless --path . -s tests/test_assets.gd    # all .tscn / .gd / icon resources load
godot --headless --path . -s tests/test_audio.gd     # music, SFX, ambience & countdown voices
```

Latest results: **all 6 suites pass (85 checks, 0 failures, 0 runtime errors)** — see `TEST_RESULTS.md`.
The single-threaded Web export in `export/web/` was verified in headless Chrome with WebGL 2 (0 console errors; menu, intro, HUD, and joystick movement confirmed). Upload `LAST_ONE_STANDING_web.zip` to itch.io as an HTML5 game.

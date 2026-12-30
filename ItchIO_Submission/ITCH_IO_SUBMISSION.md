# ITCH.IO SUBMISSION PACKAGE — LAST ONE STANDING

## Game Title
**LAST ONE STANDING**

## Short Description (itch.io sidebar / card)
A 10-second Red Light, Green Light 3D survival game. Sprint while the giant doll counts to 10, freeze when she turns, and outlast 19 AI contestants.

## Full Itch.io Description

**Theme: 10 SECONDS — Slapjam #4**

> "Welcome, contestants. When the doll counts, you may run. But when she turns around, you MUST freeze. Every ten seconds, your fate will be decided. Only ONE contestant can win."

You enter a dark, atmospheric playground with 19 other contestants. A giant robotic girl stands with her back to you, counting down from **10**. You have exactly those ten seconds to run toward the finish line — then she snaps around for **3 seconds**. If you are still moving, you are eliminated.

Nineteen AI contestants each think for themselves: speedsters take reckless bursts, cautious players stop early, strategists time the countdown, panicked runners stumble under pressure, and opportunists adapt to the crowd. Every run is different.

Survive multiple 10-second cycles, dodge the doll's gaze, and cross the finish line to become **THE LAST ONE STANDING**.

### Features
- 3D mobile-portrait survival gameplay (720 × 1280)
- Central 10-second countdown mechanic with ticking finale
- 19 autonomous AI contestants with 5 distinct personality archetypes
- Giant animated robotic doll with dramatic turn and scanning
- Stylized, non-gory elimination effects
- Touch virtual joystick + RUN sprint button + WASD / arrow keys
- Cinematic intro with typewriter narration and skip option
- Full procedural soundscape: 3 music loops, robotic 10→1 countdown, doll servo turn, typewriter clicks, wind/drone ambience, crowd murmur, sprint/normal/distant footsteps, elimination stings, victory/game-over themes, with volume settings
- Pause, Retry, Game Over, and Victory screens with survival stats

## Instructions
1. Click **PLAY**, watch (or skip) the introduction.
2. On **GREEN LIGHT**, move toward the finish line before the 10-second countdown reaches zero.
3. On **RED LIGHT**, release all movement immediately and stay still for 3 seconds.
4. Repeat until you cross the finish line. Moving during red light eliminates you.
5. Win by reaching the finish line (or being the last survivor and finishing).

## Controls
- **Move:** Virtual joystick (lower-left) or `WASD` / Arrow keys
- **Sprint:** Hold **RUN** (lower-right) while providing directional input
- **Pause:** **❚❚** button (top-right)
- **Skip intro:** **SKIP »** button

## Credits
- **Design, code, procedural 3D models, procedural audio:** Built for Slapjam #4: Monthly AI Game Jam
- **Engine:** Godot 4.8 (GDScript, GL Compatibility renderer)
- **AI Tools Used:** OpenCode (AI coding agent) for architecture, GDScript implementation, automated headless testing, and documentation; procedural generation for meshes, animations, and synthesized audio
- **External art/audio assets:** None — everything is generated in-engine

## ZIP Contents
Place the exported HTML5 files at the **root** of the ZIP:
```
index.html
index.js
index.wasm
index.pck   (or embedded in wasm)
index.svg / favicon.png
... (additional Godot Web export files)
```
Upload the ZIP in itch.io's **HTML5 game** project settings; itch.io will embed `index.html` directly. Set the game viewport to **720 × 1280 portrait** and enable "Mobile friendly".

## Suggested Screenshots
1. **Main Menu** — dark crimson title over atmospheric background with Play/How to Play/Settings/Credits.
2. **Cinematic Intro** — giant doll towering over the field as 20 green-uniformed contestants enter; typewriter narration.
3. **Green Light (10)** — HUD showing "GREEN LIGHT / 10", movement joystick & RUN controls, 20 contestants rushing forward.
4. **Red Light (FREEZE!)** — doll turned toward the runners, red warning tint, fallen contestants with "ELIMINATED!" labels.
5. **Victory** — "YOU ARE THE LAST ONE STANDING" with survival stats.

## Cover-Art Concept
A vertical 315 × 500 portrait poster: a towering robotic doll silhouetted against a blood-red spotlight with a giant glowing **"10"** countdown display; below her, a sea of tiny green-uniformed contestants frozen mid-stride on a dark playground track, one highlighted with a golden arrow. Bold title **LAST ONE STANDING** in distressed white/red lettering, tagline *"TEN SECONDS TO MOVE. ONE CHANCE TO SURVIVE."*

## Verification & Known Limitations
- **Verified:** HTML5 single-threaded Web export (`export/web/`) runs in Chrome with WebGL 2 with 0 console errors; menu, intro, HUD, phase cycle, and virtual joystick movement confirmed. `LAST_ONE_STANDING_web.zip` has `index.html` at the ZIP root.
- **Automated tests:** 85 headless checks across 6 suites pass with 0 failures (see `TEST_RESULTS.md`).
- Progress is single-run (no persistent high-score save between sessions).
- Audio starts after the first user gesture, respecting browser autoplay restrictions.

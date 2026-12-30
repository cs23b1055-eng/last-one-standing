# Test Results — LAST ONE STANDING

All tests were run with Godot `4.8.stable.flathub.6b1d9928d` on Linux, headless (`--headless --path . -s tests/<file>.gd`).

## Automated Headless Suites

| Suite | Checks | Result | Coverage |
| --- | --- | --- | --- |
| `tests/test_game.gd` | 22 | **22 passed, 0 failed** | 19 NPCs + player + doll spawned; 20 total contestants; starts GREEN at 10.0s; player & doll animation players; green-light movement & progress; NPC autonomy; RED after 10s & doll turn; second GREEN after 3s & doll turn away; survival while still; NPC red-light eliminations; successful green-phase tracking; player elimination on red-light movement; Game Over panel |
| `tests/test_victory.gd` | 7 | **7 passed, 0 failed** | Full 3-cycle run to finish line, sprint modifier, victory state, victory panel, victory stats |
| `tests/test_scenes.gd` | 13 | **13 passed, 0 failed** | Main menu (Play/How To Play/Settings/Credits, panels), cinematic intro (Skip, typewriter narration, 20 contestants, giant doll), keyboard WASD/Arrow movement, pause panel |
| `tests/test_input.gd` | 13 | **13 passed, 0 failed** | Joystick lower-left & RUN lower-right placement, `InputEventScreenTouch`/`ScreenDrag` joystick mapping, RUN sprint speed boost & release, pause/resume, scene restart/retry, standalone results screen |
| `tests/test_assets.gd` | 33 resources | **0 load errors** | Every `.tscn`, `.gd`, and `icon.svg` loads cleanly |
| `tests/test_audio.gd` | 30 | **30 passed, 0 failed** | 3 looping music tracks, 2 looping ambience layers, 14 SFX streams (servo, typewriter, heavy/distant footsteps, elimination sting, etc.), 10 robotic countdown voices, playback & volume paths |

**Total: 85 checks passed, 0 failed, 0 script/runtime errors.**

## Web Build Verification

Export preset: `Web` (`export_presets.cfg`), **single-threaded**, `GL Compatibility` renderer, `script_export_mode=2` (binary tokens), export path `export/web/index.html`.

Command:
```bash
godot --headless --path . --export-release "Web" export/web/index.html
```
Export succeeded, producing `index.html`, `index.js`, `index.wasm` (32,012,415 bytes), `index.pck`, and icons in `export/web/`.

Actual browser verification (not assumed): served `export/web/` over local HTTP and loaded in headless Google Chrome 148 with SwiftShader WebGL 2:
- Console log: `Godot Engine v4.8.stable.official...`, `OpenGL ES 3.0 (WebGL 2.0) - Compatibility`, `Emscripten 6.0.12, single-threaded, no GDExtension support.`
- **0 console errors, 0 page errors** across menu → intro → gameplay → movement → phase cycle, with the full expanded procedural soundscape (music, wind/drone, crowd, robotic count, servo, typewriter, footsteps, stings) active.
- Screenshots verified via OCR: main menu ("LAST ONE STANDING", "PLAY", "How To Play", "Settings", "Credits"), intro ("SKIP »", typewriter "Welcome, contestants..."), gameplay HUD ("10", "RUN! | Round 1", "Alive: 20/20", "0% to finish"), and after dragging the virtual joystick ("9% to finish" — movement confirmed).

## Itch.io ZIP

`LAST_ONE_STANDING_web.zip` (and `export/LAST_ONE_STANDING_web.zip`) contains all 9 HTML5 export files with `index.html` at the ZIP root, ready for itch.io's HTML5 embed player.

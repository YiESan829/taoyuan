# 桃源深处有人家 · 萝萝山单人版（Godot 4 Android Native Design Spec）

## 1. Intent & Why
Build a high-performance, 100% offline **Android native** cozy Chinese ink-and-watercolor pastoral game inspired by《桃源深处有人家》for personal use. Moving from the browser prototype to a native Godot 4 engine gives hardware-accelerated Vulkan/GLES3 rendering, custom GLSL shaders, smooth mobile touch gestures (pan, pinch-zoom, drag-sweep planting/harvesting), low battery footprint, and native offline local storage—all stored cleanly in `YiESan829/taoyuan`.

## 2. Goals, Non-Goals & Anti-Goals
- **Goals**:
  - Silky 60–120fps Android native gameplay using **Godot 4.8-stable** (`mobile` Vulkan renderer with automatic OpenGL ES 3 fallback).
  - Authentic Qing-Lü Shan-Shui (青绿山水) hand-painted watercolor aesthetic: custom painted PNG art assets + custom GLSL shaders (foliage wind sway, animated peach creek ripples, warm xuan-paper grain & day-night tinting, night lantern bloom) + GPU particles (falling peach petals, chimney smoke, night fireflies).
  - Complete cozy simulation loop: 12 terraced farm plots (tap & finger-drag sweep to plant/water/harvest), 4 production workshops with queues, 6-dish farm kitchen, 3 rotating villager orders + visiting gate guests, 6×4 freeform courtyard decoration system with comfort bonuses, and 6 roaming expressive Radish Spirits (`小萝卜人`) with tap dialogue & affection gifts.
  - 100% offline local persistence (`user://save_v1.json`) with atomic write protection and offline elapsed-time growth catch-up (up to 4 hours).
  - Verified headless Godot 4 unit tests + real installable Android **`.apk`** export (tested locally with Godot CLI + pre-installed Android SDK, plus automated GitHub Actions `.apk` build workflow).
- **Non-Goals**:
  - No online accounts, cloud sync, monetization, ads, or multiplayer.
  - No heavy 3D world (stays faithful to《桃源深处有人家》's 2.5D hand-painted hillside scroll).
- **Anti-Goals**:
  - Missing/tofu Chinese characters (must bundle a CJK font inside `res://assets/fonts/`).
  - Tiny desktop-sized buttons impossible to tap on a phone screen (all touch targets >= 48dp, safe-area inset aware).
  - Unverified broken Godot scripts or unbuildable Android export presets.

## 3. Approaches Considered
1. **Godot 4 (Mobile Vulkan/GLES3, GDScript + GLSL shaders)** — *Selected*. True C++ native game engine with built-in Y-sorting, `GPUParticles2D`, custom `.gdshader` support, plain-text `.tscn`/`.gd` format ideal for code-first authoring, and direct Android `.apk` export via official templates + GitHub Actions.
2. **Flutter + Flame (Impeller Vulkan)** — Strong code-first mobile UI and pre-installed SDK, but lacks a dedicated game engine scene/shader/particle pipeline.
3. **Rust + Bevy** — Top desktop performance, dropped because Android touch/UI/packaging ergonomics lag behind Godot 4.
4. **Unity 2D URP** — Closest to original commercial game, dropped because Unity Editor cannot compile or verify headlessly in this environment.

## 4. Architecture & Repo Layout
Keep the existing web prototype untouched (or cleanly linked) and place the native Godot 4 project under `godot/`:
- `godot/project.godot` — Landscape `1280×720` (`canvas_items` stretch, `expand` aspect), Mobile renderer, touch-from-mouse emulation disabled cleanly in favor of dedicated multi-touch gestures, bundled CJK theme font.
- `godot/scripts/core/game_data.gd` — Static catalog of crops, workshops, recipes, decorations, radish spirits, villagers, and level curve.
- `godot/scripts/core/game_state.gd` — Pure deterministic simulation engine (no scene tree coupling) with full farming, workshop, cooking, order/guest, courtyard comfort, radish affection, tick/offline catch-up, and JSON save/load.
- `godot/scripts/autoload/game_manager.gd` — Autoload singleton owning live `GameState`, auto-save timer, signals (`state_changed`, `level_up`, `toast_requested`, `radish_spoke`), and procedural pentatonic `AudioStreamGenerator` SFX (`audio_manager.gd`).
- `godot/scripts/world/` —
  - `camera_controller.gd`: Smooth 1-finger pan (when not sweeping plots), 2-finger pinch-zoom (`0.8x–1.7x`), inertia damping, world bounds clamping.
  - `world_scene.gd`: Qing-Lü Shan-Shui parallax backdrop + dynamic `CanvasModulate` day/dusk/night lighting + animated creek + interactive buildings (`农家灶台`, `山间工坊`, `蒲公英驿站`) + 12 terraced plots with finger-drag sweep + 6×4 Y-sorted courtyard + roaming Radish Spirit nodes + GPU particle emitters (`GPUParticles2D`).
- `godot/scripts/ui/` — Mobile-first traditional Xuan-paper HUD (top status bar, bottom thumb-friendly seed/harvest bar & function dock, scrollable bottom-sheet/modal drawers for Workshops, Kitchen, Orders & Guests, Courtyard Decorate toolbar, Warehouse & Radish Roster, Level-Up banner, Settings/Reset).
- `godot/shaders/` —
  - `wind_sway.gdshader` (gentle sinusoidal sway for peach trees, bamboo, ripe crops)
  - `water_ripple.gdshader` (animated jade mountain stream & lotus pond ripples)
  - `paper_atmosphere.gdshader` (subtle warm xuan-paper texture & vignette overlay)
- `godot/assets/sprites/` — Custom hand-painted watercolor PNG assets (transparent-background sprites & painted mountain vista) + clean procedural vector/image fallbacks.
- `godot/tests/test_game_state.gd` — Headless Godot 4 CLI automated test runner (`godot --headless --script res://tests/test_game_state.gd`).
- `godot/export_presets.cfg` & `.github/workflows/android-apk.yml` — Automated Android `.apk` build producing downloadable APK artifacts on GitHub Actions, plus local verification with Godot 4.7.2 + Android SDK.

## 5. Calls Made for Your Review
- **Orientation**: **Landscape** (`1280×720` expanding cleanly to modern 20:9 phone screens), matching《桃源深处有人家》so the full hillside, terraced fields, workshops, and courtyard breathe horizontally.
- **Godot Version**: **Godot 4.7.2-stable** (latest stable patch with full official Linux binary + Android export templates on GitHub Releases).
- **Repo Placement**: Placed in `godot/` inside `YiESan829/taoyuan` (keeping the web version intact at root or `web/` so nothing already built is lost).
- **Audio & Font**: Bundled open-source Chinese font (`wqy-zenhei.ttc` / Noto CJK subset) + zero-asset procedural pentatonic guzheng/chime SFX via `AudioStreamGenerator` so the APK stays compact and 100% offline.

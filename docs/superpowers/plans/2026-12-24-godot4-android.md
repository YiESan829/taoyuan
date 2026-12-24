# 桃源深处有人家 · 萝萝山（Godot 4.8-stable Android Native）Implementation Plan

**Goal:** Build a complete, offline, high-performance Godot 4.8-stable native Android game with hand-painted watercolor sprites, custom GLSL shaders, multi-touch controls, headless unit tests, and an automated Android APK build pipeline in `YiESan829/taoyuan`.

**Architecture:** Clean separation inside `godot/` between static catalog (`scripts/core/game_data.gd`), pure deterministic simulation (`scripts/core/game_state.gd`), autoload manager + procedural pentatonic audio (`scripts/autoload/`), custom GLSL shaders (`shaders/`), hand-painted PNG art assets (`assets/sprites/`), interactive 2.5D watercolor world + touch camera (`scripts/world/`), and mobile-friendly Xuan-paper UI (`scripts/ui/`).

**Tech Stack:** Godot 4.8-stable (Mobile Vulkan / GLES3 fallback), GDScript, GLSL Shading Language (`.gdshader`), Android SDK 35/36, GitHub Actions.

**Spec:** `docs/superpowers/specs/2026-12-24-godot4-android-design.md`

## Tasks
1. **Toolchain & Project Foundation (`godot/project.godot`, `godot/export_presets.cfg`, font bundle)**
   - Install Godot `4.8-stable` Linux binary & export templates locally for headless validation and APK compilation.
   - Configure `project.godot` (Landscape 1280×720, `mobile` renderer, Android permissions none/offline, autoloads, bundled CJK font).
2. **Painted Watercolor Art & GLSL Shaders (`godot/assets/sprites/`, `godot/shaders/`)**
   - Generate high-craft watercolor landscape backdrop & transparent sprite assets (or cleanly alpha-keyed watercolor sprites for cottage, workshop mill, mountain gate, peach tree, pavilion, lotus pond, radish spirits).
   - Author `wind_sway.gdshader`, `water_ripple.gdshader`, and `paper_atmosphere.gdshader`.
3. **Core Data, Pure Simulation Engine & Headless Unit Tests (`godot/scripts/core/`, `godot/tests/`)**
   - Implement `game_data.gd` and `game_state.gd` (farming, workshops, kitchen, orders, visiting guests, courtyard decorations & comfort bonus, radish spirits, day-night cycle, offline catch-up, JSON save/load).
   - Verify with `godot --headless --path godot --script res://tests/test_game_state.gd`.
4. **Autoloads, Pentatonic Audio, World Scene, Touch Camera & Mobile UI (`godot/scripts/autoload/`, `godot/scripts/world/`, `godot/scripts/ui/`, `godot/scenes/main.tscn`)**
   - Implement `AudioManager` (`AudioStreamGenerator` pentatonic chimes), `GameManager` (auto-save + signals), `CameraController` (1-finger pan + 2-finger pinch-zoom + inertia), `WorldScene` (parallax watercolor sky/mountains, day-night tint, buildings, 12 terraced plots with drag-sweep, 6×4 Y-sorted courtyard, animated roaming Radish Spirits, GPU particle petals/smoke/fireflies), and `HudUi` (landscape mobile HUD + Xuan-paper scrollable modals + decorate toolbar + level-up banner).
   - Validate full scene load and script compilation via `godot --headless --path godot --quit`.
5. **Android APK Export & GitHub Actions CI (`.github/workflows/android-apk.yml`)**
   - Generate debug keystore, configure `export_presets.cfg`, build & verify real installable `taoyuan-android-debug.apk` locally with Godot 4.8-stable!
   - Add GitHub Actions workflow building & uploading APK artifact on pushes/PRs, commit & push branch to `YiESan829/taoyuan`, and open PR.

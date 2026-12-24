# 桃源深处有人家 · 萝萝山单人版 Implementation Plan

**Goal:** Build a self-contained, single-player Chinese watercolor pastoral farming, crafting, cooking, decoration, and radish-spirit simulation game inspired by 《桃源深处有人家》.

**Architecture:** Clean separation into pure game data (`src/data.js`), deterministic DOM-free simulation engine (`src/engine.js`) covered by Node.js unit tests (`tests/engine.test.js`), Web Audio pentatonic sound synthesizer (`src/audio.js`), painterly 2D Canvas Qing-Lü Shan-Shui world renderer (`src/renderer.js`), traditional paper-scroll UI controller (`src/ui.js`), and a build script (`scripts/build.js`) producing a single standalone `.html` artifact with zero external runtime dependencies.

**Tech Stack:** Vanilla ES6 JavaScript, HTML5 Canvas 2D, Web Audio API, Vanilla CSS, Node.js built-in test runner (`node --test`).

## Global Constraints
- 100% offline self-contained HTML artifact; no external font/image/audio CDN requests.
- Responsive layout supporting desktop side-pane and mobile screens cleanly.
- All UI copy in authentic, warm Chinese matching《桃源深处有人家》.
- Deterministic pure game engine with `localStorage` persistence and graceful corruption recovery.

## Tasks
1. **Game Catalog & Pure Engine (`src/data.js`, `src/engine.js`, `tests/engine.test.js`)**:
   - Define crops, workshops, recipes, decorations, radish spirits, villagers, and level curve.
   - Implement farming (plant, water, harvest, batch harvest, unlock plot), workshops, kitchen cooking, orders & visiting guests, courtyard decoration placement & comfort buffs, radish interaction, tick & offline catch-up, serialization.
   - Verify with `node --test tests/engine.test.js`.
2. **Pentatonic Audio & Watercolor World Renderer (`src/audio.js`, `src/renderer.js`)**:
   - Synthesize gentle guzheng/bamboo chime pentatonic SFX.
   - Render Qing-Lü Shan-Shui layered mountains, day-night sky cycle, falling peach petals, chimney smoke, stream ripples, terraced farm plots with drag-sweep interaction, interactive workshops/cottage/gate, courtyard decoration grid, and animated expressive radish spirits with speech bubbles.
3. **Cozy Chinese Scroll UI & Single-File Bundler (`src/styles.css`, `src/ui.js`, `scripts/build.js`)**:
   - Build HUD top bar, farming tool/seed dock, modal/drawer panels for Workshops, Kitchen, Orders & Guests, Courtyard Decorations, Warehouse & Radish Roster, and Level-Up celebration.
   - Bundle into self-contained HTML artifact and verify visually and interactively in the built-in browser.

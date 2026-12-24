#!/usr/bin/env node
'use strict';

const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(__dirname, '..');
const css = fs.readFileSync(path.join(ROOT, 'src/styles.css'), 'utf8');
const dataJs = fs.readFileSync(path.join(ROOT, 'src/data.js'), 'utf8');
const engineJs = fs.readFileSync(path.join(ROOT, 'src/engine.js'), 'utf8');
const audioJs = fs.readFileSync(path.join(ROOT, 'src/audio.js'), 'utf8');
const rendererJs = fs.readFileSync(path.join(ROOT, 'src/renderer.js'), 'utf8');
const uiJs = fs.readFileSync(path.join(ROOT, 'src/ui.js'), 'utf8');

const html = `<!DOCTYPE html>
<html lang="zh-CN">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <title>桃源深处有人家 · 萝萝山单人版</title>
  <link rel="icon" href="data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 64 64'><circle cx='32' cy='32' r='28' fill='%23fbf5e7' stroke='%233c7c68' stroke-width='4'/><text x='32' y='43' font-size='32' text-anchor='middle'>🌸</text></svg>" />
  <meta name="description" content="青绿国风田园经营单人游戏：在萝萝山耕种梯田、运转工坊、下厨招待食客、装扮庭院并与小萝卜人相伴。" />
  <style>
${css}
  </style>
</head>
<body>
  <div class="taoyuan-app">
    <canvas id="game-canvas" aria-label="桃源深处有人家互动山村画卷"></canvas>

    <!-- Top Status HUD -->
    <header class="hud-top">
      <div class="hud-group">
        <div class="scroll-pill level-badge" title="桃源等级与经验">
          <span class="seal-lv" id="hud-level-seal">Lv.1</span>
          <div class="lv-meta">
            <span class="lv-title">萝萝山</span>
            <div class="xp-track"><div class="xp-fill" id="hud-xp-fill"></div></div>
          </div>
          <span class="stat-sub" id="hud-xp-text">0/55</span>
        </div>
        <div class="scroll-pill" title="铜钱">
          <span>🪙</span>
          <span class="stat-val" id="hud-coins">55</span>
          <span class="stat-sub">文</span>
        </div>
        <div class="scroll-pill" title="庭院舒适度：越高订单铜钱加成越高">
          <span>🌸</span>
          <span class="stat-val" id="hud-comfort">33</span>
          <span class="stat-sub" id="hud-comfort-bonus">+5%</span>
        </div>
      </div>

      <div class="hud-group">
        <div class="scroll-pill">
          <span>🌤️</span>
          <span id="hud-shichen">第1日 · 辰时</span>
        </div>
        <button class="icon-btn" id="btn-speed" title="切换时光流速">1x</button>
        <button class="icon-btn" id="btn-mute" title="开关音效">🔊</button>
        <button class="icon-btn" id="btn-settings" title="手记与存档">📜</button>
      </div>
    </header>

    <!-- Courtyard Decorate Floating Bar -->
    <div class="deco-banner" id="deco-banner" role="toolbar" aria-label="庭院装扮栏"></div>

    <!-- Toast Notifications -->
    <div class="toast-stack" id="toast-stack" aria-live="polite"></div>

    <!-- Bottom Action Dock -->
    <footer class="hud-bottom">
      <div class="dock-panel" aria-label="耕种工具与种子栏">
        <button class="harvest-all-btn" id="btn-harvest-all">🌾 一键收割</button>
        <div id="seed-bar" style="display:flex;gap:6px;align-items:center;"></div>
      </div>

      <nav class="dock-panel" aria-label="桃源功能栏">
        <button class="nav-btn" id="nav-workshop">
          <span class="badge-dot" id="badge-workshop">0</span>
          <span class="nav-btn-icon">⚙️</span>
          <span class="nav-btn-label">工坊</span>
        </button>
        <button class="nav-btn" id="nav-kitchen">
          <span class="badge-dot" id="badge-kitchen">!</span>
          <span class="nav-btn-icon">🍳</span>
          <span class="nav-btn-label">灶台</span>
        </button>
        <button class="nav-btn" id="nav-orders">
          <span class="badge-dot" id="badge-orders">0</span>
          <span class="nav-btn-icon">📮</span>
          <span class="nav-btn-label">订单</span>
        </button>
        <button class="nav-btn" id="nav-deco">
          <span class="nav-btn-icon">🌸</span>
          <span class="nav-btn-label">装扮</span>
        </button>
        <button class="nav-btn" id="nav-bag">
          <span class="nav-btn-icon">🎒</span>
          <span class="nav-btn-label">仓房</span>
        </button>
      </nav>
    </footer>

    <!-- Paper-Scroll Modal Dialog -->
    <div class="modal-backdrop" id="modal-backdrop" role="dialog" aria-modal="true">
      <div class="scroll-modal">
        <div class="modal-header">
          <h2 class="modal-title" id="modal-title">桃源手记</h2>
          <button class="modal-close" id="modal-close" aria-label="关闭">✕</button>
        </div>
        <div class="modal-body" id="modal-body"></div>
      </div>
    </div>
  </div>

  <script>
${dataJs}
${engineJs}
${audioJs}
${rendererJs}
${uiJs}
  </script>
</body>
</html>
`;

const outPath = path.join(ROOT, 'index.html');
fs.writeFileSync(outPath, html, 'utf8');
console.log('Built standalone game:', outPath, '(' + Math.round(Buffer.byteLength(html) / 1024) + ' KB)');

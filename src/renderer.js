(function (root) {
  'use strict';

  const Data = root.TaoyuanData;
  const Engine = root.TaoyuanEngine;

  const WORLD_W = 1200;
  const WORLD_H = 720;

  // Farm 4x3 grid geometry in world space
  const FARM_ORIGIN_X = 112;
  const FARM_ORIGIN_Y = 392;
  const PLOT_W = 112;
  const PLOT_H = 66;
  const PLOT_GAP_X = 14;
  const PLOT_GAP_Y = 12;

  // Courtyard 6x4 grid geometry in world space
  const COURT_ORIGIN_X = 654;
  const COURT_ORIGIN_Y = 382;
  const TILE_W = 68;
  const TILE_H = 54;

  // Key interactive building hitboxes
  const BUILDINGS = {
    kitchen: { id: 'kitchen', x: 185, y: 215, w: 165, h: 120, label: '农家灶台' },
    workshop: { id: 'workshop', x: 435, y: 205, w: 185, h: 125, label: '山间工坊' },
    orders: { id: 'orders', x: 895, y: 215, w: 175, h: 125, label: '蒲公英驿站' }
  };

  function lerp(a, b, t) {
    return a + (b - a) * t;
  }

  function lerpColor(c1, c2, t) {
    const r = Math.round(lerp(c1[0], c2[0], t));
    const g = Math.round(lerp(c1[1], c2[1], t));
    const b = Math.round(lerp(c1[2], c2[2], t));
    return 'rgb(' + r + ',' + g + ',' + b + ')';
  }

  function getSkyPalette(timeOfDay) {
    // 0.0 midnight, 0.25 dawn, 0.5 noon, 0.75 dusk
    const keyframes = [
      { t: 0.0, top: [24, 38, 62], mid: [44, 66, 94], bot: [72, 96, 118], night: 0.85 },
      { t: 0.22, top: [92, 138, 152], mid: [188, 198, 184], bot: [246, 214, 182], night: 0.15 },
      { t: 0.45, top: [122, 178, 186], mid: [192, 222, 212], bot: [244, 238, 214], night: 0.0 },
      { t: 0.72, top: [110, 118, 148], mid: [218, 156, 132], bot: [248, 206, 162], night: 0.22 },
      { t: 0.86, top: [34, 48, 76], mid: [62, 74, 102], bot: [96, 98, 120], night: 0.72 },
      { t: 1.0, top: [24, 38, 62], mid: [44, 66, 94], bot: [72, 96, 118], night: 0.85 }
    ];
    let a = keyframes[0];
    let b = keyframes[keyframes.length - 1];
    for (let i = 0; i < keyframes.length - 1; i++) {
      if (timeOfDay >= keyframes[i].t && timeOfDay <= keyframes[i + 1].t) {
        a = keyframes[i];
        b = keyframes[i + 1];
        break;
      }
    }
    const span = Math.max(0.0001, b.t - a.t);
    const localT = (timeOfDay - a.t) / span;
    return {
      top: lerpColor(a.top, b.top, localT),
      mid: lerpColor(a.mid, b.mid, localT),
      bot: lerpColor(a.bot, b.bot, localT),
      night: lerp(a.night, b.night, localT)
    };
  }

  function createRenderer(canvas, getState, callbacks) {
    const ctx = canvas.getContext('2d');
    let dpr = Math.min(window.devicePixelRatio || 1, 2);
    let viewW = 1200;
    let viewH = 720;
    let scale = 1;
    let offsetX = 0;
    let offsetY = 0;

    // Visual-only entities
    const petals = [];
    const smoke = [];
    const fireflies = [];
    const clouds = [
      { x: 140, y: 84, s: 1.05, v: 6 },
      { x: 520, y: 62, s: 0.85, v: 4.5 },
      { x: 890, y: 98, s: 1.2, v: 5.2 }
    ];
    const floaters = []; // { x, y, vy, text, color, life, maxLife }
    const bursts = []; // { x, y, vx, vy, r, color, life, maxLife }
    const actors = {}; // radishId -> { x, y, tx, ty, wait, hop, facing, bubbleText, bubbleTimer }

    // Interaction state
    let hoverPlot = -1;
    let hoverTile = null; // { col, row }
    let hoverBuilding = null;
    let isPointerDown = false;
    let visitedPlotsDuringDrag = {};
    let animTime = 0;

    // Initialize ambient particles
    for (let i = 0; i < 28; i++) {
      petals.push({
        x: Math.random() * WORLD_W,
        y: Math.random() * WORLD_H,
        vx: -14 - Math.random() * 16,
        vy: 12 + Math.random() * 14,
        rot: Math.random() * Math.PI * 2,
        vrot: (Math.random() - 0.5) * 2.2,
        size: 3.5 + Math.random() * 3.5,
        phase: Math.random() * Math.PI * 2
      });
    }
    for (let i = 0; i < 18; i++) {
      fireflies.push({
        x: 120 + Math.random() * 980,
        y: 280 + Math.random() * 360,
        phase: Math.random() * Math.PI * 2,
        speed: 0.8 + Math.random() * 0.9
      });
    }

    function resize() {
      const rect = canvas.parentElement.getBoundingClientRect();
      viewW = Math.max(320, rect.width);
      viewH = Math.max(300, rect.height);
      dpr = Math.min(window.devicePixelRatio || 1, 2);
      canvas.width = Math.floor(viewW * dpr);
      canvas.height = Math.floor(viewH * dpr);
      canvas.style.width = viewW + 'px';
      canvas.style.height = viewH + 'px';

      // Fit interactive world region [60..1140, 110..635] cleanly between top HUD and bottom dock
      const safeTop = viewW < 680 ? 86 : 56;
      const safeBottom = viewW < 680 ? 148 : 98;
      const usableH = Math.max(200, viewH - safeTop - safeBottom);
      const fitX = viewW / 1120;
      const fitY = usableH / 520;
      scale = Math.min(fitX, fitY);
      offsetX = (viewW - WORLD_W * scale) * 0.5;
      offsetY = safeTop + (usableH - 520 * scale) * 0.5 - 115 * scale;
    }

    function screenToWorld(clientX, clientY) {
      const rect = canvas.getBoundingClientRect();
      const sx = clientX - rect.left;
      const sy = clientY - rect.top;
      return {
        x: (sx - offsetX) / scale,
        y: (sy - offsetY) / scale
      };
    }

    function getPlotRect(index) {
      const col = index % 4;
      const row = Math.floor(index / 4);
      const stagger = row * 12;
      return {
        x: FARM_ORIGIN_X + col * (PLOT_W + PLOT_GAP_X) + stagger,
        y: FARM_ORIGIN_Y + row * (PLOT_H + PLOT_GAP_Y),
        w: PLOT_W,
        h: PLOT_H
      };
    }

    function getCourtyardRect(col, row) {
      return {
        x: COURT_ORIGIN_X + col * TILE_W,
        y: COURT_ORIGIN_Y + row * TILE_H,
        w: TILE_W,
        h: TILE_H
      };
    }

    function addFloater(x, y, text, color) {
      floaters.push({
        x: x,
        y: y,
        vy: -36,
        text: text,
        color: color || '#FFF8E7',
        life: 1.35,
        maxLife: 1.35
      });
    }

    function addBurst(x, y, color, count) {
      const n = count || 10;
      for (let i = 0; i < n; i++) {
        const ang = (Math.PI * 2 * i) / n + Math.random() * 0.4;
        const spd = 35 + Math.random() * 65;
        bursts.push({
          x: x,
          y: y,
          vx: Math.cos(ang) * spd,
          vy: Math.sin(ang) * spd - 20,
          r: 2.5 + Math.random() * 3.5,
          color: color || '#F7D26A',
          life: 0.65 + Math.random() * 0.25,
          maxLife: 0.9
        });
      }
    }

    function pickRadishTarget(id) {
      const zones = [
        { x: 180, y: 440, w: 380, h: 160 }, // farm terrace
        { x: 680, y: 410, w: 340, h: 180 }, // courtyard
        { x: 300, y: 345, w: 320, h: 40 }   // cottage & workshop path
      ];
      let z = zones[Math.floor(Math.random() * zones.length)];
      if (id === 'gengtian' && Math.random() < 0.65) z = zones[0];
      if (id === 'zuofan' && Math.random() < 0.65) z = zones[2];
      if (id === 'guanhua' && Math.random() < 0.65) z = zones[1];
      return {
        x: z.x + Math.random() * z.w,
        y: z.y + Math.random() * z.h
      };
    }

    function syncActors(state) {
      const unlocked = Engine.getUnlockedRadishes(state);
      for (let i = 0; i < unlocked.length; i++) {
        const r = unlocked[i];
        if (!actors[r.id]) {
          const pos = pickRadishTarget(r.id);
          actors[r.id] = {
            id: r.id,
            def: r,
            x: pos.x,
            y: pos.y,
            tx: pos.x,
            ty: pos.y,
            wait: 1 + Math.random() * 3,
            hop: 0,
            facing: 1,
            bubbleText: '',
            bubbleTimer: 0
          };
        }
      }
    }

    function showRadishBubble(radishId, text) {
      const a = actors[radishId];
      if (a) {
        a.bubbleText = text;
        a.bubbleTimer = 4.2;
        a.hop = 1.0;
        addBurst(a.x, a.y - 24, '#F7A5B8', 8);
      }
    }

    function spawnPlotFeedback(plotIndex, text, color) {
      const r = getPlotRect(plotIndex);
      addFloater(r.x + r.w / 2, r.y + 10, text, color);
      addBurst(r.x + r.w / 2, r.y + r.h / 2, color || '#F7D26A', 9);
    }

    function spawnTileFeedback(col, row, text, color) {
      const r = getCourtyardRect(col, row);
      addFloater(r.x + r.w / 2, r.y + 6, text, color);
      addBurst(r.x + r.w / 2, r.y + r.h / 2, color || '#F2A0AE', 12);
    }

    function spawnBuildingFeedback(buildingId, text, color) {
      const b = BUILDINGS[buildingId];
      if (!b) return;
      addFloater(b.x + b.w / 2, b.y + 18, text, color);
      addBurst(b.x + b.w / 2, b.y + b.h / 2, color || '#F6D365', 10);
    }

    function updateVisuals(dt, state) {
      animTime += dt;
      syncActors(state);

      // Clouds
      for (let i = 0; i < clouds.length; i++) {
        clouds[i].x += clouds[i].v * dt;
        if (clouds[i].x > WORLD_W + 180) clouds[i].x = -180;
      }

      // Falling peach petals
      for (let i = 0; i < petals.length; i++) {
        const p = petals[i];
        p.x += (p.vx + Math.sin(animTime * 1.4 + p.phase) * 10) * dt;
        p.y += p.vy * dt;
        p.rot += p.vrot * dt;
        if (p.y > WORLD_H + 20 || p.x < -30) {
          p.x = Math.random() * (WORLD_W + 200);
          p.y = -15 - Math.random() * 80;
        }
      }

      // Chimney smoke curls
      if (Math.random() < dt * 4.5) {
        smoke.push({
          x: 222 + (Math.random() - 0.5) * 6,
          y: 222,
          vx: 8 + Math.random() * 8,
          vy: -22 - Math.random() * 10,
          r: 6 + Math.random() * 4,
          life: 3.2,
          maxLife: 3.2
        });
      }
      for (let i = smoke.length - 1; i >= 0; i--) {
        const s = smoke[i];
        s.x += (s.vx + Math.sin(animTime * 1.5 + i) * 6) * dt;
        s.y += s.vy * dt;
        s.r += dt * 7;
        s.life -= dt;
        if (s.life <= 0) smoke.splice(i, 1);
      }

      // Radish spirits AI roaming
      Object.keys(actors).forEach(function (id) {
        const a = actors[id];
        if (a.bubbleTimer > 0) a.bubbleTimer = Math.max(0, a.bubbleTimer - dt);
        if (a.hop > 0) a.hop = Math.max(0, a.hop - dt * 2.5);

        const dx = a.tx - a.x;
        const dy = a.ty - a.y;
        const dist = Math.hypot(dx, dy);
        if (dist > 4) {
          const speed = 34;
          a.x += (dx / dist) * speed * dt;
          a.y += (dy / dist) * speed * dt;
          a.facing = dx >= 0 ? 1 : -1;
        } else {
          a.wait -= dt;
          if (a.wait <= 0) {
            const next = pickRadishTarget(id);
            a.tx = next.x;
            a.ty = next.y;
            a.wait = 2.2 + Math.random() * 4.5;
          }
        }
      });

      // Floaters
      for (let i = floaters.length - 1; i >= 0; i--) {
        const f = floaters[i];
        f.y += f.vy * dt;
        f.vy *= 0.96;
        f.life -= dt;
        if (f.life <= 0) floaters.splice(i, 1);
      }

      // Bursts
      for (let i = bursts.length - 1; i >= 0; i--) {
        const b = bursts[i];
        b.x += b.vx * dt;
        b.y += b.vy * dt;
        b.vy += 120 * dt;
        b.life -= dt;
        if (b.life <= 0) bursts.splice(i, 1);
      }
    }

    // ---------- Drawing Helpers ----------

    function drawCloud(x, y, s) {
      ctx.save();
      ctx.translate(x, y);
      ctx.scale(s, s);
      ctx.fillStyle = 'rgba(255, 250, 240, 0.42)';
      ctx.beginPath();
      ctx.ellipse(0, 0, 56, 16, 0, 0, Math.PI * 2);
      ctx.ellipse(-34, 4, 34, 12, 0, 0, Math.PI * 2);
      ctx.ellipse(36, 5, 38, 12, 0, 0, Math.PI * 2);
      ctx.fill();
      ctx.restore();
    }

    function drawMountainLayer(points, fillTop, fillBot, ridgeStroke) {
      const grad = ctx.createLinearGradient(0, 120, 0, 350);
      grad.addColorStop(0, fillTop);
      grad.addColorStop(1, fillBot);
      ctx.fillStyle = grad;
      ctx.beginPath();
      ctx.moveTo(0, 360);
      for (let i = 0; i < points.length; i++) {
        const p = points[i];
        if (i === 0) {
          ctx.lineTo(p[0], p[1]);
        } else {
          const prev = points[i - 1];
          const mx = (prev[0] + p[0]) * 0.5;
          const my = (prev[1] + p[1]) * 0.5;
          ctx.quadraticCurveTo(prev[0], prev[1], mx, my);
        }
      }
      const last = points[points.length - 1];
      ctx.lineTo(last[0], last[1]);
      ctx.lineTo(WORLD_W, 360);
      ctx.closePath();
      ctx.fill();

      if (ridgeStroke) {
        ctx.strokeStyle = ridgeStroke;
        ctx.lineWidth = 1.5;
        ctx.stroke();
      }
    }

    function drawSkyAndMountains(state, sky) {
      const skyGrad = ctx.createLinearGradient(0, 0, 0, 340);
      skyGrad.addColorStop(0, sky.top);
      skyGrad.addColorStop(0.55, sky.mid);
      skyGrad.addColorStop(1, sky.bot);
      ctx.fillStyle = skyGrad;
      ctx.fillRect(0, 0, WORLD_W, WORLD_H);

      // Stars at night
      if (sky.night > 0.3) {
        ctx.save();
        ctx.fillStyle = 'rgba(255, 250, 224, ' + ((sky.night - 0.3) * 1.1).toFixed(2) + ')';
        for (let i = 0; i < 34; i++) {
          const sx = ((i * 197 + 43) % WORLD_W);
          const sy = ((i * 89 + 19) % 190) + 12;
          const tw = 1.1 + Math.sin(animTime * 2 + i) * 0.7;
          ctx.beginPath();
          ctx.arc(sx, sy, Math.max(0.6, tw), 0, Math.PI * 2);
          ctx.fill();
        }
        ctx.restore();
      }

      // Sun or Moon
      const celestialAngle = (state.timeOfDay - 0.25) * Math.PI * 2;
      const isDay = state.timeOfDay >= 0.2 && state.timeOfDay <= 0.78;
      const cx = WORLD_W * 0.5 + Math.cos(celestialAngle - Math.PI * 0.5) * 420;
      const cy = 195 - Math.abs(Math.sin(celestialAngle)) * 135;
      ctx.save();
      if (isDay) {
        const sunGrad = ctx.createRadialGradient(cx, cy, 4, cx, cy, 48);
        sunGrad.addColorStop(0, 'rgba(255, 246, 206, 0.95)');
        sunGrad.addColorStop(0.45, 'rgba(255, 224, 152, 0.42)');
        sunGrad.addColorStop(1, 'rgba(255, 224, 152, 0)');
        ctx.fillStyle = sunGrad;
        ctx.beginPath();
        ctx.arc(cx, cy, 48, 0, Math.PI * 2);
        ctx.fill();
      } else {
        const moonGrad = ctx.createRadialGradient(cx, cy, 4, cx, cy, 38);
        moonGrad.addColorStop(0, 'rgba(252, 246, 214, 0.95)');
        moonGrad.addColorStop(0.5, 'rgba(220, 232, 250, 0.28)');
        moonGrad.addColorStop(1, 'rgba(220, 232, 250, 0)');
        ctx.fillStyle = moonGrad;
        ctx.beginPath();
        ctx.arc(cx, cy, 38, 0, Math.PI * 2);
        ctx.fill();
      }
      ctx.restore();

      // Drifting clouds
      for (let i = 0; i < clouds.length; i++) {
        drawCloud(clouds[i].x, clouds[i].y, clouds[i].s);
      }

      // Far misty cyan mountains (青绿远山)
      drawMountainLayer(
        [[0, 215], [140, 145], [290, 192], [440, 118], [620, 185], [790, 128], [970, 178], [1120, 134], [1200, 195]],
        sky.night > 0.5 ? '#2B4A58' : '#58939A',
        sky.night > 0.5 ? '#365460' : '#B4CFC2',
        'rgba(255, 250, 236, 0.22)'
      );

      // Mid mineral-green peaks (石绿中峰)
      drawMountainLayer(
        [[0, 265], [120, 195], [270, 248], [410, 182], [580, 232], [740, 174], [910, 230], [1085, 168], [1200, 238]],
        sky.night > 0.5 ? '#264549' : '#4E8C73',
        sky.night > 0.5 ? '#355354' : '#9DC29C',
        'rgba(48, 86, 68, 0.25)'
      );

      // Soft valley mist band
      const mist = ctx.createLinearGradient(0, 220, 0, 325);
      mist.addColorStop(0, 'rgba(247, 242, 226, 0)');
      mist.addColorStop(0.5, sky.night > 0.5 ? 'rgba(180, 200, 220, 0.14)' : 'rgba(248, 243, 226, 0.52)');
      mist.addColorStop(1, 'rgba(247, 242, 226, 0)');
      ctx.fillStyle = mist;
      ctx.fillRect(0, 220, WORLD_W, 105);
    }

    function drawLandscapeAndStream(sky) {
      // Main hillside meadow
      const hillGrad = ctx.createLinearGradient(0, 270, 0, WORLD_H);
      if (sky.night > 0.5) {
        hillGrad.addColorStop(0, '#44634C');
        hillGrad.addColorStop(0.5, '#3A5840');
        hillGrad.addColorStop(1, '#2D4634');
      } else {
        hillGrad.addColorStop(0, '#99BC7D');
        hillGrad.addColorStop(0.42, '#86AE69');
        hillGrad.addColorStop(1, '#6C9455');
      }
      ctx.fillStyle = hillGrad;
      ctx.beginPath();
      ctx.moveTo(0, 310);
      ctx.quadraticCurveTo(300, 258, 610, 286);
      ctx.quadraticCurveTo(920, 312, WORLD_W, 266);
      ctx.lineTo(WORLD_W, WORLD_H);
      ctx.lineTo(0, WORLD_H);
      ctx.closePath();
      ctx.fill();

      // Winding warm earth mountain path connecting buildings, farm, and courtyard
      ctx.save();
      ctx.strokeStyle = sky.night > 0.5 ? 'rgba(148, 128, 98, 0.55)' : 'rgba(224, 202, 162, 0.78)';
      ctx.lineWidth = 34;
      ctx.lineCap = 'round';
      ctx.lineJoin = 'round';
      ctx.beginPath();
      ctx.moveTo(255, 340);
      ctx.quadraticCurveTo(490, 355, 635, 365);
      ctx.quadraticCurveTo(815, 358, 985, 336);
      ctx.stroke();

      // Soft stone path stepping stones
      ctx.fillStyle = sky.night > 0.5 ? 'rgba(176, 166, 148, 0.4)' : 'rgba(242, 232, 208, 0.65)';
      const stones = [[310, 345], [385, 351], [468, 356], [560, 360], [648, 364], [745, 358], [842, 350], [926, 342]];
      for (let i = 0; i < stones.length; i++) {
        ctx.beginPath();
        ctx.ellipse(stones[i][0], stones[i][1], 14, 6, 0.05, 0, Math.PI * 2);
        ctx.fill();
      }
      ctx.restore();

      // Scenic peach creek on the right edge
      ctx.save();
      const creekGrad = ctx.createLinearGradient(1080, 260, 1180, 720);
      creekGrad.addColorStop(0, sky.night > 0.5 ? '#2C5C68' : '#65B2AE');
      creekGrad.addColorStop(1, sky.night > 0.5 ? '#214756' : '#4E989E');
      ctx.fillStyle = creekGrad;
      ctx.beginPath();
      ctx.moveTo(1110, 250);
      ctx.quadraticCurveTo(1070, 410, 1120, 560);
      ctx.quadraticCurveTo(1148, 645, 1105, 720);
      ctx.lineTo(WORLD_W, 720);
      ctx.lineTo(WORLD_W, 240);
      ctx.closePath();
      ctx.fill();

      // Animated water ripples
      ctx.strokeStyle = 'rgba(255, 252, 240, 0.45)';
      ctx.lineWidth = 2;
      for (let i = 0; i < 6; i++) {
        const ry = 310 + ((i * 68 + animTime * 24) % 390);
        const rx = 1126 + Math.sin(ry * 0.03) * 14;
        ctx.beginPath();
        ctx.moveTo(rx - 14, ry);
        ctx.quadraticCurveTo(rx, ry - 4, rx + 14, ry);
        ctx.stroke();
      }
      ctx.restore();

      // Background framing peach trees at far left & upper center-right
      drawScenicPeachTree(84, 305, 0.95);
      drawScenicPeachTree(758, 294, 0.85);
      drawScenicPeachTree(1095, 305, 0.78);
    }

    function drawScenicPeachTree(x, y, s) {
      ctx.save();
      ctx.translate(x, y);
      ctx.scale(s, s);
      const sway = Math.sin(animTime * 1.4 + x * 0.02) * 2.5;
      // Shadow
      ctx.fillStyle = 'rgba(42, 62, 38, 0.22)';
      ctx.beginPath();
      ctx.ellipse(0, 12, 34, 11, 0, 0, Math.PI * 2);
      ctx.fill();
      // Trunk
      ctx.strokeStyle = '#6B4A3A';
      ctx.lineWidth = 9;
      ctx.lineCap = 'round';
      ctx.beginPath();
      ctx.moveTo(0, 10);
      ctx.quadraticCurveTo(-4, -18, 4 + sway * 0.3, -44);
      ctx.stroke();
      // Branches
      ctx.lineWidth = 5;
      ctx.beginPath();
      ctx.moveTo(0, -24);
      ctx.lineTo(-22 + sway * 0.5, -42);
      ctx.moveTo(2, -30);
      ctx.lineTo(24 + sway * 0.5, -48);
      ctx.stroke();
      // Pink blossom clusters
      const puffs = [
        [-22, -48, 22, '#F7B7C2'],
        [20, -52, 23, '#F4A6B4'],
        [0, -64, 27, '#FBCBD4'],
        [-6, -42, 18, '#F298A8'],
        [14, -38, 16, '#FAD5DC']
      ];
      for (let i = 0; i < puffs.length; i++) {
        ctx.fillStyle = puffs[i][3];
        ctx.beginPath();
        ctx.arc(puffs[i][0] + sway, puffs[i][1], puffs[i][2], 0, Math.PI * 2);
        ctx.fill();
      }
      ctx.restore();
    }

    function drawBuildings(state, sky) {
      // 1. Kitchen Cottage (农家灶台)
      const k = BUILDINGS.kitchen;
      ctx.save();
      if (hoverBuilding === 'kitchen') {
        ctx.shadowColor = 'rgba(255, 224, 140, 0.75)';
        ctx.shadowBlur = 16;
      }
      // Shadow
      ctx.fillStyle = 'rgba(40, 56, 36, 0.24)';
      ctx.beginPath();
      ctx.ellipse(k.x + 82, k.y + 108, 76, 18, 0, 0, Math.PI * 2);
      ctx.fill();

      // Stone chimney
      ctx.fillStyle = '#8F8A7E';
      ctx.fillRect(k.x + 28, k.y + 8, 18, 44);
      ctx.fillStyle = '#6D685E';
      ctx.fillRect(k.x + 25, k.y + 4, 24, 7);

      // Walls (warm lime-clay plaster)
      ctx.fillStyle = '#F2E7CF';
      ctx.strokeStyle = '#6E523F';
      ctx.lineWidth = 2.5;
      ctx.beginPath();
      ctx.roundRect(k.x + 22, k.y + 46, 120, 62, 6);
      ctx.fill();
      ctx.stroke();

      // Timber beams
      ctx.fillStyle = '#7D553D';
      ctx.fillRect(k.x + 22, k.y + 46, 8, 62);
      ctx.fillRect(k.x + 134, k.y + 46, 8, 62);
      ctx.fillRect(k.x + 68, k.y + 62, 28, 46); // wooden doorway
      // Warm window
      ctx.fillStyle = sky.night > 0.35 ? '#F7C96B' : '#B79C79';
      ctx.fillRect(k.x + 104, k.y + 66, 22, 20);
      ctx.strokeStyle = '#6E523F';
      ctx.lineWidth = 1.8;
      ctx.strokeRect(k.x + 104, k.y + 66, 22, 20);

      // Curved Chinese tile roof (青瓦翘檐)
      ctx.fillStyle = '#4B636B';
      ctx.beginPath();
      ctx.moveTo(k.x + 4, k.y + 54);
      ctx.quadraticCurveTo(k.x + 82, k.y + 6, k.x + 160, k.y + 54);
      ctx.quadraticCurveTo(k.x + 82, k.y + 42, k.x + 4, k.y + 54);
      ctx.closePath();
      ctx.fill();
      ctx.strokeStyle = '#31444A';
      ctx.lineWidth = 2;
      ctx.stroke();

      // Hanging red lantern
      ctx.fillStyle = '#D95448';
      ctx.beginPath();
      ctx.ellipse(k.x + 46, k.y + 66, 7, 9, 0, 0, Math.PI * 2);
      ctx.fill();
      if (sky.night > 0.3) {
        const lg = ctx.createRadialGradient(k.x + 46, k.y + 66, 2, k.x + 46, k.y + 66, 26);
        lg.addColorStop(0, 'rgba(255, 198, 108, 0.55)');
        lg.addColorStop(1, 'rgba(255, 198, 108, 0)');
        ctx.fillStyle = lg;
        ctx.beginPath();
        ctx.arc(k.x + 46, k.y + 66, 26, 0, Math.PI * 2);
        ctx.fill();
      }
      ctx.restore();

      // Smoke puffs from chimney
      for (let i = 0; i < smoke.length; i++) {
        const s = smoke[i];
        const alpha = (s.life / s.maxLife) * 0.45;
        ctx.fillStyle = 'rgba(250, 246, 238, ' + alpha.toFixed(2) + ')';
        ctx.beginPath();
        ctx.arc(s.x, s.y, s.r, 0, Math.PI * 2);
        ctx.fill();
      }

      // 2. Workshop Terrace (山间工坊)
      const w = BUILDINGS.workshop;
      const anyBusy = Data.WORKSHOP_ORDER.some(function (id) {
        return state.workshops[id] && state.workshops[id].queue.length > 0;
      });
      const readyTotal = Data.WORKSHOP_ORDER.reduce(function (sum, id) {
        return sum + ((state.workshops[id] && state.workshops[id].readyCount) || 0);
      }, 0);

      ctx.save();
      if (hoverBuilding === 'workshop') {
        ctx.shadowColor = 'rgba(255, 224, 140, 0.75)';
        ctx.shadowBlur = 16;
      }
      ctx.fillStyle = 'rgba(40, 56, 36, 0.24)';
      ctx.beginPath();
      ctx.ellipse(w.x + 92, w.y + 114, 84, 18, 0, 0, Math.PI * 2);
      ctx.fill();

      // Workshop wooden pavilion
      ctx.fillStyle = '#EBD9B7';
      ctx.strokeStyle = '#6B4C3B';
      ctx.lineWidth = 2.5;
      ctx.beginPath();
      ctx.roundRect(w.x + 28, w.y + 48, 126, 62, 6);
      ctx.fill();
      ctx.stroke();

      // Spinning stone mill wheel on right side of workshop
      const wx = w.x + 150;
      const wy = w.y + 84;
      ctx.save();
      ctx.translate(wx, wy);
      ctx.rotate(anyBusy ? animTime * 2.2 : animTime * 0.25);
      ctx.strokeStyle = '#7E5A40';
      ctx.lineWidth = 4;
      ctx.beginPath();
      ctx.arc(0, 0, 22, 0, Math.PI * 2);
      ctx.stroke();
      for (let i = 0; i < 6; i++) {
        const ang = (Math.PI * 2 * i) / 6;
        ctx.beginPath();
        ctx.moveTo(0, 0);
        ctx.lineTo(Math.cos(ang) * 22, Math.sin(ang) * 22);
        ctx.stroke();
      }
      ctx.fillStyle = '#B89B74';
      ctx.beginPath();
      ctx.arc(0, 0, 6, 0, Math.PI * 2);
      ctx.fill();
      ctx.restore();

      // Stone mill inside front open bay
      ctx.fillStyle = '#9E9E96';
      ctx.beginPath();
      ctx.ellipse(w.x + 86, w.y + 92, 22, 10, 0, 0, Math.PI * 2);
      ctx.fill();
      ctx.fillStyle = '#B8B7AE';
      ctx.beginPath();
      ctx.ellipse(w.x + 86, w.y + 84, 20, 9, 0, 0, Math.PI * 2);
      ctx.fill();

      // Thatched / warm cedar roof
      ctx.fillStyle = '#A67846';
      ctx.beginPath();
      ctx.moveTo(w.x + 12, w.y + 56);
      ctx.quadraticCurveTo(w.x + 92, w.y + 8, w.x + 172, w.y + 56);
      ctx.quadraticCurveTo(w.x + 92, w.y + 44, w.x + 12, w.y + 56);
      ctx.closePath();
      ctx.fill();
      ctx.strokeStyle = '#6E4C2A';
      ctx.lineWidth = 2;
      ctx.stroke();
      ctx.restore();

      if (readyTotal > 0) {
        drawFloatingBadge(w.x + 92, w.y + 8, '✨ 成品 x' + readyTotal, '#D95448');
      }

      // 3. Dandelion Post & Mountain Gate (蒲公英驿站)
      const o = BUILDINGS.orders;
      ctx.save();
      if (hoverBuilding === 'orders') {
        ctx.shadowColor = 'rgba(255, 224, 140, 0.75)';
        ctx.shadowBlur = 16;
      }
      ctx.fillStyle = 'rgba(40, 56, 36, 0.22)';
      ctx.beginPath();
      ctx.ellipse(o.x + 85, o.y + 112, 74, 16, 0, 0, Math.PI * 2);
      ctx.fill();

      // Wooden paifang archway posts
      ctx.fillStyle = '#8C533D';
      ctx.fillRect(o.x + 36, o.y + 38, 10, 72);
      ctx.fillRect(o.x + 126, o.y + 38, 10, 72);
      // Crossbeam
      ctx.fillStyle = '#A35F44';
      ctx.fillRect(o.x + 24, o.y + 36, 124, 12);
      // Curved tiled canopy
      ctx.fillStyle = '#4B636B';
      ctx.beginPath();
      ctx.moveTo(o.x + 14, o.y + 38);
      ctx.quadraticCurveTo(o.x + 86, o.y + 8, o.x + 158, o.y + 38);
      ctx.closePath();
      ctx.fill();

      // Noticeboard beside gate
      ctx.fillStyle = '#E8D5AE';
      ctx.strokeStyle = '#735036';
      ctx.lineWidth = 2;
      ctx.fillRect(o.x + 56, o.y + 62, 58, 38);
      ctx.strokeRect(o.x + 56, o.y + 62, 58, 38);
      // Mini paper slips on noticeboard
      ctx.fillStyle = '#FFF9EC';
      ctx.fillRect(o.x + 62, o.y + 68, 14, 18);
      ctx.fillRect(o.x + 80, o.y + 69, 14, 18);
      ctx.fillRect(o.x + 97, o.y + 68, 12, 18);

      // Visiting Guest avatar if present!
      if (state.guest) {
        const gx = o.x + 22;
        const gy = o.y + 98 + Math.sin(animTime * 3) * 1.8;
        // Robe
        ctx.fillStyle = '#5B848C';
        ctx.beginPath();
        ctx.ellipse(gx, gy, 11, 14, 0, 0, Math.PI * 2);
        ctx.fill();
        // Head
        ctx.fillStyle = '#FCE1C8';
        ctx.beginPath();
        ctx.arc(gx, gy - 16, 9, 0, Math.PI * 2);
        ctx.fill();
        // Hair bun
        ctx.fillStyle = '#3B322C';
        ctx.beginPath();
        ctx.arc(gx, gy - 24, 4.5, 0, Math.PI * 2);
        ctx.fill();
        // Craving dish bubble
        const dish = Data.RECIPES[state.guest.dishId];
        if (dish) {
          drawFloatingBadge(gx, gy - 44, '食客求 ' + dish.icon, '#C96838');
        }
      }
      ctx.restore();

      // Check deliverable order count
      const deliverable = state.orders.filter(function (ord) {
        return Engine.hasItems(state, ord.reqs);
      }).length;
      if (deliverable > 0) {
        drawFloatingBadge(o.x + 96, o.y + 4, '📮 可交付 x' + deliverable, '#3E8A63');
      }

      // Subtle architectural plaques
      drawSignPlaque(k.x + 82, k.y + 124, k.label);
      drawSignPlaque(w.x + 92, w.y + 128, w.label);
      drawSignPlaque(o.x + 86, o.y + 126, o.label);
    }

    function drawSignPlaque(x, y, text) {
      ctx.save();
      ctx.font = '600 13px "Songti SC", "Noto Serif SC", serif';
      const w = ctx.measureText(text).width + 18;
      ctx.fillStyle = 'rgba(248, 241, 224, 0.88)';
      ctx.strokeStyle = 'rgba(116, 86, 58, 0.65)';
      ctx.lineWidth = 1.2;
      ctx.beginPath();
      ctx.roundRect(x - w / 2, y - 11, w, 22, 11);
      ctx.fill();
      ctx.stroke();
      ctx.fillStyle = '#4A3628';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText(text, x, y + 0.5);
      ctx.restore();
    }

    function drawFloatingBadge(x, y, text, bg) {
      const bob = Math.sin(animTime * 4) * 3;
      ctx.save();
      ctx.font = '600 12px "Songti SC", "PingFang SC", sans-serif';
      const w = ctx.measureText(text).width + 18;
      ctx.fillStyle = bg || '#D95448';
      ctx.beginPath();
      ctx.roundRect(x - w / 2, y - 12 + bob, w, 24, 12);
      ctx.fill();
      ctx.strokeStyle = '#FFF6E5';
      ctx.lineWidth = 1.5;
      ctx.stroke();
      ctx.fillStyle = '#FFFDF8';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText(text, x, y + bob + 0.5);
      ctx.restore();
    }

    function drawFarmPlots(state, uiMode) {
      // Terraced wooden & stone frame behind plots
      ctx.save();
      ctx.fillStyle = 'rgba(128, 102, 72, 0.28)';
      ctx.beginPath();
      ctx.roundRect(FARM_ORIGIN_X - 18, FARM_ORIGIN_Y - 14, 548, 254, 24);
      ctx.fill();
      ctx.restore();

      for (let i = 0; i < state.plots.length; i++) {
        const plot = state.plots[i];
        const r = getPlotRect(i);
        const isHover = hoverPlot === i;

        ctx.save();
        if (!plot.unlocked) {
          // Wild grassy locked plot
          ctx.fillStyle = isHover ? 'rgba(128, 162, 102, 0.85)' : 'rgba(116, 148, 92, 0.72)';
          ctx.strokeStyle = isHover ? '#F6E1A8' : 'rgba(78, 106, 64, 0.65)';
          ctx.lineWidth = isHover ? 2.5 : 1.5;
          ctx.beginPath();
          ctx.roundRect(r.x, r.y, r.w, r.h, 12);
          ctx.fill();
          ctx.stroke();

          const reqLv = Data.PLOT_UNLOCK_LEVELS[i];
          const cost = Data.PLOT_UNLOCK_COSTS[i];
          ctx.fillStyle = '#FBF6E8';
          ctx.font = '600 12px "Songti SC", sans-serif';
          ctx.textAlign = 'center';
          ctx.textBaseline = 'middle';
          if (state.level < reqLv) {
            ctx.fillText('🔒 Lv.' + reqLv + ' 开垦', r.x + r.w / 2, r.y + r.h / 2);
          } else {
            ctx.fillText('⛏️ ' + cost + '文开垦', r.x + r.w / 2, r.y + r.h / 2);
          }
          ctx.restore();
          continue;
        }

        // Unlocked soil bed
        const soilColor = plot.watered ? '#6E4C32' : '#966C48';
        const rimColor = isHover ? '#FBE39B' : '#6D4F35';
        ctx.fillStyle = soilColor;
        ctx.strokeStyle = rimColor;
        ctx.lineWidth = isHover ? 3 : 2;
        ctx.beginPath();
        ctx.roundRect(r.x, r.y, r.w, r.h, 12);
        ctx.fill();
        ctx.stroke();

        // Tilled furrows
        ctx.strokeStyle = plot.watered ? 'rgba(56, 36, 22, 0.45)' : 'rgba(110, 74, 46, 0.45)';
        ctx.lineWidth = 2;
        for (let f = 0; f < 3; f++) {
          const fy = r.y + 18 + f * 15;
          ctx.beginPath();
          ctx.moveTo(r.x + 12, fy);
          ctx.lineTo(r.x + r.w - 12, fy);
          ctx.stroke();
        }

        // Crop rendering
        if (plot.cropId) {
          const crop = Data.CROPS[plot.cropId];
          const prog = plot.progress;
          const ready = prog >= 1;
          const sway = Math.sin(animTime * 2.6 + i) * (ready ? 3 : 1.5);

          // Draw 4 little crop tufts inside the plot
          const tufts = [
            [r.x + 28, r.y + 28],
            [r.x + 76, r.y + 26],
            [r.x + 36, r.y + 49],
            [r.x + 84, r.y + 48]
          ];
          for (let t = 0; t < tufts.length; t++) {
            const tx = tufts[t][0];
            const ty = tufts[t][1];
            if (prog < 0.35) {
              // Tender sprout
              ctx.strokeStyle = '#6FB459';
              ctx.lineWidth = 2.2;
              ctx.beginPath();
              ctx.moveTo(tx, ty);
              ctx.lineTo(tx, ty - 7);
              ctx.stroke();
              ctx.fillStyle = '#87CE6D';
              ctx.beginPath();
              ctx.ellipse(tx - 4, ty - 8, 4.5, 2.5, -0.4, 0, Math.PI * 2);
              ctx.ellipse(tx + 4, ty - 8, 4.5, 2.5, 0.4, 0, Math.PI * 2);
              ctx.fill();
            } else if (prog < 1) {
              // Mid-growth foliage
              const h = 10 + prog * 10;
              ctx.strokeStyle = crop.stalkColor;
              ctx.lineWidth = 2.5;
              ctx.beginPath();
              ctx.moveTo(tx, ty);
              ctx.quadraticCurveTo(tx + sway * 0.5, ty - h * 0.5, tx + sway, ty - h);
              ctx.stroke();
              ctx.fillStyle = crop.stalkColor;
              ctx.beginPath();
              ctx.arc(tx + sway, ty - h, 5.5, 0, Math.PI * 2);
              ctx.fill();
            } else {
              // Ripe lush harvestable crop!
              ctx.strokeStyle = crop.stalkColor;
              ctx.lineWidth = 2.8;
              ctx.beginPath();
              ctx.moveTo(tx, ty + 2);
              ctx.quadraticCurveTo(tx + sway * 0.5, ty - 10, tx + sway, ty - 20);
              ctx.stroke();
              ctx.fillStyle = crop.color;
              ctx.beginPath();
              ctx.arc(tx + sway, ty - 20, 8, 0, Math.PI * 2);
              ctx.fill();
              ctx.fillStyle = 'rgba(255, 250, 230, 0.45)';
              ctx.beginPath();
              ctx.arc(tx + sway - 2, ty - 22, 2.8, 0, Math.PI * 2);
              ctx.fill();
            }
          }

          if (ready) {
            // Golden ready shimmer ring
            const pulse = 0.55 + Math.sin(animTime * 5 + i) * 0.35;
            ctx.strokeStyle = 'rgba(255, 224, 114, ' + pulse.toFixed(2) + ')';
            ctx.lineWidth = 2.6;
            ctx.beginPath();
            ctx.roundRect(r.x - 2, r.y - 2, r.w + 4, r.h + 4, 14);
            ctx.stroke();

            // Cute ready pill
            ctx.fillStyle = 'rgba(255, 248, 225, 0.94)';
            ctx.beginPath();
            ctx.roundRect(r.x + r.w / 2 - 28, r.y - 10, 56, 20, 10);
            ctx.fill();
            ctx.fillStyle = '#9E5822';
            ctx.font = '700 11px "PingFang SC", sans-serif';
            ctx.textAlign = 'center';
            ctx.textBaseline = 'middle';
            ctx.fillText(crop.icon + ' 可收', r.x + r.w / 2, r.y);
          } else {
            // Compact progress bar at bottom of plot
            const bw = r.w - 22;
            ctx.fillStyle = 'rgba(34, 24, 16, 0.45)';
            ctx.beginPath();
            ctx.roundRect(r.x + 11, r.y + r.h - 10, bw, 5, 3);
            ctx.fill();
            ctx.fillStyle = plot.watered ? '#6CD4E0' : '#F3CA62';
            ctx.beginPath();
            ctx.roundRect(r.x + 11, r.y + r.h - 10, Math.max(4, bw * prog), 5, 3);
            ctx.fill();

            if (plot.watered) {
              ctx.font = '12px sans-serif';
              ctx.fillText('💧', r.x + r.w - 14, r.y + 14);
            }
          }
        } else if (uiMode && uiMode.tool && uiMode.tool.indexOf('plant:') === 0 && isHover) {
          const cid = uiMode.tool.slice(6);
          const crop = Data.CROPS[cid];
          if (crop) {
            ctx.fillStyle = 'rgba(255, 249, 232, 0.88)';
            ctx.font = '600 12px "Songti SC", sans-serif';
            ctx.textAlign = 'center';
            ctx.textBaseline = 'middle';
            ctx.fillText('种 ' + crop.icon + crop.name, r.x + r.w / 2, r.y + r.h / 2);
          }
        }
        ctx.restore();
      }
    }

    function drawDecorationSprite(type, cx, cy, sky) {
      ctx.save();
      ctx.translate(cx, cy);
      const sway = Math.sin(animTime * 1.8 + cx * 0.04) * 2;

      if (type === 'peach_tree') {
        drawScenicPeachTree(0, 8, 0.62);
      } else if (type === 'bamboo') {
        ctx.fillStyle = 'rgba(42, 64, 38, 0.22)';
        ctx.beginPath();
        ctx.ellipse(0, 12, 20, 7, 0, 0, Math.PI * 2);
        ctx.fill();
        [-10, 0, 10].forEach(function (bx, idx) {
          ctx.strokeStyle = idx === 1 ? '#4C8B48' : '#5E9D56';
          ctx.lineWidth = 4;
          ctx.beginPath();
          ctx.moveTo(bx, 12);
          ctx.quadraticCurveTo(bx + sway * 0.5, -12, bx + sway, -34 - idx * 3);
          ctx.stroke();
          ctx.fillStyle = '#75B865';
          ctx.beginPath();
          ctx.ellipse(bx + sway + 6, -24 - idx * 2, 8, 3, -0.4, 0, Math.PI * 2);
          ctx.ellipse(bx + sway - 6, -16, 7, 2.8, 0.5, 0, Math.PI * 2);
          ctx.fill();
        });
      } else if (type === 'stone_lantern') {
        ctx.fillStyle = 'rgba(42, 64, 38, 0.22)';
        ctx.beginPath();
        ctx.ellipse(0, 12, 15, 6, 0, 0, Math.PI * 2);
        ctx.fill();
        ctx.fillStyle = '#9D9C92';
        ctx.fillRect(-5, -12, 10, 22);
        ctx.fillRect(-10, 8, 20, 5);
        // Lantern chamber
        ctx.fillStyle = sky.night > 0.25 ? '#FFDA79' : '#E7DEC8';
        ctx.fillRect(-7, -23, 14, 11);
        // Pagoda cap
        ctx.fillStyle = '#7E7F76';
        ctx.beginPath();
        ctx.moveTo(-14, -22);
        ctx.lineTo(0, -33);
        ctx.lineTo(14, -22);
        ctx.closePath();
        ctx.fill();
        if (sky.night > 0.2) {
          const glow = ctx.createRadialGradient(0, -18, 2, 0, -18, 34);
          glow.addColorStop(0, 'rgba(255, 214, 118, 0.65)');
          glow.addColorStop(1, 'rgba(255, 214, 118, 0)');
          ctx.fillStyle = glow;
          ctx.beginPath();
          ctx.arc(0, -18, 34, 0, Math.PI * 2);
          ctx.fill();
        }
      } else if (type === 'red_lantern') {
        ctx.strokeStyle = '#6E4632';
        ctx.lineWidth = 4;
        ctx.beginPath();
        ctx.moveTo(-8, 12);
        ctx.lineTo(-8, -30);
        ctx.lineTo(10, -30);
        ctx.stroke();
        ctx.fillStyle = '#DE4E40';
        ctx.beginPath();
        ctx.ellipse(8 + sway * 0.4, -18, 9, 11, 0, 0, Math.PI * 2);
        ctx.fill();
        ctx.fillStyle = '#F5C954';
        ctx.fillRect(4 + sway * 0.4, -29, 8, 3);
        ctx.fillRect(4 + sway * 0.4, -8, 8, 3);
        if (sky.night > 0.2) {
          const glow = ctx.createRadialGradient(8, -18, 2, 8, -18, 36);
          glow.addColorStop(0, 'rgba(255, 168, 96, 0.6)');
          glow.addColorStop(1, 'rgba(255, 168, 96, 0)');
          ctx.fillStyle = glow;
          ctx.beginPath();
          ctx.arc(8, -18, 36, 0, Math.PI * 2);
          ctx.fill();
        }
      } else if (type === 'lotus_pond') {
        ctx.fillStyle = '#8F9689';
        ctx.beginPath();
        ctx.ellipse(0, 4, 30, 16, 0, 0, Math.PI * 2);
        ctx.fill();
        ctx.fillStyle = '#59A6A8';
        ctx.beginPath();
        ctx.ellipse(0, 4, 26, 13, 0, 0, Math.PI * 2);
        ctx.fill();
        // Lotus pads & flower
        ctx.fillStyle = '#5BA262';
        ctx.beginPath();
        ctx.ellipse(-10, 4, 8, 4.5, 0.2, 0, Math.PI * 2);
        ctx.ellipse(11, 7, 7, 4, -0.2, 0, Math.PI * 2);
        ctx.fill();
        ctx.fillStyle = '#F89FB6';
        ctx.beginPath();
        ctx.arc(-10, 1, 4.5, 0, Math.PI * 2);
        ctx.fill();
        // Little swimming koi
        const kx = Math.cos(animTime * 1.6 + cx) * 10;
        const ky = 4 + Math.sin(animTime * 1.6 + cx) * 4;
        ctx.fillStyle = '#F26B43';
        ctx.beginPath();
        ctx.ellipse(kx, ky, 4, 2, animTime * 1.6, 0, Math.PI * 2);
        ctx.fill();
      } else if (type === 'swing') {
        ctx.strokeStyle = '#7A4F38';
        ctx.lineWidth = 4;
        ctx.beginPath();
        ctx.moveTo(-18, 12);
        ctx.lineTo(-14, -26);
        ctx.lineTo(14, -26);
        ctx.lineTo(18, 12);
        ctx.stroke();
        const sw = Math.sin(animTime * 2.2) * 5;
        ctx.strokeStyle = '#C9A87C';
        ctx.lineWidth = 1.6;
        ctx.beginPath();
        ctx.moveTo(-7, -26);
        ctx.lineTo(-7 + sw, -2);
        ctx.moveTo(7, -26);
        ctx.lineTo(7 + sw, -2);
        ctx.stroke();
        ctx.fillStyle = '#B87A4B';
        ctx.fillRect(-10 + sw, -3, 20, 4);
      } else if (type === 'pavilion') {
        ctx.fillStyle = 'rgba(42, 64, 38, 0.26)';
        ctx.beginPath();
        ctx.ellipse(0, 13, 30, 11, 0, 0, Math.PI * 2);
        ctx.fill();
        // Stone base
        ctx.fillStyle = '#D7D0BE';
        ctx.fillRect(-24, 4, 48, 9);
        // Red pillars
        ctx.fillStyle = '#A84239';
        ctx.fillRect(-18, -22, 4, 26);
        ctx.fillRect(14, -22, 4, 26);
        // Double eaves roof
        ctx.fillStyle = '#435C63';
        ctx.beginPath();
        ctx.moveTo(-30, -18);
        ctx.quadraticCurveTo(0, -42, 30, -18);
        ctx.closePath();
        ctx.fill();
        ctx.fillStyle = '#537078';
        ctx.beginPath();
        ctx.moveTo(-20, -29);
        ctx.quadraticCurveTo(0, -48, 20, -29);
        ctx.closePath();
        ctx.fill();
      }
      ctx.restore();
    }

    function drawCourtyard(state, sky, uiMode) {
      const isDecoMode = uiMode && uiMode.decorateMode;

      // Soft courtyard terrace lawn & wooden fence accent
      ctx.save();
      ctx.fillStyle = sky.night > 0.5 ? 'rgba(66, 98, 70, 0.55)' : 'rgba(154, 190, 118, 0.52)';
      ctx.strokeStyle = isDecoMode ? 'rgba(248, 224, 148, 0.85)' : 'rgba(116, 94, 66, 0.35)';
      ctx.lineWidth = isDecoMode ? 2.5 : 1.5;
      ctx.beginPath();
      ctx.roundRect(
        COURT_ORIGIN_X - 10,
        COURT_ORIGIN_Y - 10,
        Data.COURTYARD_COLS * TILE_W + 20,
        Data.COURTYARD_ROWS * TILE_H + 20,
        18
      );
      ctx.fill();
      ctx.stroke();

      // Grid overlay when in decorate mode
      if (isDecoMode) {
        for (let r = 0; r < Data.COURTYARD_ROWS; r++) {
          for (let c = 0; c < Data.COURTYARD_COLS; c++) {
            const rect = getCourtyardRect(c, r);
            const isH = hoverTile && hoverTile.col === c && hoverTile.row === r;
            const occupied = state.decorations.some(function (d) { return d.col === c && d.row === r; });
            ctx.fillStyle = isH
              ? (occupied ? 'rgba(218, 92, 76, 0.36)' : 'rgba(255, 240, 168, 0.44)')
              : 'rgba(255, 250, 232, 0.14)';
            ctx.strokeStyle = isH ? '#FFF1B8' : 'rgba(255, 248, 226, 0.35)';
            ctx.lineWidth = isH ? 2 : 1;
            ctx.beginPath();
            ctx.roundRect(rect.x + 2, rect.y + 2, rect.w - 4, rect.h - 4, 8);
            ctx.fill();
            ctx.stroke();
          }
        }
      }

      // Draw placed decorations sorted by row
      const sorted = state.decorations.slice().sort(function (a, b) {
        return a.row - b.row || a.col - b.col;
      });
      for (let i = 0; i < sorted.length; i++) {
        const d = sorted[i];
        const rect = getCourtyardRect(d.col, d.row);
        drawDecorationSprite(d.type, rect.x + rect.w / 2, rect.y + rect.h * 0.62, sky);
      }
      ctx.restore();
    }

    function drawRadish(actor) {
      const moving = Math.hypot(actor.tx - actor.x, actor.ty - actor.y) > 4;
      const waddle = moving ? Math.abs(Math.sin(animTime * 9)) * 4 : Math.sin(animTime * 2.5 + actor.x) * 1.2;
      const hopY = actor.hop > 0 ? Math.sin(actor.hop * Math.PI) * 16 : 0;
      const x = actor.x;
      const y = actor.y - waddle - hopY;

      ctx.save();
      // Ground shadow
      ctx.fillStyle = 'rgba(38, 54, 34, 0.25)';
      ctx.beginPath();
      ctx.ellipse(actor.x, actor.y + 8, 12, 4.8, 0, 0, Math.PI * 2);
      ctx.fill();

      ctx.translate(x, y);

      // Stubby legs
      ctx.fillStyle = '#EFE3C8';
      const step = moving ? Math.sin(animTime * 11) * 3 : 0;
      ctx.beginPath();
      ctx.ellipse(-4.5, 6 + step * 0.4, 3.2, 4, 0, 0, Math.PI * 2);
      ctx.ellipse(4.5, 6 - step * 0.4, 3.2, 4, 0, 0, Math.PI * 2);
      ctx.fill();

      // Plump pear-shaped white radish body
      const bodyGrad = ctx.createRadialGradient(-3, -6, 2, 0, -2, 16);
      bodyGrad.addColorStop(0, '#FFFDF7');
      bodyGrad.addColorStop(0.75, '#F5ECD8');
      bodyGrad.addColorStop(1, '#E6D6B8');
      ctx.fillStyle = bodyGrad;
      ctx.strokeStyle = '#6E5846';
      ctx.lineWidth = 1.6;
      ctx.beginPath();
      ctx.moveTo(0, -16);
      ctx.bezierCurveTo(13, -15, 15, 2, 0, 8);
      ctx.bezierCurveTo(-15, 2, -13, -15, 0, -16);
      ctx.fill();
      ctx.stroke();

      // Swaying leafy green sprout on top
      const leafSway = Math.sin(animTime * 3.8 + actor.x) * 0.18;
      ctx.save();
      ctx.translate(0, -15);
      ctx.rotate(leafSway);
      ctx.fillStyle = '#5CA653';
      ctx.beginPath();
      ctx.ellipse(-5, -5, 6, 3, -0.6, 0, Math.PI * 2);
      ctx.ellipse(5, -5, 6, 3, 0.6, 0, Math.PI * 2);
      ctx.ellipse(0, -8, 3.5, 6, 0, 0, Math.PI * 2);
      ctx.fill();
      ctx.restore();

      // Signature accessory
      const acc = actor.def.accessory;
      if (acc === 'straw_hat') {
        ctx.fillStyle = '#DFC178';
        ctx.strokeStyle = '#8F6F38';
        ctx.lineWidth = 1.2;
        ctx.beginPath();
        ctx.ellipse(0, -14, 15, 4.5, 0, 0, Math.PI * 2);
        ctx.fill();
        ctx.stroke();
        ctx.beginPath();
        ctx.arc(0, -15, 7, Math.PI, 0);
        ctx.fill();
        ctx.stroke();
      } else if (acc === 'chef_band') {
        ctx.fillStyle = '#FFF9F0';
        ctx.fillRect(-10, -13, 20, 4);
        ctx.fillStyle = '#D95448';
        ctx.fillRect(-3, -13, 6, 4);
      } else if (acc === 'bib') {
        ctx.fillStyle = '#E56B63';
        ctx.beginPath();
        ctx.arc(0, 1, 6.5, 0, Math.PI);
        ctx.fill();
      } else if (acc === 'scarf') {
        ctx.fillStyle = '#D85A4A';
        ctx.fillRect(-9, -1, 18, 4);
        ctx.fillRect(4, 1, 4, 7);
      } else if (acc === 'flower') {
        ctx.fillStyle = '#F79CB0';
        ctx.beginPath();
        ctx.arc(7, -16, 4.2, 0, Math.PI * 2);
        ctx.fill();
        ctx.fillStyle = '#FFE285';
        ctx.beginPath();
        ctx.arc(7, -16, 1.6, 0, Math.PI * 2);
        ctx.fill();
      }

      // Expressive cute face
      const fx = actor.facing * 1.5;
      ctx.fillStyle = '#3B2D24';
      ctx.beginPath();
      ctx.arc(-4 + fx, -6, 1.7, 0, Math.PI * 2);
      ctx.arc(4 + fx, -6, 1.7, 0, Math.PI * 2);
      ctx.fill();
      // Rosy cheeks
      ctx.fillStyle = actor.def.cheekColor || '#F29A9A';
      ctx.globalAlpha = 0.65;
      ctx.beginPath();
      ctx.ellipse(-7 + fx, -3.5, 2.6, 1.6, 0, 0, Math.PI * 2);
      ctx.ellipse(7 + fx, -3.5, 2.6, 1.6, 0, 0, Math.PI * 2);
      ctx.fill();
      ctx.globalAlpha = 1;
      // Smile
      ctx.strokeStyle = '#5A3E30';
      ctx.lineWidth = 1.2;
      ctx.beginPath();
      ctx.arc(fx, -4.5, 2.4, 0.15, Math.PI - 0.15);
      ctx.stroke();

      ctx.restore();

      // Speech bubble if active
      if (actor.bubbleTimer > 0 && actor.bubbleText) {
        ctx.save();
        ctx.font = '500 12px "PingFang SC", "Songti SC", sans-serif';
        const tw = ctx.measureText(actor.bubbleText).width + 20;
        const bx = Math.max(20, Math.min(WORLD_W - tw - 20, x - tw / 2));
        const by = y - 54;
        ctx.fillStyle = 'rgba(255, 251, 240, 0.96)';
        ctx.strokeStyle = '#8C6B4E';
        ctx.lineWidth = 1.4;
        ctx.beginPath();
        ctx.roundRect(bx, by, tw, 26, 10);
        ctx.fill();
        ctx.stroke();
        ctx.fillStyle = '#473324';
        ctx.textAlign = 'left';
        ctx.textBaseline = 'middle';
        ctx.fillText(actor.bubbleText, bx + 10, by + 13);
        ctx.restore();
      }
    }

    function drawPetalsAndEffects(sky) {
      // Drifting pink peach petals
      for (let i = 0; i < petals.length; i++) {
        const p = petals[i];
        ctx.save();
        ctx.translate(p.x, p.y);
        ctx.rotate(p.rot);
        ctx.fillStyle = 'rgba(249, 184, 198, 0.82)';
        ctx.beginPath();
        ctx.ellipse(0, 0, p.size, p.size * 0.56, 0, 0, Math.PI * 2);
        ctx.fill();
        ctx.restore();
      }

      // Dusk/Night fireflies
      if (sky.night > 0.35) {
        const alphaBase = (sky.night - 0.35) * 1.4;
        for (let i = 0; i < fireflies.length; i++) {
          const f = fireflies[i];
          const fx = f.x + Math.sin(animTime * f.speed + f.phase) * 26;
          const fy = f.y + Math.cos(animTime * f.speed * 0.8 + f.phase) * 14;
          const pulse = 0.35 + 0.65 * Math.abs(Math.sin(animTime * 2.2 + f.phase));
          const grad = ctx.createRadialGradient(fx, fy, 1, fx, fy, 12);
          grad.addColorStop(0, 'rgba(248, 244, 152, ' + (alphaBase * pulse).toFixed(2) + ')');
          grad.addColorStop(1, 'rgba(248, 244, 152, 0)');
          ctx.fillStyle = grad;
          ctx.beginPath();
          ctx.arc(fx, fy, 12, 0, Math.PI * 2);
          ctx.fill();
        }
      }

      // Action particle bursts
      for (let i = 0; i < bursts.length; i++) {
        const b = bursts[i];
        ctx.save();
        ctx.globalAlpha = Math.max(0, b.life / b.maxLife);
        ctx.fillStyle = b.color;
        ctx.beginPath();
        ctx.arc(b.x, b.y, b.r, 0, Math.PI * 2);
        ctx.fill();
        ctx.restore();
      }

      // Floating text popups
      for (let i = 0; i < floaters.length; i++) {
        const f = floaters[i];
        ctx.save();
        ctx.globalAlpha = Math.min(1, (f.life / f.maxLife) * 1.5);
        ctx.font = '700 15px "Songti SC", "PingFang SC", sans-serif';
        ctx.textAlign = 'center';
        ctx.lineWidth = 3.5;
        ctx.strokeStyle = 'rgba(54, 36, 22, 0.78)';
        ctx.strokeText(f.text, f.x, f.y);
        ctx.fillStyle = f.color;
        ctx.fillText(f.text, f.x, f.y);
        ctx.restore();
      }
    }

    function render(dt, uiMode) {
      const state = getState();
      updateVisuals(dt, state);
      const sky = getSkyPalette(state.timeOfDay);

      ctx.save();
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
      // Fill edges seamlessly: sky above horizon, meadow below
      const horizonY = Math.max(0, Math.min(viewH, offsetY + 290 * scale));
      ctx.fillStyle = sky.top;
      ctx.fillRect(0, 0, viewW, horizonY);
      ctx.fillStyle = sky.night > 0.5 ? '#2D4634' : '#6C9455';
      ctx.fillRect(0, horizonY, viewW, viewH - horizonY);

      ctx.translate(offsetX, offsetY);
      ctx.scale(scale, scale);

      drawSkyAndMountains(state, sky);
      drawLandscapeAndStream(sky);
      drawBuildings(state, sky);
      drawFarmPlots(state, uiMode);
      drawCourtyard(state, sky, uiMode);

      // Draw radish spirits sorted by Y for natural depth
      const radishList = Object.keys(actors).map(function (k) { return actors[k]; });
      radishList.sort(function (a, b) { return a.y - b.y; });
      for (let i = 0; i < radishList.length; i++) {
        drawRadish(radishList[i]);
      }

      drawPetalsAndEffects(sky);

      // Gentle night blue moonlight veil
      if (sky.night > 0.35) {
        ctx.fillStyle = 'rgba(18, 30, 56, ' + ((sky.night - 0.35) * 0.24).toFixed(2) + ')';
        ctx.fillRect(0, 0, WORLD_W, WORLD_H);
      }

      ctx.restore();
    }

    // ---------- Hit Testing & Pointer Handling ----------

    function hitTestPlot(wx, wy) {
      for (let i = 0; i < 12; i++) {
        const r = getPlotRect(i);
        if (wx >= r.x && wx <= r.x + r.w && wy >= r.y && wy <= r.y + r.h) {
          return i;
        }
      }
      return -1;
    }

    function hitTestCourtyard(wx, wy) {
      const col = Math.floor((wx - COURT_ORIGIN_X) / TILE_W);
      const row = Math.floor((wy - COURT_ORIGIN_Y) / TILE_H);
      if (col >= 0 && col < Data.COURTYARD_COLS && row >= 0 && row < Data.COURTYARD_ROWS) {
        return { col: col, row: row };
      }
      return null;
    }

    function hitTestBuilding(wx, wy) {
      const keys = Object.keys(BUILDINGS);
      for (let i = 0; i < keys.length; i++) {
        const b = BUILDINGS[keys[i]];
        if (wx >= b.x && wx <= b.x + b.w && wy >= b.y && wy <= b.y + b.h) {
          return b.id;
        }
      }
      return null;
    }

    function hitTestRadish(wx, wy) {
      const keys = Object.keys(actors);
      for (let i = keys.length - 1; i >= 0; i--) {
        const a = actors[keys[i]];
        if (Math.hypot(wx - a.x, wy - (a.y - 6)) <= 24) {
          return a.id;
        }
      }
      return null;
    }

    function handlePointerMove(e) {
      const pt = screenToWorld(e.clientX, e.clientY);
      hoverPlot = hitTestPlot(pt.x, pt.y);
      hoverTile = hitTestCourtyard(pt.x, pt.y);
      hoverBuilding = hitTestBuilding(pt.x, pt.y);
      const radishHit = hitTestRadish(pt.x, pt.y);

      canvas.style.cursor =
        hoverPlot >= 0 || hoverBuilding || radishHit || (callbacks.isDecorateMode() && hoverTile)
          ? 'pointer'
          : 'default';

      if (isPointerDown && hoverPlot >= 0 && !visitedPlotsDuringDrag[hoverPlot]) {
        visitedPlotsDuringDrag[hoverPlot] = true;
        callbacks.onPlotInteract(hoverPlot, true);
      }
    }

    function handlePointerDown(e) {
      const pt = screenToWorld(e.clientX, e.clientY);
      isPointerDown = true;
      visitedPlotsDuringDrag = {};

      // Priority 1: Decorate mode courtyard click
      if (callbacks.isDecorateMode()) {
        const tile = hitTestCourtyard(pt.x, pt.y);
        if (tile) {
          callbacks.onCourtyardClick(tile.col, tile.row);
          return;
        }
      }

      // Priority 2: Radish spirit tap
      const radishId = hitTestRadish(pt.x, pt.y);
      if (radishId) {
        callbacks.onRadishTap(radishId);
        return;
      }

      // Priority 3: Farm plot click (and drag-sweep!)
      const plotIdx = hitTestPlot(pt.x, pt.y);
      if (plotIdx >= 0) {
        visitedPlotsDuringDrag[plotIdx] = true;
        callbacks.onPlotInteract(plotIdx, false);
        return;
      }

      // Priority 4: Buildings
      const bId = hitTestBuilding(pt.x, pt.y);
      if (bId) {
        callbacks.onBuildingClick(bId);
        return;
      }

      // Priority 5: Clicking courtyard when not in decorate mode hints decorate drawer
      const tile = hitTestCourtyard(pt.x, pt.y);
      if (tile) {
        callbacks.onCourtyardClick(tile.col, tile.row);
      }
    }

    function handlePointerUp() {
      isPointerDown = false;
      visitedPlotsDuringDrag = {};
    }

    canvas.addEventListener('pointermove', handlePointerMove);
    canvas.addEventListener('pointerdown', handlePointerDown);
    window.addEventListener('pointerup', handlePointerUp);
    window.addEventListener('resize', resize);
    resize();

    return {
      render: render,
      resize: resize,
      showRadishBubble: showRadishBubble,
      spawnPlotFeedback: spawnPlotFeedback,
      spawnTileFeedback: spawnTileFeedback,
      spawnBuildingFeedback: spawnBuildingFeedback
    };
  }

  root.TaoyuanRenderer = createRenderer;
})(typeof globalThis !== 'undefined' ? globalThis : window);

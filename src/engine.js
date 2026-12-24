(function (root) {
  'use strict';

  const Data =
    typeof module !== 'undefined' && module.exports
      ? require('./data.js')
      : root.TaoyuanData;

  const SAVE_VERSION = 1;

  function clamp(v, min, max) {
    return Math.max(min, Math.min(max, v));
  }

  function nextRandom(state) {
    // Simple deterministic LCG so tests can seed cleanly
    state._rng = ((state._rng * 1664525 + 1013904223) >>> 0);
    return state._rng / 4294967296;
  }

  function pickOne(state, arr) {
    return arr[Math.floor(nextRandom(state) * arr.length) % arr.length];
  }

  function addItem(state, itemId, count) {
    if (!count || count <= 0) return;
    state.inventory[itemId] = (state.inventory[itemId] || 0) + count;
  }

  function hasItems(state, reqs) {
    const keys = Object.keys(reqs);
    for (let i = 0; i < keys.length; i++) {
      const k = keys[i];
      if ((state.inventory[k] || 0) < reqs[k]) return false;
    }
    return true;
  }

  function consumeItems(state, reqs) {
    if (!hasItems(state, reqs)) return false;
    const keys = Object.keys(reqs);
    for (let i = 0; i < keys.length; i++) {
      const k = keys[i];
      state.inventory[k] = (state.inventory[k] || 0) - reqs[k];
      if (state.inventory[k] <= 0) delete state.inventory[k];
    }
    return true;
  }

  function computeComfort(state) {
    let total = 0;
    for (let i = 0; i < state.decorations.length; i++) {
      const def = Data.DECORATIONS[state.decorations[i].type];
      if (def) total += def.comfort;
    }
    return total;
  }

  function getComfortBonusRate(state) {
    const comfort = computeComfort(state);
    // +5% per 20 comfort, capped at +60%
    return Math.min(0.6, Math.floor(comfort / 20) * 0.05);
  }

  function getUnlockedRadishes(state) {
    const comfort = computeComfort(state);
    return Data.RADISHES.filter(function (r) {
      return state.level >= r.unlockLevel || (r.unlockComfort > 0 && comfort >= r.unlockComfort);
    });
  }

  function syncRadishUnlocks(state) {
    const unlocked = getUnlockedRadishes(state);
    const newlyUnlocked = [];
    for (let i = 0; i < unlocked.length; i++) {
      const r = unlocked[i];
      if (!state.radishState[r.id]) {
        state.radishState[r.id] = { affection: 1, lastPetAt: 0 };
        newlyUnlocked.push(r);
      }
    }
    return newlyUnlocked;
  }

  function getXpForNextLevel(level) {
    if (level >= Data.LEVEL_XP.length) return null;
    return Data.LEVEL_XP[level];
  }

  function addXp(state, amount) {
    if (!amount || amount <= 0) return [];
    state.xp += amount;
    const levelUps = [];
    while (state.level < Data.LEVEL_XP.length && state.xp >= Data.LEVEL_XP[state.level]) {
      state.level += 1;
      const coinGift = Data.LEVEL_REWARDS[state.level - 1] || 50;
      state.coins += coinGift;
      const newRadishes = syncRadishUnlocks(state);
      levelUps.push({
        level: state.level,
        coinGift: coinGift,
        newRadishes: newRadishes.map(function (r) { return r.id; })
      });
    }
    return levelUps;
  }

  function createOrder(state) {
    state._orderSeq = (state._orderSeq || 0) + 1;
    const villager = pickOne(state, Data.VILLAGERS);

    // Candidate items unlocked at current level
    const unlockedCrops = Data.CROP_ORDER.filter(function (id) {
      return Data.CROPS[id].unlockLevel <= state.level;
    });
    const unlockedCrafts = Data.WORKSHOP_ORDER.filter(function (wid) {
      return state.workshops[wid] && state.workshops[wid].unlocked;
    }).map(function (wid) {
      return Data.WORKSHOPS[wid].productId;
    });
    const unlockedDishes = Data.RECIPE_ORDER.filter(function (rid) {
      return Data.RECIPES[rid].unlockLevel <= state.level;
    });

    const reqs = {};
    // Always ask for 1 crop, plus optionally 1 craft or dish
    const cropId = pickOne(state, unlockedCrops);
    reqs[cropId] = 2 + Math.floor(nextRandom(state) * 3); // 2..4

    const roll = nextRandom(state);
    if (unlockedDishes.length > 0 && roll < 0.55) {
      const dishId = pickOne(state, unlockedDishes);
      reqs[dishId] = 1 + (state.level >= 3 && nextRandom(state) < 0.35 ? 1 : 0);
    } else if (unlockedCrafts.length > 0 && roll < 0.85) {
      const craftId = pickOne(state, unlockedCrafts);
      reqs[craftId] = 1 + (nextRandom(state) < 0.35 ? 1 : 0);
    } else if (unlockedCrops.length > 1) {
      const secondCrop = unlockedCrops.find(function (id) { return id !== cropId; }) || cropId;
      reqs[secondCrop] = (reqs[secondCrop] || 0) + 2;
    }

    let baseValue = 0;
    Object.keys(reqs).forEach(function (itemId) {
      const meta = Data.ITEMS[itemId];
      baseValue += (meta ? meta.sellPrice : 10) * reqs[itemId];
    });

    const rewardCoins = Math.max(15, Math.round(baseValue * 1.25));
    const rewardXp = Math.max(10, Math.round(baseValue * 0.45));

    return {
      id: 'ord_' + state._orderSeq,
      villagerId: villager.id,
      villagerName: villager.name,
      villagerRole: villager.role,
      greeting: villager.greeting,
      reqs: reqs,
      rewardCoins: rewardCoins,
      rewardXp: rewardXp
    };
  }

  function createGuest(state) {
    const unlockedDishes = Data.RECIPE_ORDER.filter(function (rid) {
      return Data.RECIPES[rid].unlockLevel <= state.level;
    });
    if (unlockedDishes.length === 0) return null;
    const villager = pickOne(state, Data.VILLAGERS);
    const dishId = pickOne(state, unlockedDishes);
    const dish = Data.RECIPES[dishId];
    const qty = state.level >= 3 && nextRandom(state) < 0.35 ? 2 : 1;
    const rewardCoins = Math.round(dish.sellPrice * qty * 1.45);
    const rewardXp = Math.round(dish.xp * qty * 1.25) + 8;

    return {
      id: 'guest_' + (++state._orderSeq),
      villagerId: villager.id,
      villagerName: villager.name,
      villagerRole: villager.role,
      dishId: dishId,
      qty: qty,
      rewardCoins: rewardCoins,
      rewardXp: rewardXp,
      remainingTime: 180 // stays for 3 minutes before strolling back down
    };
  }

  function createInitialState(seed) {
    const state = {
      version: SAVE_VERSION,
      _rng: typeof seed === 'number' ? (seed >>> 0) || 123456 : 884217,
      _orderSeq: 0,
      coins: 55,
      xp: 0,
      level: 1,
      timeOfDay: 0.24, // Morning (approx 辰时)
      dayCount: 1,
      elapsedSec: 0,
      lastSavedAt: Date.now(),
      stats: {
        harvested: 0,
        cooked: 0,
        ordersCompleted: 0,
        guestsServed: 0,
        radishPets: 0
      },
      inventory: {
        wheat: 4,
        cabbage: 2
      },
      plots: [],
      workshops: {},
      decorations: [
        { id: 'dec_init_1', type: 'peach_tree', col: 1, row: 1 },
        { id: 'dec_init_2', type: 'stone_lantern', col: 4, row: 2 }
      ],
      _decSeq: 2,
      orders: [],
      guest: null,
      guestCooldown: 12,
      radishState: {}
    };

    for (let i = 0; i < 12; i++) {
      state.plots.push({
        index: i,
        unlocked: i < 6,
        cropId: i < 2 ? 'wheat' : (i === 2 ? 'cabbage' : null),
        progress: i === 0 ? 1 : (i === 1 ? 0.65 : (i === 2 ? 0.35 : 0)),
        watered: false
      });
    }

    Data.WORKSHOP_ORDER.forEach(function (wid) {
      const def = Data.WORKSHOPS[wid];
      state.workshops[wid] = {
        id: wid,
        unlocked: def.unlockCost === 0,
        queue: [], // [{ elapsed, duration }]
        readyCount: 0
      };
    });

    syncRadishUnlocks(state);
    for (let i = 0; i < 3; i++) {
      state.orders.push(createOrder(state));
    }
    state.guest = createGuest(state);
    return state;
  }

  function plantPlot(state, plotIndex, cropId) {
    const plot = state.plots[plotIndex];
    const crop = Data.CROPS[cropId];
    if (!plot || !crop) return { ok: false, reason: 'invalid_target' };
    if (!plot.unlocked) return { ok: false, reason: 'plot_locked' };
    if (plot.cropId) return { ok: false, reason: 'plot_occupied' };
    if (state.level < crop.unlockLevel) return { ok: false, reason: 'level_locked' };
    if (state.coins < crop.seedCost) return { ok: false, reason: 'insufficient_coins' };

    state.coins -= crop.seedCost;
    plot.cropId = cropId;
    plot.progress = 0;
    plot.watered = false;
    return { ok: true, cost: crop.seedCost };
  }

  function waterPlot(state, plotIndex) {
    const plot = state.plots[plotIndex];
    if (!plot || !plot.unlocked) return { ok: false, reason: 'invalid_target' };
    if (!plot.cropId) return { ok: false, reason: 'plot_empty' };
    if (plot.progress >= 1) return { ok: false, reason: 'already_ready' };
    if (plot.watered) return { ok: false, reason: 'already_watered' };

    plot.watered = true;
    // Also gives an immediate small splash boost (+12%) for instant gratification
    plot.progress = Math.min(1, plot.progress + 0.12);
    return { ok: true };
  }

  function harvestPlot(state, plotIndex) {
    const plot = state.plots[plotIndex];
    if (!plot || !plot.unlocked || !plot.cropId) return { ok: false, reason: 'nothing_to_harvest' };
    if (plot.progress < 1) return { ok: false, reason: 'not_ready' };

    const crop = Data.CROPS[plot.cropId];
    const yieldCount = crop.yieldCount;
    addItem(state, crop.id, yieldCount);
    state.stats.harvested += yieldCount;
    const levelUps = addXp(state, crop.xp);

    plot.cropId = null;
    plot.progress = 0;
    plot.watered = false;

    return {
      ok: true,
      cropId: crop.id,
      cropName: crop.name,
      yieldCount: yieldCount,
      xp: crop.xp,
      levelUps: levelUps
    };
  }

  function harvestAllReady(state) {
    const harvested = [];
    const levelUps = [];
    for (let i = 0; i < state.plots.length; i++) {
      if (state.plots[i].unlocked && state.plots[i].cropId && state.plots[i].progress >= 1) {
        const res = harvestPlot(state, i);
        if (res.ok) {
          harvested.push({ plotIndex: i, cropId: res.cropId, yieldCount: res.yieldCount, xp: res.xp });
          for (let j = 0; j < res.levelUps.length; j++) levelUps.push(res.levelUps[j]);
        }
      }
    }
    return { ok: harvested.length > 0, harvested: harvested, levelUps: levelUps };
  }

  function unlockPlot(state, plotIndex) {
    const plot = state.plots[plotIndex];
    if (!plot) return { ok: false, reason: 'invalid_target' };
    if (plot.unlocked) return { ok: false, reason: 'already_unlocked' };
    const reqLevel = Data.PLOT_UNLOCK_LEVELS[plotIndex] || 1;
    const cost = Data.PLOT_UNLOCK_COSTS[plotIndex] || 50;
    if (state.level < reqLevel) return { ok: false, reason: 'level_locked', reqLevel: reqLevel };
    if (state.coins < cost) return { ok: false, reason: 'insufficient_coins', cost: cost };

    state.coins -= cost;
    plot.unlocked = true;
    const levelUps = addXp(state, 10);
    return { ok: true, cost: cost, levelUps: levelUps };
  }

  function unlockWorkshop(state, workshopId) {
    const def = Data.WORKSHOPS[workshopId];
    const ws = state.workshops[workshopId];
    if (!def || !ws) return { ok: false, reason: 'invalid_target' };
    if (ws.unlocked) return { ok: false, reason: 'already_unlocked' };
    if (state.level < def.unlockLevel) return { ok: false, reason: 'level_locked', reqLevel: def.unlockLevel };
    if (state.coins < def.unlockCost) return { ok: false, reason: 'insufficient_coins', cost: def.unlockCost };

    state.coins -= def.unlockCost;
    ws.unlocked = true;
    const levelUps = addXp(state, 18);
    return { ok: true, cost: def.unlockCost, levelUps: levelUps };
  }

  function startWorkshopJob(state, workshopId) {
    const def = Data.WORKSHOPS[workshopId];
    const ws = state.workshops[workshopId];
    if (!def || !ws) return { ok: false, reason: 'invalid_target' };
    if (!ws.unlocked) return { ok: false, reason: 'workshop_locked' };
    if (ws.queue.length >= Data.WORKSHOP_MAX_QUEUE) return { ok: false, reason: 'queue_full' };
    if (!hasItems(state, def.inputs)) return { ok: false, reason: 'insufficient_ingredients' };

    consumeItems(state, def.inputs);
    ws.queue.push({ elapsed: 0, duration: def.duration });
    return { ok: true, queueLength: ws.queue.length };
  }

  function collectWorkshopJob(state, workshopId) {
    const def = Data.WORKSHOPS[workshopId];
    const ws = state.workshops[workshopId];
    if (!def || !ws) return { ok: false, reason: 'invalid_target' };
    if (!ws.unlocked || ws.readyCount <= 0) return { ok: false, reason: 'nothing_ready' };

    const count = ws.readyCount;
    ws.readyCount = 0;
    addItem(state, def.productId, count * def.yieldCount);
    const xpGain = count * def.xp;
    const levelUps = addXp(state, xpGain);
    return {
      ok: true,
      productId: def.productId,
      productName: def.productName,
      count: count * def.yieldCount,
      xp: xpGain,
      levelUps: levelUps
    };
  }

  function cookDish(state, recipeId) {
    const recipe = Data.RECIPES[recipeId];
    if (!recipe) return { ok: false, reason: 'invalid_target' };
    if (state.level < recipe.unlockLevel) return { ok: false, reason: 'level_locked' };
    if (!hasItems(state, recipe.inputs)) return { ok: false, reason: 'insufficient_ingredients' };

    consumeItems(state, recipe.inputs);
    addItem(state, recipe.id, 1);
    state.stats.cooked += 1;
    const levelUps = addXp(state, recipe.xp);
    return {
      ok: true,
      recipeId: recipe.id,
      recipeName: recipe.name,
      xp: recipe.xp,
      levelUps: levelUps
    };
  }

  function sellItem(state, itemId, qty) {
    const meta = Data.ITEMS[itemId];
    const count = Math.max(1, Math.floor(qty || 1));
    if (!meta) return { ok: false, reason: 'invalid_target' };
    if ((state.inventory[itemId] || 0) < count) return { ok: false, reason: 'insufficient_items' };

    const req = {};
    req[itemId] = count;
    consumeItems(state, req);
    const coins = meta.sellPrice * count;
    state.coins += coins;
    return { ok: true, coins: coins, count: count };
  }

  function fulfillOrder(state, orderId) {
    const idx = state.orders.findIndex(function (o) { return o.id === orderId; });
    if (idx < 0) return { ok: false, reason: 'invalid_order' };
    const order = state.orders[idx];
    if (!hasItems(state, order.reqs)) return { ok: false, reason: 'insufficient_items' };

    consumeItems(state, order.reqs);
    const bonusRate = getComfortBonusRate(state);
    const totalCoins = Math.round(order.rewardCoins * (1 + bonusRate));
    state.coins += totalCoins;
    state.stats.ordersCompleted += 1;
    const levelUps = addXp(state, order.rewardXp);
    const nextOrder = createOrder(state);
    state.orders.splice(idx, 1, nextOrder);

    return {
      ok: true,
      coins: totalCoins,
      bonusRate: bonusRate,
      xp: order.rewardXp,
      levelUps: levelUps,
      nextOrder: nextOrder
    };
  }

  function refreshOrder(state, orderId) {
    const idx = state.orders.findIndex(function (o) { return o.id === orderId; });
    if (idx < 0) return { ok: false, reason: 'invalid_order' };
    const nextOrder = createOrder(state);
    state.orders.splice(idx, 1, nextOrder);
    return { ok: true, nextOrder: nextOrder };
  }

  function serveGuest(state) {
    if (!state.guest) return { ok: false, reason: 'no_guest' };
    const g = state.guest;
    const req = {};
    req[g.dishId] = g.qty;
    if (!hasItems(state, req)) return { ok: false, reason: 'insufficient_items' };

    consumeItems(state, req);
    const bonusRate = getComfortBonusRate(state);
    const totalCoins = Math.round(g.rewardCoins * (1 + bonusRate));
    state.coins += totalCoins;
    state.stats.guestsServed += 1;
    const levelUps = addXp(state, g.rewardXp);
    const servedName = g.villagerName;
    state.guest = null;
    state.guestCooldown = 25;

    return {
      ok: true,
      villagerName: servedName,
      coins: totalCoins,
      xp: g.rewardXp,
      levelUps: levelUps
    };
  }

  function placeDecoration(state, type, col, row) {
    const def = Data.DECORATIONS[type];
    if (!def) return { ok: false, reason: 'invalid_decoration' };
    if (col < 0 || col >= Data.COURTYARD_COLS || row < 0 || row >= Data.COURTYARD_ROWS) {
      return { ok: false, reason: 'out_of_bounds' };
    }
    if (state.level < def.unlockLevel) return { ok: false, reason: 'level_locked' };
    const occupied = state.decorations.some(function (d) { return d.col === col && d.row === row; });
    if (occupied) return { ok: false, reason: 'tile_occupied' };
    if (state.coins < def.cost) return { ok: false, reason: 'insufficient_coins' };

    state.coins -= def.cost;
    const dec = { id: 'dec_' + (++state._decSeq), type: type, col: col, row: row };
    state.decorations.push(dec);
    const newRadishes = syncRadishUnlocks(state);
    const levelUps = addXp(state, 10);
    return {
      ok: true,
      decoration: dec,
      comfort: computeComfort(state),
      newRadishes: newRadishes,
      levelUps: levelUps
    };
  }

  function removeDecoration(state, col, row) {
    const idx = state.decorations.findIndex(function (d) { return d.col === col && d.row === row; });
    if (idx < 0) return { ok: false, reason: 'empty_tile' };
    const removed = state.decorations.splice(idx, 1)[0];
    const def = Data.DECORATIONS[removed.type];
    const refund = def ? Math.floor(def.cost * 0.6) : 0;
    state.coins += refund;
    return {
      ok: true,
      removed: removed,
      refund: refund,
      comfort: computeComfort(state)
    };
  }

  function interactRadish(state, radishId) {
    const def = Data.RADISHES.find(function (r) { return r.id === radishId; });
    if (!def || !state.radishState[radishId]) return { ok: false, reason: 'radish_locked' };
    const rs = state.radishState[radishId];
    const line = pickOne(state, def.lines);
    const nowSec = state.elapsedSec;
    let bonusCoins = 0;
    let bonusXp = 0;
    if (nowSec - (rs.lastPetAt || 0) >= 15) {
      rs.lastPetAt = nowSec;
      rs.affection = (rs.affection || 1) + 1;
      state.stats.radishPets += 1;
      bonusCoins = 3 + Math.min(8, state.level);
      bonusXp = 3;
      state.coins += bonusCoins;
    }
    const levelUps = bonusXp > 0 ? addXp(state, bonusXp) : [];
    return {
      ok: true,
      radishId: radishId,
      name: def.name,
      line: line,
      affection: rs.affection,
      bonusCoins: bonusCoins,
      bonusXp: bonusXp,
      levelUps: levelUps
    };
  }

  function tick(state, dtSec) {
    if (!dtSec || dtSec <= 0) return { cropsMatured: 0, jobsFinished: 0, guestArrived: false };
    const dt = Math.min(dtSec, Data.MAX_OFFLINE_SECONDS);
    state.elapsedSec += dt;

    // Advance day-night cycle
    const prevTime = state.timeOfDay;
    state.timeOfDay = (state.timeOfDay + dt / Data.DAY_LENGTH_SECONDS) % 1;
    if (state.timeOfDay < prevTime) {
      state.dayCount += 1;
    }

    // Advance plots
    let cropsMatured = 0;
    for (let i = 0; i < state.plots.length; i++) {
      const p = state.plots[i];
      if (p.unlocked && p.cropId && p.progress < 1) {
        const crop = Data.CROPS[p.cropId];
        if (crop) {
          const mult = p.watered ? Data.WATER_SPEED_MULTIPLIER : 1;
          p.progress = Math.min(1, p.progress + (dt * mult) / crop.growTime);
          if (p.progress >= 1) cropsMatured += 1;
        }
      }
    }

    // Advance workshops
    let jobsFinished = 0;
    Data.WORKSHOP_ORDER.forEach(function (wid) {
      const ws = state.workshops[wid];
      if (!ws || !ws.unlocked || ws.queue.length === 0) return;
      let remainingDt = dt;
      while (remainingDt > 0 && ws.queue.length > 0) {
        const job = ws.queue[0];
        const needed = job.duration - job.elapsed;
        if (remainingDt >= needed) {
          remainingDt -= needed;
          ws.queue.shift();
          ws.readyCount += 1;
          jobsFinished += 1;
        } else {
          job.elapsed += remainingDt;
          remainingDt = 0;
        }
      }
    });

    // Advance visiting guest
    let guestArrived = false;
    if (state.guest) {
      state.guest.remainingTime -= dt;
      if (state.guest.remainingTime <= 0) {
        state.guest = null;
        state.guestCooldown = 20;
      }
    } else {
      state.guestCooldown -= dt;
      if (state.guestCooldown <= 0) {
        state.guest = createGuest(state);
        state.guestCooldown = 30;
        guestArrived = !!state.guest;
      }
    }

    return {
      cropsMatured: cropsMatured,
      jobsFinished: jobsFinished,
      guestArrived: guestArrived
    };
  }

  function getShichenLabel(timeOfDay) {
    // 12 traditional Chinese double-hours mapped to 0..1 (0 = midnight, 0.25 = 6am, 0.5 = noon, 0.75 = 6pm)
    const names = [
      '子时·夜半', '丑时·鸡鸣', '寅时·平旦', '卯时·日出',
      '辰时·食时', '巳时·隅中', '午时·日中', '未时·日昳',
      '申时·哺时', '酉时·日入', '戌时·黄昏', '亥时·人定'
    ];
    const idx = Math.floor(((timeOfDay % 1) + 1) % 1 * 12) % 12;
    return names[idx];
  }

  function serializeState(state) {
    state.lastSavedAt = Date.now();
    return JSON.stringify(state);
  }

  function deserializeState(jsonStr, nowMs) {
    try {
      if (!jsonStr || typeof jsonStr !== 'string') return { state: createInitialState(), offlineSec: 0, recovered: false };
      const parsed = JSON.parse(jsonStr);
      if (!parsed || typeof parsed !== 'object' || !Array.isArray(parsed.plots) || !parsed.workshops) {
        return { state: createInitialState(), offlineSec: 0, recovered: false };
      }

      // Merge gently with defaults to survive schema additions
      const base = createInitialState();
      const state = Object.assign(base, parsed);
      state.stats = Object.assign(base.stats, parsed.stats || {});
      state.inventory = parsed.inventory && typeof parsed.inventory === 'object' ? parsed.inventory : {};
      state.decorations = Array.isArray(parsed.decorations) ? parsed.decorations : base.decorations;
      state.orders = Array.isArray(parsed.orders) && parsed.orders.length > 0 ? parsed.orders : base.orders;
      state.radishState = parsed.radishState && typeof parsed.radishState === 'object' ? parsed.radishState : base.radishState;
      Data.WORKSHOP_ORDER.forEach(function (wid) {
        if (!state.workshops[wid]) state.workshops[wid] = base.workshops[wid];
      });
      syncRadishUnlocks(state);

      const now = typeof nowMs === 'number' ? nowMs : Date.now();
      let offlineSec = 0;
      if (typeof state.lastSavedAt === 'number' && now > state.lastSavedAt) {
        offlineSec = clamp((now - state.lastSavedAt) / 1000, 0, Data.MAX_OFFLINE_SECONDS);
        if (offlineSec >= 2) {
          tick(state, offlineSec);
        }
      }
      state.lastSavedAt = now;
      return { state: state, offlineSec: Math.floor(offlineSec), recovered: true };
    } catch (e) {
      return { state: createInitialState(), offlineSec: 0, recovered: false };
    }
  }

  const Engine = {
    createInitialState: createInitialState,
    plantPlot: plantPlot,
    waterPlot: waterPlot,
    harvestPlot: harvestPlot,
    harvestAllReady: harvestAllReady,
    unlockPlot: unlockPlot,
    unlockWorkshop: unlockWorkshop,
    startWorkshopJob: startWorkshopJob,
    collectWorkshopJob: collectWorkshopJob,
    cookDish: cookDish,
    sellItem: sellItem,
    fulfillOrder: fulfillOrder,
    refreshOrder: refreshOrder,
    serveGuest: serveGuest,
    placeDecoration: placeDecoration,
    removeDecoration: removeDecoration,
    interactRadish: interactRadish,
    tick: tick,
    computeComfort: computeComfort,
    getComfortBonusRate: getComfortBonusRate,
    getUnlockedRadishes: getUnlockedRadishes,
    getXpForNextLevel: getXpForNextLevel,
    getShichenLabel: getShichenLabel,
    hasItems: hasItems,
    serializeState: serializeState,
    deserializeState: deserializeState
  };

  if (typeof module !== 'undefined' && module.exports) {
    module.exports = Engine;
  }
  root.TaoyuanEngine = Engine;
})(typeof globalThis !== 'undefined' ? globalThis : window);

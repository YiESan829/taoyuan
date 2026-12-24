'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const Data = require('../src/data.js');
const Engine = require('../src/engine.js');

test('initial state starts with 6 unlocked plots, 1 unlocked mill, starter decorations, 3 orders, and 2 radishes', () => {
  const s = Engine.createInitialState(42);
  assert.equal(s.level, 1);
  assert.equal(s.plots.filter((p) => p.unlocked).length, 6);
  assert.equal(s.workshops.mill.unlocked, true);
  assert.equal(s.workshops.tofu.unlocked, false);
  assert.equal(s.orders.length, 3);
  assert.ok(s.guest);
  assert.equal(Engine.getUnlockedRadishes(s).length, 2);
  assert.equal(Engine.computeComfort(s), 33); // peach_tree(15) + stone_lantern(18)
});

test('farming lifecycle: plant, water boost, tick growth, harvest, and batch harvest', () => {
  const s = Engine.createInitialState(101);
  const startCoins = s.coins;
  // Plot 3 is unlocked and empty
  const planted = Engine.plantPlot(s, 3, 'wheat');
  assert.equal(planted.ok, true);
  assert.equal(s.coins, startCoins - Data.CROPS.wheat.seedCost);
  assert.equal(s.plots[3].cropId, 'wheat');

  // Cannot double-plant
  assert.equal(Engine.plantPlot(s, 3, 'wheat').ok, false);

  // Water gives immediate boost and accelerates growth
  const watered = Engine.waterPlot(s, 3);
  assert.equal(watered.ok, true);
  assert.ok(s.plots[3].progress > 0);
  assert.equal(Engine.waterPlot(s, 3).ok, false);

  // Tick enough time for watered wheat to mature (12s / 1.65 ~ 7.3s)
  Engine.tick(s, 8);
  assert.equal(s.plots[3].progress, 1);

  const prevWheat = s.inventory.wheat || 0;
  const harv = Engine.harvestPlot(s, 3);
  assert.equal(harv.ok, true);
  assert.equal(s.inventory.wheat, prevWheat + Data.CROPS.wheat.yieldCount);
  assert.equal(s.plots[3].cropId, null);

  // Batch harvest plot 0 (already mature at start) and plot 1 (matured during 8s tick)
  const batch = Engine.harvestAllReady(s);
  assert.equal(batch.ok, true);
  assert.ok(batch.harvested.length >= 2);
});

test('unlocking plot validates level and coins', () => {
  const s = Engine.createInitialState(7);
  s.coins = 5;
  assert.equal(Engine.unlockPlot(s, 6).reason, 'insufficient_coins');
  s.coins = 100;
  assert.equal(Engine.unlockPlot(s, 6).ok, true);
  assert.equal(s.plots[6].unlocked, true);
  // Plot 7 requires level 2
  assert.equal(Engine.unlockPlot(s, 7).reason, 'level_locked');
});

test('workshop queue processes jobs over time and collects output', () => {
  const s = Engine.createInitialState(11);
  s.inventory.wheat = 6;
  assert.equal(Engine.startWorkshopJob(s, 'mill').ok, true);
  assert.equal(Engine.startWorkshopJob(s, 'mill').ok, true);
  assert.equal(s.inventory.wheat, 2);
  assert.equal(s.workshops.mill.queue.length, 2);

  // Advance 25s -> both 12s jobs finish
  const tickRes = Engine.tick(s, 25);
  assert.equal(tickRes.jobsFinished, 2);
  assert.equal(s.workshops.mill.readyCount, 2);

  const col = Engine.collectWorkshopJob(s, 'mill');
  assert.equal(col.ok, true);
  assert.equal(col.count, 2);
  assert.equal(s.inventory.flour, 2);
});

test('kitchen cooking consumes ingredients, creates dish, and grants XP', () => {
  const s = Engine.createInitialState(19);
  s.inventory.cabbage = 2;
  const xpBefore = s.xp;
  const cooked = Engine.cookDish(s, 'stir_fry_cabbage');
  assert.equal(cooked.ok, true);
  assert.equal(s.inventory.stir_fry_cabbage, 1);
  assert.equal(s.inventory.cabbage || 0, 0);
  assert.equal(s.xp, xpBefore + Data.RECIPES.stir_fry_cabbage.xp);

  // Insufficient ingredients rejected
  assert.equal(Engine.cookDish(s, 'stir_fry_cabbage').reason, 'insufficient_ingredients');
});

test('orders and visiting guests apply comfort bonus and replace order', () => {
  const s = Engine.createInitialState(33);
  const order = s.orders[0];
  Object.keys(order.reqs).forEach((k) => {
    s.inventory[k] = (s.inventory[k] || 0) + order.reqs[k];
  });
  const coinsBefore = s.coins;
  const res = Engine.fulfillOrder(s, order.id);
  assert.equal(res.ok, true);
  // Comfort is 33 -> +5% bonus
  assert.equal(res.bonusRate, 0.05);
  assert.equal(s.coins, coinsBefore + Math.round(order.rewardCoins * 1.05));
  assert.notEqual(s.orders[0].id, order.id);

  // Serve visiting guest
  const guest = s.guest;
  s.inventory[guest.dishId] = guest.qty;
  const gRes = Engine.serveGuest(s);
  assert.equal(gRes.ok, true);
  assert.equal(s.guest, null);
  assert.equal(s.stats.guestsServed, 1);
});

test('decorations update comfort, reject overlap, unlock comfort radish, and refund on removal', () => {
  const s = Engine.createInitialState(55);
  s.coins = 500;
  // Occupied tile (1, 1) has starter peach_tree
  assert.equal(Engine.placeDecoration(s, 'bamboo', 1, 1).reason, 'tile_occupied');
  // Valid placement
  const placed = Engine.placeDecoration(s, 'peach_tree', 2, 2);
  assert.equal(placed.ok, true);
  assert.equal(placed.comfort, 48); // 33 + 15 -> unlocks chanzui (comfort >= 35)!
  assert.ok(s.radishState.chanzui);

  const coinsBeforeRemove = s.coins;
  const removed = Engine.removeDecoration(s, 2, 2);
  assert.equal(removed.ok, true);
  assert.equal(removed.refund, Math.floor(Data.DECORATIONS.peach_tree.cost * 0.6));
  assert.equal(s.coins, coinsBeforeRemove + removed.refund);
});

test('radish interaction grants line and cooldown-gated gift', () => {
  const s = Engine.createInitialState(99);
  Engine.tick(s, 20);
  const first = Engine.interactRadish(s, 'gengtian');
  assert.equal(first.ok, true);
  assert.ok(first.line.length > 0);
  assert.ok(first.bonusCoins > 0);

  // Immediate second tap still talks, no duplicate coin burst during cooldown
  const second = Engine.interactRadish(s, 'gengtian');
  assert.equal(second.ok, true);
  assert.equal(second.bonusCoins, 0);
});

test('serialization round-trip applies offline catch-up and handles corrupted JSON safely', () => {
  const s = Engine.createInitialState(77);
  Engine.plantPlot(s, 4, 'wheat');
  const saved = Engine.serializeState(s);
  const futureNow = s.lastSavedAt + 30 * 1000;
  const loaded = Engine.deserializeState(saved, futureNow);
  assert.equal(loaded.recovered, true);
  assert.equal(loaded.offlineSec, 30);
  assert.equal(loaded.state.plots[4].progress, 1);

  const corrupt = Engine.deserializeState('{not valid json');
  assert.equal(corrupt.recovered, false);
  assert.equal(corrupt.state.level, 1);
});

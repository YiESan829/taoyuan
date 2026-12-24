(function (root) {
  'use strict';

  const Data = root.TaoyuanData;
  const Engine = root.TaoyuanEngine;
  const SAVE_KEY = 'taoyuan_singleplayer_save_v1';

  function initGame() {
    const audio = root.TaoyuanAudio();

    // Load or initialize state
    let state;
    let offlineSec = 0;
    try {
      const saved = root.localStorage ? root.localStorage.getItem(SAVE_KEY) : null;
      if (saved) {
        const loaded = Engine.deserializeState(saved, Date.now());
        state = loaded.state;
        offlineSec = loaded.offlineSec;
      } else {
        state = Engine.createInitialState();
      }
    } catch (e) {
      state = Engine.createInitialState();
    }

    // UI state
    let selectedSeed = 'wheat';
    let timeSpeed = 1;
    let openModal = null; // 'workshop' | 'kitchen' | 'orders' | 'bag' | 'settings' | 'levelup'
    let bagTab = 'warehouse'; // 'warehouse' | 'radishes'
    let decorateMode = false;
    let selectedDeco = 'peach_tree'; // or '__remove__'
    let lastLevelUpInfo = null;
    let dirtySave = false;
    let saveTimer = 0;
    let modalRefreshTimer = 0;

    // DOM refs
    const canvas = document.getElementById('game-canvas');
    const elLevelSeal = document.getElementById('hud-level-seal');
    const elXpFill = document.getElementById('hud-xp-fill');
    const elXpText = document.getElementById('hud-xp-text');
    const elCoins = document.getElementById('hud-coins');
    const elComfort = document.getElementById('hud-comfort');
    const elComfortBonus = document.getElementById('hud-comfort-bonus');
    const elShichen = document.getElementById('hud-shichen');
    const elSpeedBtn = document.getElementById('btn-speed');
    const elMuteBtn = document.getElementById('btn-mute');
    const elSeedBar = document.getElementById('seed-bar');
    const elHarvestAllBtn = document.getElementById('btn-harvest-all');
    const elDecoBanner = document.getElementById('deco-banner');
    const elDecoNavBtn = document.getElementById('nav-deco');
    const elBadgeWorkshop = document.getElementById('badge-workshop');
    const elBadgeKitchen = document.getElementById('badge-kitchen');
    const elBadgeOrders = document.getElementById('badge-orders');
    const elModalBackdrop = document.getElementById('modal-backdrop');
    const elModalTitle = document.getElementById('modal-title');
    const elModalBody = document.getElementById('modal-body');
    const elToastStack = document.getElementById('toast-stack');

    function showToast(msg) {
      const div = document.createElement('div');
      div.className = 'toast';
      div.textContent = msg;
      elToastStack.appendChild(div);
      setTimeout(function () {
        if (div.parentNode) div.parentNode.removeChild(div);
      }, 2400);
    }

    function saveNow() {
      try {
        if (root.localStorage) {
          root.localStorage.setItem(SAVE_KEY, Engine.serializeState(state));
        }
      } catch (e) {
        // Ignore storage quota errors
      }
      dirtySave = false;
    }

    function markDirty() {
      dirtySave = true;
    }

    function handleLevelUps(levelUps) {
      if (!levelUps || levelUps.length === 0) return;
      audio.playLevelUp();
      lastLevelUpInfo = levelUps[levelUps.length - 1];
      openModal = 'levelup';
      renderModal();
      renderSeedBar();
      renderDecoBanner();
    }

    const renderer = root.TaoyuanRenderer(
      canvas,
      function () { return state; },
      {
        isDecorateMode: function () { return decorateMode; },
        onPlotInteract: function (plotIndex, isDrag) {
          const plot = state.plots[plotIndex];
          if (!plot) return;

          // Locked plot -> unlock on direct click (not accidental drag)
          if (!plot.unlocked) {
            if (isDrag) return;
            const res = Engine.unlockPlot(state, plotIndex);
            if (res.ok) {
              audio.playCoin();
              renderer.spawnPlotFeedback(plotIndex, '⛏️ 开垦成功!', '#F7E096');
              handleLevelUps(res.levelUps);
              markDirty();
              updateHud();
            } else if (res.reason === 'level_locked') {
              showToast('需要桃源达到 Lv.' + res.reqLevel + ' 才能开垦这块梯田');
            } else if (res.reason === 'insufficient_coins') {
              showToast('铜钱不足，开垦需要 ' + res.cost + ' 文');
            }
            return;
          }

          // Ready crop -> always harvest!
          if (plot.cropId && plot.progress >= 1) {
            const h = Engine.harvestPlot(state, plotIndex);
            if (h.ok) {
              audio.playHarvest();
              const crop = Data.CROPS[h.cropId];
              renderer.spawnPlotFeedback(plotIndex, '+' + h.yieldCount + ' ' + crop.icon + crop.name, '#FFE88A');
              handleLevelUps(h.levelUps);
              markDirty();
              updateHud();
            }
            return;
          }

          // Growing dry crop -> water to boost!
          if (plot.cropId && plot.progress < 1) {
            if (!plot.watered) {
              const w = Engine.waterPlot(state, plotIndex);
              if (w.ok) {
                audio.playWater();
                renderer.spawnPlotFeedback(plotIndex, '💧 浇水加速!', '#9FE8F5');
                markDirty();
              }
            } else if (!isDrag) {
              const crop = Data.CROPS[plot.cropId];
              showToast(crop.name + '正在茁壮成长（' + Math.round(plot.progress * 100) + '%）');
            }
            return;
          }

          // Empty plot -> plant selected seed!
          if (!plot.cropId) {
            const p = Engine.plantPlot(state, plotIndex, selectedSeed);
            if (p.ok) {
              audio.playPlant();
              const crop = Data.CROPS[selectedSeed];
              renderer.spawnPlotFeedback(plotIndex, '播下 ' + crop.icon, '#B6F29E');
              markDirty();
              updateHud();
            } else if (!isDrag) {
              if (p.reason === 'insufficient_coins') {
                showToast('铜钱不足，可以先交付订单或出售仓房作物~');
              } else if (p.reason === 'level_locked') {
                showToast('该作物尚未解锁');
              }
            }
          }
        },
        onBuildingClick: function (buildingId) {
          audio.playClick();
          setDecorateMode(false);
          openModal = buildingId;
          renderModal();
        },
        onRadishTap: function (radishId) {
          const res = Engine.interactRadish(state, radishId);
          if (res.ok) {
            audio.playRadish();
            renderer.showRadishBubble(radishId, res.name + '：' + res.line);
            if (res.bonusCoins > 0) {
              showToast('摸了摸' + res.name + '，开心掉落 +' + res.bonusCoins + '文 铜钱！');
              handleLevelUps(res.levelUps);
            }
            markDirty();
            updateHud();
          }
        },
        onCourtyardClick: function (col, row) {
          if (!decorateMode) {
            setDecorateMode(true);
            showToast('已进入庭院装扮模式，点击草地空位即可摆放摆件~');
            return;
          }
          if (selectedDeco === '__remove__') {
            const rem = Engine.removeDecoration(state, col, row);
            if (rem.ok) {
              audio.playCoin();
              renderer.spawnTileFeedback(col, row, '收回 +' + rem.refund + '文', '#F6D788');
              markDirty();
              updateHud();
            } else {
              showToast('这格草地上没有可收回的摆件');
            }
            return;
          }
          const placed = Engine.placeDecoration(state, selectedDeco, col, row);
          if (placed.ok) {
            audio.playHarvest();
            const def = Data.DECORATIONS[selectedDeco];
            renderer.spawnTileFeedback(col, row, def.icon + ' 舒适度+' + def.comfort, '#FFD4E0');
            if (placed.newRadishes && placed.newRadishes.length > 0) {
              showToast('🎉 新伙伴「' + placed.newRadishes[0].name + '」来到萝萝山啦！');
            }
            handleLevelUps(placed.levelUps);
            markDirty();
            updateHud();
          } else if (placed.reason === 'tile_occupied') {
            showToast('这格已经有摆件了，可切换到「收回」模式移走');
          } else if (placed.reason === 'insufficient_coins') {
            showToast('铜钱不足，去完成几个订单攒攒钱吧~');
          } else if (placed.reason === 'level_locked') {
            showToast('桃源等级不足，暂未解锁该摆件');
          }
        }
      }
    );

    function setDecorateMode(flag) {
      decorateMode = !!flag;
      elDecoBanner.classList.toggle('open', decorateMode);
      elDecoNavBtn.classList.toggle('active', decorateMode);
      if (decorateMode) {
        openModal = null;
        elModalBackdrop.classList.remove('open');
        renderDecoBanner();
      }
    }

    function renderSeedBar() {
      elSeedBar.innerHTML = '';
      Data.CROP_ORDER.forEach(function (cid) {
        const crop = Data.CROPS[cid];
        const locked = state.level < crop.unlockLevel;
        const btn = document.createElement('button');
        btn.className = 'seed-pill' + (selectedSeed === cid ? ' selected' : '') + (locked ? ' locked' : '');
        btn.title = crop.name + ' · 生长' + crop.growTime + '秒 · ' + crop.desc;
        btn.innerHTML =
          '<span class="seed-icon">' + crop.icon + '</span>' +
          '<span class="seed-name">' + crop.name + '</span>' +
          '<span class="seed-cost">' + (locked ? 'Lv.' + crop.unlockLevel : crop.seedCost + '文') + '</span>';
        btn.addEventListener('click', function () {
          if (locked) {
            showToast(crop.name + '将在桃源 Lv.' + crop.unlockLevel + ' 解锁');
            return;
          }
          audio.playClick();
          selectedSeed = cid;
          setDecorateMode(false);
          renderSeedBar();
        });
        elSeedBar.appendChild(btn);
      });
    }

    function renderDecoBanner() {
      elDecoBanner.innerHTML = '';

      const exitBtn = document.createElement('button');
      exitBtn.className = 'deco-chip';
      exitBtn.textContent = '✓ 完成装扮';
      exitBtn.addEventListener('click', function () {
        audio.playClick();
        setDecorateMode(false);
      });
      elDecoBanner.appendChild(exitBtn);

      const remBtn = document.createElement('button');
      remBtn.className = 'deco-chip danger' + (selectedDeco === '__remove__' ? ' selected' : '');
      remBtn.textContent = '🧹 收回(返60%)';
      remBtn.addEventListener('click', function () {
        audio.playClick();
        selectedDeco = '__remove__';
        renderDecoBanner();
      });
      elDecoBanner.appendChild(remBtn);

      Data.DECORATION_ORDER.forEach(function (did) {
        const def = Data.DECORATIONS[did];
        const locked = state.level < def.unlockLevel;
        const btn = document.createElement('button');
        btn.className =
          'deco-chip' +
          (selectedDeco === did ? ' selected' : '') +
          (locked ? ' locked' : '');
        btn.textContent =
          def.icon + ' ' + def.name + (locked ? ' (Lv.' + def.unlockLevel + ')' : ' ' + def.cost + '文 · +' + def.comfort);
        btn.addEventListener('click', function () {
          if (locked) {
            showToast(def.name + '将在 Lv.' + def.unlockLevel + ' 解锁');
            return;
          }
          audio.playClick();
          selectedDeco = did;
          renderDecoBanner();
        });
        elDecoBanner.appendChild(btn);
      });
    }

    function formatReqTags(reqs) {
      return Object.keys(reqs)
        .map(function (itemId) {
          const meta = Data.ITEMS[itemId] || { name: itemId, icon: '📦' };
          const have = state.inventory[itemId] || 0;
          const need = reqs[itemId];
          const ok = have >= need;
          return (
            '<span class="req-tag ' + (ok ? 'ok' : 'miss') + '">' +
            meta.icon + ' ' + meta.name + ' ' + have + '/' + need +
            '</span>'
          );
        })
        .join('');
    }

    function renderModal() {
      if (!openModal) {
        elModalBackdrop.classList.remove('open');
        return;
      }
      elModalBackdrop.classList.add('open');

      if (openModal === 'workshop') {
        elModalTitle.innerHTML = '⚙️ 山间工坊';
        let html = '<p class="section-hint">将梯田收获的原料送入工坊细作，每个工坊最多可排 3 份工单，离线也会继续运转。</p><div class="card-grid">';
        Data.WORKSHOP_ORDER.forEach(function (wid) {
          const def = Data.WORKSHOPS[wid];
          const ws = state.workshops[wid];
          const lockedLevel = state.level < def.unlockLevel;
          if (!ws.unlocked) {
            html +=
              '<div class="item-card ' + (lockedLevel ? 'locked' : '') + '">' +
              '<div><div class="card-head"><span class="card-name">' + def.icon + ' ' + def.name + '</span><span class="stat-sub">产：' + def.productIcon + def.productName + '</span></div>' +
              '<div class="card-desc">' + def.desc + '</div></div>' +
              '<div class="card-actions"><span class="stat-sub">' + (lockedLevel ? '需要 Lv.' + def.unlockLevel : '建造花费 ' + def.unlockCost + ' 文') + '</span>' +
              '<button class="btn btn-gold" data-action="unlock-ws" data-id="' + wid + '" ' + (lockedLevel || state.coins < def.unlockCost ? 'disabled' : '') + '>修建工坊</button></div>' +
              '</div>';
          } else {
            const canMake = Engine.hasItems(state, def.inputs) && ws.queue.length < Data.WORKSHOP_MAX_QUEUE;
            let statusText = '空闲中';
            if (ws.queue.length > 0) {
              const cur = ws.queue[0];
              const rem = Math.max(0, Math.ceil(cur.duration - cur.elapsed));
              statusText = '加工中：剩 ' + rem + '秒（队列 ' + ws.queue.length + '/' + Data.WORKSHOP_MAX_QUEUE + '）';
            }
            html +=
              '<div class="item-card ' + (ws.readyCount > 0 ? 'highlight' : '') + '">' +
              '<div><div class="card-head"><span class="card-name">' + def.icon + ' ' + def.name + ' → ' + def.productIcon + def.productName + '</span><span class="stat-sub">' + def.duration + '秒</span></div>' +
              '<div class="card-desc">' + statusText + '</div></div>' +
              '<div class="req-row">' + formatReqTags(def.inputs) + '</div>' +
              '<div class="card-actions">' +
              (ws.readyCount > 0
                ? '<button class="btn btn-gold" data-action="collect-ws" data-id="' + wid + '">收取 ' + def.productIcon + '×' + ws.readyCount + '</button>'
                : '<span class="stat-sub">仓房存量：' + (state.inventory[def.productId] || 0) + '</span>') +
              '<button class="btn btn-primary" data-action="start-ws" data-id="' + wid + '" ' + (canMake ? '' : 'disabled') + '>开始加工</button>' +
              '</div></div>';
          }
        });
        html += '</div>';
        elModalBody.innerHTML = html;
      } else if (openModal === 'kitchen') {
        elModalTitle.innerHTML = '🍳 农家灶台';
        const guestDishId = state.guest ? state.guest.dishId : null;
        let html = '<p class="section-hint">柴火生烟，现炒现出锅！做好的热菜可用来交付蒲公英订单，或招待山门来访的食客。</p><div class="card-grid">';
        Data.RECIPE_ORDER.forEach(function (rid) {
          const r = Data.RECIPES[rid];
          const locked = state.level < r.unlockLevel;
          const canCook = !locked && Engine.hasItems(state, r.inputs);
          const isWanted = guestDishId === rid;
          html +=
            '<div class="item-card ' + (locked ? 'locked' : (isWanted ? 'highlight' : '')) + '">' +
            '<div><div class="card-head"><span class="card-name">' + r.icon + ' ' + r.name + (isWanted ? ' <span class="req-tag ok">食客想吃</span>' : '') + '</span><span class="stat-sub">+' + r.xp + '经验</span></div>' +
            '<div class="card-desc">' + r.desc + '</div></div>' +
            '<div class="req-row">' + formatReqTags(r.inputs) + '</div>' +
            '<div class="card-actions"><span class="stat-sub">' + (locked ? 'Lv.' + r.unlockLevel + ' 解锁' : '已有：' + (state.inventory[rid] || 0) + ' 份') + '</span>' +
            '<button class="btn btn-primary" data-action="cook" data-id="' + rid + '" ' + (canCook ? '' : 'disabled') + '>生火下厨</button></div>' +
            '</div>';
        });
        html += '</div>';
        elModalBody.innerHTML = html;
      } else if (openModal === 'orders') {
        elModalTitle.innerHTML = '📮 蒲公英订单与来访食客';
        const bonusPct = Math.round(Engine.getComfortBonusRate(state) * 100);
        let html = '<p class="section-hint">当前庭院舒适度提供 <strong>+' + bonusPct + '%</strong> 铜钱加成（装扮庭院可进一步提升）。</p>';

        // Visiting Guest card
        if (state.guest) {
          const g = state.guest;
          const dish = Data.RECIPES[g.dishId];
          const gReq = {};
          gReq[g.dishId] = g.qty;
          const canServe = Engine.hasItems(state, gReq);
          const payout = Math.round(g.rewardCoins * (1 + Engine.getComfortBonusRate(state)));
          html +=
            '<div class="item-card highlight">' +
            '<div class="card-head"><span class="card-name">🏮 山门食客 · ' + g.villagerName + '（' + g.villagerRole + '）</span>' +
            '<span class="stat-sub">停留 ' + Math.max(1, Math.ceil(g.remainingTime)) + '秒</span></div>' +
            '<div class="card-desc">「闻到灶台飘香，特来求一碗热腾腾的 ' + dish.name + '！」</div>' +
            '<div class="req-row">' + formatReqTags(gReq) + '</div>' +
            '<div class="card-actions"><span class="stat-val">赏金：🪙 ' + payout + ' 文 · ✨ ' + g.rewardXp + ' 经验</span>' +
            '<button class="btn btn-gold" data-action="serve-guest" ' + (canServe ? '' : 'disabled') + '>端菜招待</button></div>' +
            '</div>';
        } else {
          html += '<div class="item-card"><div class="card-desc">山门清静，下一位食客正在上山途中（约 ' + Math.max(1, Math.ceil(state.guestCooldown)) + ' 秒后到达）…</div></div>';
        }

        // 3 Dandelion villager orders
        html += '<div class="card-grid">';
        state.orders.forEach(function (ord) {
          const canFulfill = Engine.hasItems(state, ord.reqs);
          const payout = Math.round(ord.rewardCoins * (1 + Engine.getComfortBonusRate(state)));
          html +=
            '<div class="item-card ' + (canFulfill ? 'highlight' : '') + '">' +
            '<div><div class="card-head"><span class="card-name">📜 ' + ord.villagerName + '</span><span class="stat-sub">' + ord.villagerRole + '</span></div>' +
            '<div class="card-desc">' + ord.greeting + '</div></div>' +
            '<div class="req-row">' + formatReqTags(ord.reqs) + '</div>' +
            '<div class="card-actions"><span class="stat-val">🪙 ' + payout + ' · ✨ ' + ord.rewardXp + '</span>' +
            '<div style="display:flex;gap:6px;">' +
            '<button class="btn btn-outline" data-action="refresh-order" data-id="' + ord.id + '" title="免费换一张订单">换单</button>' +
            '<button class="btn btn-primary" data-action="fulfill-order" data-id="' + ord.id + '" ' + (canFulfill ? '' : 'disabled') + '>交付</button>' +
            '</div></div></div>';
        });
        html += '</div>';
        elModalBody.innerHTML = html;
      } else if (openModal === 'bag') {
        elModalTitle.innerHTML = '🎒 仓房与小萝卜人';
        let html =
          '<div class="tab-strip">' +
          '<button class="tab-btn ' + (bagTab === 'warehouse' ? 'active' : '') + '" data-action="bag-tab" data-id="warehouse">仓房物资</button>' +
          '<button class="tab-btn ' + (bagTab === 'radishes' ? 'active' : '') + '" data-action="bag-tab" data-id="radishes">萝萝名册（' + Engine.getUnlockedRadishes(state).length + '/' + Data.RADISHES.length + '）</button>' +
          '</div>';

        if (bagTab === 'warehouse') {
          const itemIds = Object.keys(state.inventory).filter(function (k) { return state.inventory[k] > 0; });
          if (itemIds.length === 0) {
            html += '<p class="section-hint">仓房空空如也，快去梯田收割作物吧~</p>';
          } else {
            html += '<div class="card-grid">';
            itemIds.forEach(function (id) {
              const meta = Data.ITEMS[id] || { name: id, icon: '📦', sellPrice: 5 };
              const count = state.inventory[id];
              html +=
                '<div class="item-card">' +
                '<div class="card-head"><span class="card-name">' + meta.icon + ' ' + meta.name + '</span><span class="stat-val">×' + count + '</span></div>' +
                '<div class="card-actions"><span class="stat-sub">市价 ' + meta.sellPrice + ' 文/份</span>' +
                '<div style="display:flex;gap:6px;">' +
                '<button class="btn btn-outline" data-action="sell-one" data-id="' + id + '">卖1份</button>' +
                (count > 1 ? '<button class="btn btn-gold" data-action="sell-all" data-id="' + id + '">全卖(' + (meta.sellPrice * count) + '文)</button>' : '') +
                '</div></div></div>';
            });
            html += '</div>';
          }
        } else {
          html += '<p class="section-hint">在画卷中点击小萝卜人可以互动逗趣、增加好感并获得小红包；提升桃源等级或庭院舒适度会迎回更多伙伴！</p><div class="card-grid">';
          Data.RADISHES.forEach(function (r) {
            const rs = state.radishState[r.id];
            if (rs) {
              html +=
                '<div class="item-card highlight">' +
                '<div class="card-head"><span class="card-name">🌱 ' + r.name + '</span><span class="req-tag ok">♥ 好感 ' + (rs.affection || 1) + '</span></div>' +
                '<div class="card-desc">' + r.title + ' · 「' + r.lines[0] + '」</div>' +
                '<div class="card-actions"><span class="stat-sub">已在山上安居</span>' +
                '<button class="btn btn-primary" data-action="pet-radish" data-id="' + r.id + '">摸摸头</button></div>' +
                '</div>';
            } else {
              html +=
                '<div class="item-card locked">' +
                '<div class="card-head"><span class="card-name">❓ ' + r.name + '</span><span class="stat-sub">' + r.title + '</span></div>' +
                '<div class="card-desc">达到 Lv.' + r.unlockLevel + ' 或 舒适度达到 ' + r.unlockComfort + ' 时将来到萝萝山。</div>' +
                '</div>';
            }
          });
          html += '</div>';
        }
        elModalBody.innerHTML = html;
      } else if (openModal === 'settings') {
        elModalTitle.innerHTML = '📜 桃源手记与存档';
        elModalBody.innerHTML =
          '<p class="section-hint"><strong>上手小贴士：</strong><br>' +
          '• <b>梯田耕种</b>：底部选好种子，点击或<b>按住拖拽扫过</b>空田即可连片播种；点击生长中的田可浇水加速；成熟后直接点击或点「一键收割」。<br>' +
          '• <b>工坊与灶台</b>：点画卷里的农舍/工坊/驿站，或用底部按钮进入加工、下厨与交付订单。<br>' +
          '• <b>庭院装扮</b>：点击「装扮」在右侧草地自由摆放桃树、凉亭、莲池等摆件，提升舒适度加成与迎回新萝卜人。</p>' +
          '<div class="item-card"><div class="card-name">📊 山中岁时记</div>' +
          '<div class="card-desc">已耕种收获 <b>' + state.stats.harvested + '</b> 份作物 · 烹制 <b>' + state.stats.cooked + '</b> 道菜肴 · 完成 <b>' + state.stats.ordersCompleted + '</b> 份订单 · 招待 <b>' + state.stats.guestsServed + '</b> 位食客 · 逗乐萝卜 <b>' + state.stats.radishPets + '</b> 次。</div></div>' +
          '<div class="card-actions">' +
          '<button class="btn btn-primary" data-action="manual-save">立即保存进度</button>' +
          '<button class="btn btn-danger" data-action="reset-save">重开新存档</button>' +
          '</div>';
      } else if (openModal === 'levelup' && lastLevelUpInfo) {
        elModalTitle.innerHTML = '🎊 桃源晋升 · Lv.' + lastLevelUpInfo.level;
        const lv = lastLevelUpInfo.level;
        const unlockedList = [];
        Data.CROP_ORDER.forEach(function (id) {
          if (Data.CROPS[id].unlockLevel === lv) unlockedList.push('作物：' + Data.CROPS[id].icon + Data.CROPS[id].name);
        });
        Data.WORKSHOP_ORDER.forEach(function (id) {
          if (Data.WORKSHOPS[id].unlockLevel === lv) unlockedList.push('工坊：' + Data.WORKSHOPS[id].icon + Data.WORKSHOPS[id].name);
        });
        Data.RECIPE_ORDER.forEach(function (id) {
          if (Data.RECIPES[id].unlockLevel === lv) unlockedList.push('食谱：' + Data.RECIPES[id].icon + Data.RECIPES[id].name);
        });
        Data.DECORATION_ORDER.forEach(function (id) {
          if (Data.DECORATIONS[id].unlockLevel === lv) unlockedList.push('摆件：' + Data.DECORATIONS[id].icon + Data.DECORATIONS[id].name);
        });
        lastLevelUpInfo.newRadishes.forEach(function (rid) {
          const r = Data.RADISHES.find(function (x) { return x.id === rid; });
          if (r) unlockedList.push('新伙伴：🌱 ' + r.name);
        });

        elModalBody.innerHTML =
          '<p class="section-hint">恭喜！你的萝萝山生机盎然，升至 <strong>Lv.' + lv + '</strong>，获赠山民贺礼 <strong>🪙 ' + lastLevelUpInfo.coinGift + ' 文</strong>！</p>' +
          (unlockedList.length > 0
            ? '<div class="item-card"><div class="card-name">✨ 本级新解锁</div><div class="req-row">' +
              unlockedList.map(function (t) { return '<span class="req-tag ok">' + t + '</span>'; }).join('') +
              '</div></div>'
            : '') +
          '<div class="card-actions" style="justify-content:flex-end;">' +
          '<button class="btn btn-gold" data-action="close-modal">收下贺礼</button>' +
          '</div>';
      }
    }

    // Delegated click handler inside modal body
    elModalBody.addEventListener('click', function (e) {
      const btn = e.target.closest('[data-action]');
      if (!btn || btn.disabled) return;
      const action = btn.getAttribute('data-action');
      const id = btn.getAttribute('data-id');

      if (action === 'close-modal') {
        audio.playClick();
        openModal = null;
        renderModal();
        return;
      }
      if (action === 'unlock-ws') {
        const res = Engine.unlockWorkshop(state, id);
        if (res.ok) {
          audio.playCoin();
          renderer.spawnBuildingFeedback('workshop', '修建 ' + Data.WORKSHOPS[id].name + '!', '#F7E096');
          handleLevelUps(res.levelUps);
          markDirty();
          updateHud();
          renderModal();
        }
      } else if (action === 'start-ws') {
        const res = Engine.startWorkshopJob(state, id);
        if (res.ok) {
          audio.playPlant();
          markDirty();
          updateHud();
          renderModal();
        }
      } else if (action === 'collect-ws') {
        const res = Engine.collectWorkshopJob(state, id);
        if (res.ok) {
          audio.playHarvest();
          renderer.spawnBuildingFeedback('workshop', '+' + res.count + ' ' + res.productName, '#FFE88A');
          showToast('收取了 ' + res.count + ' 份' + res.productName + '！');
          handleLevelUps(res.levelUps);
          markDirty();
          updateHud();
          renderModal();
        }
      } else if (action === 'cook') {
        const res = Engine.cookDish(state, id);
        if (res.ok) {
          audio.playCook();
          renderer.spawnBuildingFeedback('kitchen', '出锅 ' + res.recipeName + '!', '#FFD28A');
          showToast('香喷喷的「' + res.recipeName + '」出锅啦！');
          handleLevelUps(res.levelUps);
          markDirty();
          updateHud();
          renderModal();
        }
      } else if (action === 'fulfill-order') {
        const res = Engine.fulfillOrder(state, id);
        if (res.ok) {
          audio.playCoin();
          renderer.spawnBuildingFeedback('orders', '+' + res.coins + '文', '#FFE88A');
          showToast('订单交付成功！获得 ' + res.coins + ' 文铜钱与 ' + res.xp + ' 经验');
          handleLevelUps(res.levelUps);
          markDirty();
          updateHud();
          renderModal();
        }
      } else if (action === 'refresh-order') {
        audio.playClick();
        Engine.refreshOrder(state, id);
        showToast('蒲公英带来了新订单~');
        markDirty();
        renderModal();
      } else if (action === 'serve-guest') {
        const res = Engine.serveGuest(state);
        if (res.ok) {
          audio.playCoin();
          renderer.spawnBuildingFeedback('orders', '招待 +' + res.coins + '文', '#FFE88A');
          showToast(res.villagerName + '心满意足离开，留下 ' + res.coins + ' 文赏金！');
          handleLevelUps(res.levelUps);
          markDirty();
          updateHud();
          renderModal();
        }
      } else if (action === 'bag-tab') {
        audio.playClick();
        bagTab = id;
        renderModal();
      } else if (action === 'sell-one' || action === 'sell-all') {
        const qty = action === 'sell-all' ? (state.inventory[id] || 1) : 1;
        const res = Engine.sellItem(state, id, qty);
        if (res.ok) {
          audio.playCoin();
          showToast('售出获得 +' + res.coins + ' 文铜钱');
          markDirty();
          updateHud();
          renderModal();
        }
      } else if (action === 'pet-radish') {
        const res = Engine.interactRadish(state, id);
        if (res.ok) {
          audio.playRadish();
          renderer.showRadishBubble(id, res.name + '：' + res.line);
          showToast(res.name + '：「' + res.line + '」' + (res.bonusCoins > 0 ? ' (+' + res.bonusCoins + '文)' : ''));
          handleLevelUps(res.levelUps);
          markDirty();
          updateHud();
          renderModal();
        }
      } else if (action === 'manual-save') {
        saveNow();
        audio.playClick();
        showToast('桃源进度已妥善保存！');
      } else if (action === 'reset-save') {
        if (root.confirm('确定要重新开始一段全新的萝萝山生活吗？当前存档将被清空。')) {
          state = Engine.createInitialState();
          selectedSeed = 'wheat';
          saveNow();
          openModal = null;
          renderModal();
          renderSeedBar();
          updateHud();
          showToast('已重置存档，欢迎重新来到萝萝山~');
        }
      }
    });

    function updateHud() {
      elLevelSeal.textContent = 'Lv.' + state.level;
      const prevXp = Data.LEVEL_XP[state.level - 1] || 0;
      const nextXp = Engine.getXpForNextLevel(state.level);
      if (nextXp === null) {
        elXpFill.style.width = '100%';
        elXpText.textContent = '桃源满级';
      } else {
        const pct = Math.max(0, Math.min(100, ((state.xp - prevXp) / (nextXp - prevXp)) * 100));
        elXpFill.style.width = pct.toFixed(1) + '%';
        elXpText.textContent = (state.xp - prevXp) + '/' + (nextXp - prevXp);
      }

      elCoins.textContent = state.coins;
      const comfort = Engine.computeComfort(state);
      const bonusPct = Math.round(Engine.getComfortBonusRate(state) * 100);
      elComfort.textContent = comfort;
      elComfortBonus.textContent = bonusPct > 0 ? '+' + bonusPct + '%' : '';
      elShichen.textContent = '第' + state.dayCount + '日 · ' + Engine.getShichenLabel(state.timeOfDay);

      // Ready plots count
      let readyPlots = 0;
      for (let i = 0; i < state.plots.length; i++) {
        if (state.plots[i].unlocked && state.plots[i].cropId && state.plots[i].progress >= 1) {
          readyPlots += 1;
        }
      }
      elHarvestAllBtn.disabled = readyPlots === 0;
      elHarvestAllBtn.textContent = readyPlots > 0 ? '🌾 一键收割 (' + readyPlots + ')' : '🌾 一键收割';

      // Notification badges
      const wsReady = Data.WORKSHOP_ORDER.reduce(function (sum, wid) {
        return sum + ((state.workshops[wid] && state.workshops[wid].readyCount) || 0);
      }, 0);
      elBadgeWorkshop.textContent = wsReady;
      elBadgeWorkshop.classList.toggle('show', wsReady > 0);

      let cookableForGuest = 0;
      if (state.guest) {
        const gDish = Data.RECIPES[state.guest.dishId];
        if (gDish && (state.inventory[gDish.id] || 0) < state.guest.qty && Engine.hasItems(state, gDish.inputs)) {
          cookableForGuest = 1;
        }
      }
      elBadgeKitchen.textContent = '!';
      elBadgeKitchen.classList.toggle('show', cookableForGuest > 0);

      let readyOrders = state.orders.filter(function (o) { return Engine.hasItems(state, o.reqs); }).length;
      if (state.guest) {
        const req = {};
        req[state.guest.dishId] = state.guest.qty;
        if (Engine.hasItems(state, req)) readyOrders += 1;
      }
      elBadgeOrders.textContent = readyOrders;
      elBadgeOrders.classList.toggle('show', readyOrders > 0);
    }

    // Bind static controls
    elHarvestAllBtn.addEventListener('click', function () {
      const res = Engine.harvestAllReady(state);
      if (res.ok) {
        audio.playHarvest();
        res.harvested.forEach(function (h) {
          const crop = Data.CROPS[h.cropId];
          renderer.spawnPlotFeedback(h.plotIndex, '+' + h.yieldCount + ' ' + crop.icon, '#FFE88A');
        });
        showToast('一键丰收了 ' + res.harvested.length + ' 块梯田！');
        handleLevelUps(res.levelUps);
        markDirty();
        updateHud();
      }
    });

    elSpeedBtn.addEventListener('click', function () {
      audio.playClick();
      timeSpeed = timeSpeed === 1 ? 2 : 1;
      elSpeedBtn.textContent = timeSpeed + 'x';
      elSpeedBtn.classList.toggle('active', timeSpeed === 2);
      showToast(timeSpeed === 2 ? '已开启 2 倍时光流速~' : '恢复悠闲 1 倍流速');
    });

    elMuteBtn.addEventListener('click', function () {
      const muted = audio.toggleMute();
      elMuteBtn.textContent = muted ? '🔇' : '🔊';
    });

    document.getElementById('btn-settings').addEventListener('click', function () {
      audio.playClick();
      setDecorateMode(false);
      openModal = 'settings';
      renderModal();
    });

    document.getElementById('nav-workshop').addEventListener('click', function () {
      audio.playClick();
      setDecorateMode(false);
      openModal = 'workshop';
      renderModal();
    });
    document.getElementById('nav-kitchen').addEventListener('click', function () {
      audio.playClick();
      setDecorateMode(false);
      openModal = 'kitchen';
      renderModal();
    });
    document.getElementById('nav-orders').addEventListener('click', function () {
      audio.playClick();
      setDecorateMode(false);
      openModal = 'orders';
      renderModal();
    });
    elDecoNavBtn.addEventListener('click', function () {
      audio.playClick();
      setDecorateMode(!decorateMode);
    });
    document.getElementById('nav-bag').addEventListener('click', function () {
      audio.playClick();
      setDecorateMode(false);
      openModal = 'bag';
      renderModal();
    });

    document.getElementById('modal-close').addEventListener('click', function () {
      audio.playClick();
      openModal = null;
      renderModal();
    });
    elModalBackdrop.addEventListener('click', function (e) {
      if (e.target === elModalBackdrop) {
        openModal = null;
        renderModal();
      }
    });

    // Initial render
    renderSeedBar();
    updateHud();

    if (offlineSec >= 10) {
      showToast('欢迎回到萝萝山！离线 ' + offlineSec + ' 秒期间庄稼与工坊已继续生长~');
    } else {
      showToast('欢迎来到萝萝山！点击成熟小麦即可收割，点小萝卜人有惊喜~');
    }

    // Main loop
    let lastTs = performance.now();
    let hudTimer = 0;
    function frame(ts) {
      const rawDt = Math.min(0.1, (ts - lastTs) / 1000);
      lastTs = ts;
      const simDt = rawDt * timeSpeed;

      const tickRes = Engine.tick(state, simDt);
      if (tickRes.jobsFinished > 0) {
        showToast('工坊有新成品出炉啦！');
      }
      if (tickRes.guestArrived && state.guest) {
        showToast('🏮 ' + state.guest.villagerName + '来访山门，想品尝农家热菜！');
      }

      renderer.render(rawDt, {
        tool: 'plant:' + selectedSeed,
        decorateMode: decorateMode
      });

      hudTimer += rawDt;
      if (hudTimer >= 0.4) {
        hudTimer = 0;
        updateHud();
      }

      if (openModal === 'workshop' || openModal === 'orders') {
        modalRefreshTimer += rawDt;
        if (modalRefreshTimer >= 1.0) {
          modalRefreshTimer = 0;
          renderModal();
        }
      }

      saveTimer += rawDt;
      if (saveTimer >= 5 || (dirtySave && saveTimer >= 1.2)) {
        saveTimer = 0;
        saveNow();
      }

      requestAnimationFrame(frame);
    }

    requestAnimationFrame(frame);
    window.addEventListener('beforeunload', saveNow);
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', initGame);
  } else {
    initGame();
  }
})(typeof globalThis !== 'undefined' ? globalThis : window);

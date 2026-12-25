class_name GameState
extends RefCounted

var version: int = GameData.SAVE_VERSION
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var order_seq: int = 0
var dec_seq: int = 2
var goal_seq: int = 0
var coins: int = 55
var xp: int = 0
var level: int = 1
var time_of_day: float = 0.24
var day_count: int = 1
var elapsed_sec: float = 0.0
var last_saved_unix: float = 0.0

var stats: Dictionary = {
	"harvested": 0,
	"watered": 0,
	"crafted": 0,
	"cooked": 0,
	"orders_completed": 0,
	"guests_served": 0,
	"radish_pets": 0,
	"goals_claimed": 0
}
var inventory: Dictionary = {}
var plots: Array[Dictionary] = []
var workshops: Dictionary = {}
var decorations: Array[Dictionary] = []
var orders: Array[Dictionary] = []
var goals: Array[Dictionary] = []
var guest: Dictionary = {}
var guest_cooldown: float = 12.0
var radish_state: Dictionary = {}
var weather: String = "sunny"
var weather_timer: float = 75.0
var helper_timer: float = 28.0
var discovered: Dictionary = {}
var claimed_almanac: Dictionary = {}

static func create_initial(seed_val: int = 884217) -> GameState:
	var s := GameState.new()
	s.rng.seed = seed_val
	s.coins = 55
	s.xp = 0
	s.level = 1
	s.time_of_day = 0.24
	s.day_count = 1
	s.elapsed_sec = 0.0
	s.weather = "sunny"
	s.weather_timer = 75.0
	s.helper_timer = 28.0
	s.last_saved_unix = Time.get_unix_time_from_system()
	s.inventory = {"wheat": 4, "cabbage": 2, "radish_veg": 2, "tomato": 2}
	s.decorations = [
		{"id": "dec_init_1", "type": "peach_tree", "col": 1, "row": 1},
		{"id": "dec_init_2", "type": "stone_lantern", "col": 4, "row": 2}
	]
	s.plots.clear()
	for i in range(12):
		var cid: String = ""
		var prog: float = 0.0
		if i == 0:
			cid = "wheat"
			prog = 1.0
		elif i == 1:
			cid = "wheat"
			prog = 0.65
		elif i == 2:
			cid = "cabbage"
			prog = 0.35
		s.plots.append({
			"index": i,
			"unlocked": i < 6,
			"crop_id": cid,
			"progress": prog,
			"watered": false
		})

	for wid in GameData.WORKSHOP_ORDER:
		var def: Dictionary = GameData.WORKSHOPS[wid]
		s.workshops[wid] = {
			"id": wid,
			"unlocked": int(def["unlock_cost"]) == 0,
			"queue": [],
			"ready_count": 0
		}

	s.sync_radish_unlocks()
	for _i in range(3):
		s.orders.append(s._create_order())
	s._ensure_goals()
	s.guest = s._create_guest()
	s._sync_discovered_from_state(true)
	return s

func has_radish(radish_id: String) -> bool:
	return radish_state.has(radish_id)

func get_crop_speed_multiplier() -> float:
	return 1.10 if has_radish("gengtian") else 1.0

func _mark_discovered(almanac_key: String) -> void:
	if almanac_key != "":
		discovered[almanac_key] = true

func _mark_item_discovered(item_id: String) -> void:
	if GameData.CROPS.has(item_id):
		_mark_discovered("crop:" + item_id)
	elif GameData.RECIPES.has(item_id):
		_mark_discovered("dish:" + item_id)
	else:
		for wid in GameData.WORKSHOP_ORDER:
			if String(GameData.WORKSHOPS[wid]["product_id"]) == item_id:
				_mark_discovered("craft:" + item_id)
				return

func _sync_discovered_from_state(auto_claim_starter: bool = false) -> void:
	for k in inventory.keys():
		if int(inventory[k]) > 0:
			_mark_item_discovered(String(k))
	for d in decorations:
		_mark_discovered("deco:" + String(d["type"]))
	for rid in radish_state.keys():
		_mark_discovered("radish:" + String(rid))
	if auto_claim_starter:
		for k in discovered.keys():
			claimed_almanac[k] = true

func get_almanac_discovered_count() -> int:
	return discovered.size()

func get_unclaimed_almanac_count() -> int:
	var n: int = 0
	for k in discovered.keys():
		if not claimed_almanac.has(k):
			n += 1
	return n

func claim_almanac_reward(almanac_key: String) -> Dictionary:
	if not discovered.has(almanac_key):
		return {"ok": false, "reason": "not_discovered"}
	if claimed_almanac.has(almanac_key):
		return {"ok": false, "reason": "already_claimed"}
	claimed_almanac[almanac_key] = true
	var gift_coins: int = 20
	var gift_xp: int = 10
	coins += gift_coins
	var lups: Array[Dictionary] = add_xp(gift_xp)
	return {"ok": true, "coins": gift_coins, "xp": gift_xp, "level_ups": lups}

func add_item(item_id: String, count: int) -> void:
	if count <= 0:
		return
	inventory[item_id] = int(inventory.get(item_id, 0)) + count
	_mark_item_discovered(item_id)

func has_items(reqs: Dictionary) -> bool:
	for k in reqs.keys():
		if int(inventory.get(k, 0)) < int(reqs[k]):
			return false
	return true

func consume_items(reqs: Dictionary) -> bool:
	if not has_items(reqs):
		return false
	for k in reqs.keys():
		var left: int = int(inventory.get(k, 0)) - int(reqs[k])
		if left <= 0:
			inventory.erase(k)
		else:
			inventory[k] = left
	return true

func compute_comfort() -> int:
	var total: int = 0
	for d in decorations:
		var def: Dictionary = GameData.DECORATIONS.get(d["type"], {})
		if not def.is_empty():
			total += int(def["comfort"])
	if has_radish("guanhua"):
		total = roundi(float(total) * 1.15)
	return total

func get_comfort_bonus_rate() -> float:
	var comfort: int = compute_comfort()
	return minf(0.60, float(int(comfort / 20)) * 0.05)

func get_unlocked_radishes() -> Array[Dictionary]:
	# Base comfort (without guanhua self-loop) for unlocking check
	var raw_comfort: int = 0
	for d in decorations:
		var def: Dictionary = GameData.DECORATIONS.get(d["type"], {})
		if not def.is_empty():
			raw_comfort += int(def["comfort"])
	var list: Array[Dictionary] = []
	for r in GameData.RADISHES:
		if level >= int(r["unlock_level"]) or (int(r["unlock_comfort"]) > 0 and raw_comfort >= int(r["unlock_comfort"])):
			list.append(r)
	return list

func sync_radish_unlocks() -> Array[Dictionary]:
	var unlocked: Array[Dictionary] = get_unlocked_radishes()
	var newly: Array[Dictionary] = []
	for r in unlocked:
		var rid: String = r["id"]
		if not radish_state.has(rid):
			radish_state[rid] = {"affection": 1, "last_pet_at": -99.0}
			_mark_discovered("radish:" + rid)
			newly.append(r)
	return newly

func get_xp_for_next_level() -> int:
	if level >= GameData.LEVEL_XP.size():
		return -1
	return GameData.LEVEL_XP[level]

func add_xp(amount: int) -> Array[Dictionary]:
	var level_ups: Array[Dictionary] = []
	if amount <= 0:
		return level_ups
	xp += amount
	while level < GameData.LEVEL_XP.size() and xp >= GameData.LEVEL_XP[level]:
		level += 1
		var gift: int = GameData.LEVEL_REWARDS[level - 1]
		coins += gift
		var new_rads: Array[Dictionary] = sync_radish_unlocks()
		var new_ids: Array[String] = []
		for r in new_rads:
			new_ids.append(r["id"])
		level_ups.append({"level": level, "coin_gift": gift, "new_radishes": new_ids})
	return level_ups

func _pick_one(arr: Array) -> Variant:
	return arr[rng.randi() % arr.size()]

func _create_goal(exclude_metrics: Array[String]) -> Dictionary:
	goal_seq += 1
	var candidates: Array[Dictionary] = []
	for tpl in GameData.GOAL_TEMPLATES:
		if not exclude_metrics.has(String(tpl["metric"])):
			candidates.append(tpl)
	if candidates.is_empty():
		candidates = GameData.GOAL_TEMPLATES.duplicate()
	var picked: Dictionary = _pick_one(candidates)
	var tier: int = maxi(0, level - 1)
	var target: int = int(picked["base_target"]) + tier * int(picked["step"])
	return {
		"id": "goal_%d" % goal_seq,
		"metric": picked["metric"],
		"title": String(picked["title"]) % target,
		"target": target,
		"progress": 0,
		"reward_coins": int(picked["coins"]) + tier * 12,
		"reward_xp": int(picked["xp"]) + tier * 6
	}

func _ensure_goals() -> void:
	while goals.size() < 3:
		var used: Array[String] = []
		for g in goals:
			used.append(String(g["metric"]))
		goals.append(_create_goal(used))

func _advance_goals(metric: String, delta: int) -> void:
	if delta <= 0:
		return
	for g in goals:
		if String(g["metric"]) == metric:
			g["progress"] = mini(int(g["target"]), int(g["progress"]) + delta)

func get_claimable_goal_count() -> int:
	var count: int = 0
	for g in goals:
		if int(g["progress"]) >= int(g["target"]):
			count += 1
	return count

func claim_goal(goal_id: String) -> Dictionary:
	var idx: int = -1
	for i in range(goals.size()):
		if goals[i]["id"] == goal_id:
			idx = i
			break
	if idx < 0:
		return {"ok": false, "reason": "invalid_goal"}
	var g: Dictionary = goals[idx]
	if int(g["progress"]) < int(g["target"]):
		return {"ok": false, "reason": "not_completed"}
	var reward_c: int = int(g["reward_coins"])
	var reward_x: int = int(g["reward_xp"])
	coins += reward_c
	stats["goals_claimed"] = int(stats.get("goals_claimed", 0)) + 1
	var lups: Array[Dictionary] = add_xp(reward_x)
	var used: Array[String] = []
	for i in range(goals.size()):
		if i != idx:
			used.append(String(goals[i]["metric"]))
	goals[idx] = _create_goal(used)
	return {"ok": true, "coins": reward_c, "xp": reward_x, "level_ups": lups}

func _create_order() -> Dictionary:
	order_seq += 1
	var villager: Dictionary = _pick_one(GameData.VILLAGERS)

	var unlocked_crops: Array[String] = []
	for cid in GameData.CROP_ORDER:
		if int(GameData.CROPS[cid]["unlock_level"]) <= level:
			unlocked_crops.append(cid)

	var unlocked_crafts: Array[String] = []
	for wid in GameData.WORKSHOP_ORDER:
		if workshops.has(wid) and bool(workshops[wid]["unlocked"]):
			unlocked_crafts.append(GameData.WORKSHOPS[wid]["product_id"])

	var unlocked_dishes: Array[String] = []
	for rid in GameData.RECIPE_ORDER:
		if int(GameData.RECIPES[rid]["unlock_level"]) <= level:
			unlocked_dishes.append(rid)

	var reqs: Dictionary = {}
	var crop_id: String = _pick_one(unlocked_crops)
	reqs[crop_id] = 2 + (rng.randi() % 3)

	var roll: float = rng.randf()
	if unlocked_dishes.size() > 0 and roll < 0.55:
		var dish_id: String = _pick_one(unlocked_dishes)
		reqs[dish_id] = 2 if (level >= 3 and rng.randf() < 0.35) else 1
	elif unlocked_crafts.size() > 0 and roll < 0.85:
		var craft_id: String = _pick_one(unlocked_crafts)
		reqs[craft_id] = 2 if rng.randf() < 0.35 else 1
	elif unlocked_crops.size() > 1:
		for cid in unlocked_crops:
			if cid != crop_id:
				reqs[cid] = int(reqs.get(cid, 0)) + 2
				break

	var base_val: float = 0.0
	for item_id in reqs.keys():
		var meta: Dictionary = GameData.get_item_meta(item_id)
		base_val += float(meta["sell_price"]) * float(reqs[item_id])

	return {
		"id": "ord_%d" % order_seq,
		"villager_id": villager["id"],
		"villager_name": villager["name"],
		"villager_role": villager["role"],
		"greeting": villager["greeting"],
		"reqs": reqs,
		"reward_coins": maxi(15, roundi(base_val * 1.25)),
		"reward_xp": maxi(10, roundi(base_val * 0.45))
	}

func _create_guest() -> Dictionary:
	var unlocked_dishes: Array[String] = []
	for rid in GameData.RECIPE_ORDER:
		if int(GameData.RECIPES[rid]["unlock_level"]) <= level:
			unlocked_dishes.append(rid)
	if unlocked_dishes.is_empty():
		return {}
	order_seq += 1
	var villager: Dictionary = _pick_one(GameData.VILLAGERS)
	var dish_id: String = _pick_one(unlocked_dishes)
	var dish: Dictionary = GameData.RECIPES[dish_id]
	var qty: int = 2 if (level >= 3 and rng.randf() < 0.35) else 1
	return {
		"id": "guest_%d" % order_seq,
		"villager_id": villager["id"],
		"villager_name": villager["name"],
		"villager_role": villager["role"],
		"dish_id": dish_id,
		"qty": qty,
		"reward_coins": roundi(float(dish["sell_price"]) * float(qty) * 1.45),
		"reward_xp": roundi(float(dish["xp"]) * float(qty) * 1.25) + 8,
		"remaining_time": 180.0
	}

func plant_plot(plot_index: int, crop_id: String) -> Dictionary:
	if plot_index < 0 or plot_index >= plots.size() or not GameData.CROPS.has(crop_id):
		return {"ok": false, "reason": "invalid_target"}
	var p: Dictionary = plots[plot_index]
	var crop: Dictionary = GameData.CROPS[crop_id]
	if not bool(p["unlocked"]):
		return {"ok": false, "reason": "plot_locked"}
	if String(p["crop_id"]) != "":
		return {"ok": false, "reason": "plot_occupied"}
	if level < int(crop["unlock_level"]):
		return {"ok": false, "reason": "level_locked"}
	if coins < int(crop["seed_cost"]):
		return {"ok": false, "reason": "insufficient_coins"}
	coins -= int(crop["seed_cost"])
	p["crop_id"] = crop_id
	p["progress"] = 0.0
	p["watered"] = false
	return {"ok": true, "cost": int(crop["seed_cost"])}

func water_plot(plot_index: int) -> Dictionary:
	if plot_index < 0 or plot_index >= plots.size():
		return {"ok": false, "reason": "invalid_target"}
	var p: Dictionary = plots[plot_index]
	if not bool(p["unlocked"]):
		return {"ok": false, "reason": "plot_locked"}
	if String(p["crop_id"]) == "":
		return {"ok": false, "reason": "plot_empty"}
	if float(p["progress"]) >= 1.0:
		return {"ok": false, "reason": "already_ready"}
	if bool(p["watered"]):
		return {"ok": false, "reason": "already_watered"}
	p["watered"] = true
	var splash: float = 0.18 if has_radish("dadun") else 0.12
	p["progress"] = minf(1.0, float(p["progress"]) + splash)
	stats["watered"] = int(stats.get("watered", 0)) + 1
	_advance_goals("water", 1)
	return {"ok": true, "splash": splash}

func harvest_plot(plot_index: int) -> Dictionary:
	if plot_index < 0 or plot_index >= plots.size():
		return {"ok": false, "reason": "invalid_target"}
	var p: Dictionary = plots[plot_index]
	var cid: String = String(p["crop_id"])
	if not bool(p["unlocked"]) or cid == "":
		return {"ok": false, "reason": "nothing_to_harvest"}
	if float(p["progress"]) < 1.0:
		return {"ok": false, "reason": "not_ready"}
	var crop: Dictionary = GameData.CROPS[cid]
	var ycount: int = int(crop["yield_count"])
	add_item(cid, ycount)
	stats["harvested"] = int(stats.get("harvested", 0)) + ycount
	_advance_goals("harvest", ycount)
	var lups: Array[Dictionary] = add_xp(int(crop["xp"]))
	p["crop_id"] = ""
	p["progress"] = 0.0
	p["watered"] = false
	return {
		"ok": true, "crop_id": cid, "crop_name": crop["name"],
		"yield_count": ycount, "xp": int(crop["xp"]), "level_ups": lups
	}

func harvest_all_ready() -> Dictionary:
	var harvested: Array[Dictionary] = []
	var lups: Array[Dictionary] = []
	for i in range(plots.size()):
		var p: Dictionary = plots[i]
		if bool(p["unlocked"]) and String(p["crop_id"]) != "" and float(p["progress"]) >= 1.0:
			var res: Dictionary = harvest_plot(i)
			if bool(res["ok"]):
				harvested.append({"plot_index": i, "crop_id": res["crop_id"], "yield_count": res["yield_count"]})
				for lu in res["level_ups"]:
					lups.append(lu)
	return {"ok": not harvested.is_empty(), "harvested": harvested, "level_ups": lups}

func unlock_plot(plot_index: int) -> Dictionary:
	if plot_index < 0 or plot_index >= plots.size():
		return {"ok": false, "reason": "invalid_target"}
	var p: Dictionary = plots[plot_index]
	if bool(p["unlocked"]):
		return {"ok": false, "reason": "already_unlocked"}
	var req_lv: int = GameData.PLOT_UNLOCK_LEVELS[plot_index]
	var cost: int = GameData.PLOT_UNLOCK_COSTS[plot_index]
	if level < req_lv:
		return {"ok": false, "reason": "level_locked", "req_level": req_lv}
	if coins < cost:
		return {"ok": false, "reason": "insufficient_coins", "cost": cost}
	coins -= cost
	p["unlocked"] = true
	var lups: Array[Dictionary] = add_xp(10)
	return {"ok": true, "cost": cost, "level_ups": lups}

func unlock_workshop(workshop_id: String) -> Dictionary:
	if not GameData.WORKSHOPS.has(workshop_id) or not workshops.has(workshop_id):
		return {"ok": false, "reason": "invalid_target"}
	var def: Dictionary = GameData.WORKSHOPS[workshop_id]
	var ws: Dictionary = workshops[workshop_id]
	if bool(ws["unlocked"]):
		return {"ok": false, "reason": "already_unlocked"}
	if level < int(def["unlock_level"]):
		return {"ok": false, "reason": "level_locked", "req_level": int(def["unlock_level"])}
	if coins < int(def["unlock_cost"]):
		return {"ok": false, "reason": "insufficient_coins", "cost": int(def["unlock_cost"])}
	coins -= int(def["unlock_cost"])
	ws["unlocked"] = true
	var lups: Array[Dictionary] = add_xp(18)
	return {"ok": true, "level_ups": lups}

func start_workshop_job(workshop_id: String) -> Dictionary:
	if not GameData.WORKSHOPS.has(workshop_id) or not workshops.has(workshop_id):
		return {"ok": false, "reason": "invalid_target"}
	var def: Dictionary = GameData.WORKSHOPS[workshop_id]
	var ws: Dictionary = workshops[workshop_id]
	if not bool(ws["unlocked"]):
		return {"ok": false, "reason": "workshop_locked"}
	var q: Array = ws["queue"]
	if q.size() >= GameData.WORKSHOP_MAX_QUEUE:
		return {"ok": false, "reason": "queue_full"}
	if not has_items(def["inputs"]):
		return {"ok": false, "reason": "insufficient_ingredients"}
	consume_items(def["inputs"])
	q.append({"elapsed": 0.0, "duration": float(def["duration"])})
	return {"ok": true, "queue_length": q.size()}

func fill_workshop_queue(workshop_id: String) -> Dictionary:
	var added: int = 0
	while true:
		var r := start_workshop_job(workshop_id)
		if bool(r["ok"]):
			added += 1
		else:
			break
	if added <= 0:
		return {"ok": false, "added": 0}
	return {"ok": true, "added": added}

func collect_workshop_job(workshop_id: String) -> Dictionary:
	if not GameData.WORKSHOPS.has(workshop_id) or not workshops.has(workshop_id):
		return {"ok": false, "reason": "invalid_target"}
	var def: Dictionary = GameData.WORKSHOPS[workshop_id]
	var ws: Dictionary = workshops[workshop_id]
	var cnt: int = int(ws["ready_count"])
	if not bool(ws["unlocked"]) or cnt <= 0:
		return {"ok": false, "reason": "nothing_ready"}
	ws["ready_count"] = 0
	var total: int = cnt * int(def["yield_count"])
	add_item(def["product_id"], total)
	stats["crafted"] = int(stats.get("crafted", 0)) + total
	_advance_goals("craft", total)
	var xp_gain: int = cnt * int(def["xp"])
	var lups: Array[Dictionary] = add_xp(xp_gain)
	return {
		"ok": true, "product_id": def["product_id"], "product_name": def["product_name"],
		"count": total, "xp": xp_gain, "level_ups": lups
	}

func cook_dish(recipe_id: String) -> Dictionary:
	if not GameData.RECIPES.has(recipe_id):
		return {"ok": false, "reason": "invalid_target"}
	var r: Dictionary = GameData.RECIPES[recipe_id]
	if level < int(r["unlock_level"]):
		return {"ok": false, "reason": "level_locked"}
	if not has_items(r["inputs"]):
		return {"ok": false, "reason": "insufficient_ingredients"}
	consume_items(r["inputs"])
	var bonus_dish: bool = has_radish("zuofan") and rng.randf() < 0.18
	var qty: int = 2 if bonus_dish else 1
	add_item(recipe_id, qty)
	stats["cooked"] = int(stats.get("cooked", 0)) + qty
	_advance_goals("cook", qty)
	var lups: Array[Dictionary] = add_xp(int(r["xp"]))
	return {
		"ok": true, "recipe_id": recipe_id, "recipe_name": r["name"],
		"qty": qty, "bonus_dish": bonus_dish, "xp": int(r["xp"]), "level_ups": lups
	}

func sell_item(item_id: String, qty: int) -> Dictionary:
	var count: int = maxi(1, qty)
	if int(inventory.get(item_id, 0)) < count:
		return {"ok": false, "reason": "insufficient_items"}
	var meta: Dictionary = GameData.get_item_meta(item_id)
	consume_items({item_id: count})
	var earned: int = int(meta["sell_price"]) * count
	coins += earned
	return {"ok": true, "coins": earned, "count": count}

func fulfill_order(order_id: String) -> Dictionary:
	var idx: int = -1
	for i in range(orders.size()):
		if orders[i]["id"] == order_id:
			idx = i
			break
	if idx < 0:
		return {"ok": false, "reason": "invalid_order"}
	var ord: Dictionary = orders[idx]
	if not has_items(ord["reqs"]):
		return {"ok": false, "reason": "insufficient_items"}
	consume_items(ord["reqs"])
	var bonus: float = get_comfort_bonus_rate()
	var payout: int = roundi(float(ord["reward_coins"]) * (1.0 + bonus))
	var xp_mult: float = 1.20 if has_radish("banyun") else 1.0
	var xp_earned: int = roundi(float(ord["reward_xp"]) * xp_mult)
	coins += payout
	stats["orders_completed"] = int(stats.get("orders_completed", 0)) + 1
	_advance_goals("order", 1)
	var lups: Array[Dictionary] = add_xp(xp_earned)
	orders[idx] = _create_order()
	return {"ok": true, "coins": payout, "bonus_rate": bonus, "xp": xp_earned, "level_ups": lups}

func refresh_order(order_id: String) -> Dictionary:
	for i in range(orders.size()):
		if orders[i]["id"] == order_id:
			orders[i] = _create_order()
			return {"ok": true}
	return {"ok": false, "reason": "invalid_order"}

func serve_guest() -> Dictionary:
	if guest.is_empty():
		return {"ok": false, "reason": "no_guest"}
	var reqs: Dictionary = {guest["dish_id"]: int(guest["qty"])}
	if not has_items(reqs):
		return {"ok": false, "reason": "insufficient_items"}
	consume_items(reqs)
	var bonus: float = get_comfort_bonus_rate() + (0.10 if has_radish("chanzui") else 0.0)
	var payout: int = roundi(float(guest["reward_coins"]) * (1.0 + bonus))
	coins += payout
	stats["guests_served"] = int(stats.get("guests_served", 0)) + 1
	_advance_goals("guest", 1)
	var vname: String = guest["villager_name"]
	var rxp: int = int(guest["reward_xp"])
	var lups: Array[Dictionary] = add_xp(rxp)
	guest = {}
	guest_cooldown = 25.0
	return {"ok": true, "villager_name": vname, "coins": payout, "xp": rxp, "level_ups": lups}

func find_decoration_at(col: int, row: int) -> int:
	for i in range(decorations.size()):
		if int(decorations[i]["col"]) == col and int(decorations[i]["row"]) == row:
			return i
	return -1

func place_decoration(deco_type: String, col: int, row: int) -> Dictionary:
	if not GameData.DECORATIONS.has(deco_type):
		return {"ok": false, "reason": "invalid_decoration"}
	if col < 0 or col >= GameData.COURTYARD_COLS or row < 0 or row >= GameData.COURTYARD_ROWS:
		return {"ok": false, "reason": "out_of_bounds"}
	var def: Dictionary = GameData.DECORATIONS[deco_type]
	if level < int(def["unlock_level"]):
		return {"ok": false, "reason": "level_locked"}
	if find_decoration_at(col, row) >= 0:
		return {"ok": false, "reason": "tile_occupied"}
	if coins < int(def["cost"]):
		return {"ok": false, "reason": "insufficient_coins"}
	coins -= int(def["cost"])
	dec_seq += 1
	var dec: Dictionary = {"id": "dec_%d" % dec_seq, "type": deco_type, "col": col, "row": row}
	decorations.append(dec)
	_mark_discovered("deco:" + deco_type)
	var new_rads: Array[Dictionary] = sync_radish_unlocks()
	var lups: Array[Dictionary] = add_xp(10)
	return {
		"ok": true, "decoration": dec, "comfort": compute_comfort(),
		"new_radishes": new_rads, "level_ups": lups
	}

func move_decoration(from_col: int, from_row: int, to_col: int, to_row: int) -> Dictionary:
	if to_col < 0 or to_col >= GameData.COURTYARD_COLS or to_row < 0 or to_row >= GameData.COURTYARD_ROWS:
		return {"ok": false, "reason": "out_of_bounds"}
	var src_idx: int = find_decoration_at(from_col, from_row)
	if src_idx < 0:
		return {"ok": false, "reason": "empty_source"}
	if from_col == to_col and from_row == to_row:
		return {"ok": true, "moved": false}
	if find_decoration_at(to_col, to_row) >= 0:
		return {"ok": false, "reason": "tile_occupied"}
	decorations[src_idx]["col"] = to_col
	decorations[src_idx]["row"] = to_row
	return {"ok": true, "moved": true, "decoration": decorations[src_idx]}

func remove_decoration(col: int, row: int) -> Dictionary:
	var idx: int = find_decoration_at(col, row)
	if idx >= 0:
		var removed: Dictionary = decorations.pop_at(idx)
		var def: Dictionary = GameData.DECORATIONS.get(removed["type"], {})
		var refund: int = int(floor(float(def.get("cost", 0)) * 0.6))
		coins += refund
		return {"ok": true, "removed": removed, "refund": refund, "comfort": compute_comfort()}
	return {"ok": false, "reason": "empty_tile"}

func interact_radish(radish_id: String) -> Dictionary:
	var def: Dictionary = GameData.get_radish_def(radish_id)
	if def.is_empty() or not radish_state.has(radish_id):
		return {"ok": false, "reason": "radish_locked"}
	var rs: Dictionary = radish_state[radish_id]
	var lines: Array = def["lines"]
	var line: String = _pick_one(lines)
	var bonus_coins: int = 0
	var bonus_xp: int = 0
	if elapsed_sec - float(rs.get("last_pet_at", -99.0)) >= 15.0:
		rs["last_pet_at"] = elapsed_sec
		rs["affection"] = int(rs.get("affection", 1)) + 1
		stats["radish_pets"] = int(stats.get("radish_pets", 0)) + 1
		_advance_goals("pet", 1)
		bonus_coins = 3 + mini(8, level)
		bonus_xp = 3
		coins += bonus_coins
	var lups: Array[Dictionary] = []
	if bonus_xp > 0:
		lups = add_xp(bonus_xp)
	return {
		"ok": true, "radish_id": radish_id, "name": def["name"], "line": line,
		"affection": int(rs["affection"]), "bonus_coins": bonus_coins, "level_ups": lups
	}

func tick(dt_sec: float) -> Dictionary:
	if dt_sec <= 0.0:
		return {
			"crops_matured": 0, "jobs_finished": 0, "guest_arrived": false,
			"weather_changed": "", "radish_helped_plot": -1, "radish_helper_id": ""
		}
	var dt: float = minf(dt_sec, GameData.MAX_OFFLINE_SECONDS)
	elapsed_sec += dt

	var prev_t: float = time_of_day
	time_of_day = fmod(time_of_day + dt / GameData.DAY_LENGTH_SECONDS, 1.0)
	if time_of_day < prev_t:
		day_count += 1

	# Cozy weather cycle: sunny -> rain (auto-waters plots) -> blossom
	var weather_changed: String = ""
	weather_timer -= dt
	if weather_timer <= 0.0:
		var candidates: Array[String] = []
		for w in GameData.WEATHER_ORDER:
			if w != weather:
				candidates.append(w)
		weather = String(_pick_one(candidates))
		weather_timer = float(GameData.WEATHERS[weather]["duration"])
		weather_changed = weather

	# Mountain rain gently waters every growing dry plot automatically!
	if weather == "rain":
		for p in plots:
			if bool(p["unlocked"]) and String(p["crop_id"]) != "" and float(p["progress"]) < 1.0 and not bool(p["watered"]):
				p["watered"] = true

	# Helpful Radish Spirit occasionally waters a dry plot on its own
	var radish_helped_plot: int = -1
	var radish_helper_id: String = ""
	if has_radish("gengtian") and dt <= 10.0:
		helper_timer -= dt
		if helper_timer <= 0.0:
			helper_timer = 35.0
			for i in range(plots.size()):
				var p: Dictionary = plots[i]
				if bool(p["unlocked"]) and String(p["crop_id"]) != "" and float(p["progress"]) < 1.0 and not bool(p["watered"]):
					p["watered"] = true
					p["progress"] = minf(1.0, float(p["progress"]) + 0.10)
					radish_helped_plot = i
					radish_helper_id = "gengtian"
					break

	var crops_matured: int = 0
	var radish_crop_mult: float = get_crop_speed_multiplier()
	for p in plots:
		var cid: String = String(p["crop_id"])
		if bool(p["unlocked"]) and cid != "" and float(p["progress"]) < 1.0:
			var crop: Dictionary = GameData.CROPS[cid]
			var mult: float = (GameData.WATER_SPEED_MULTIPLIER if bool(p["watered"]) else 1.0) * radish_crop_mult
			p["progress"] = minf(1.0, float(p["progress"]) + (dt * mult) / float(crop["grow_time"]))
			if float(p["progress"]) >= 1.0:
				crops_matured += 1

	var jobs_finished: int = 0
	for wid in GameData.WORKSHOP_ORDER:
		var ws: Dictionary = workshops[wid]
		if not bool(ws["unlocked"]):
			continue
		var q: Array = ws["queue"]
		var rem_dt: float = dt
		while rem_dt > 0.0 and q.size() > 0:
			var job: Dictionary = q[0]
			var needed: float = float(job["duration"]) - float(job["elapsed"])
			if rem_dt >= needed:
				rem_dt -= needed
				q.pop_front()
				ws["ready_count"] = int(ws["ready_count"]) + 1
				jobs_finished += 1
			else:
				job["elapsed"] = float(job["elapsed"]) + rem_dt
				rem_dt = 0.0

	var guest_arrived: bool = false
	if not guest.is_empty():
		guest["remaining_time"] = float(guest["remaining_time"]) - dt
		if float(guest["remaining_time"]) <= 0.0:
			guest = {}
			guest_cooldown = 20.0
	else:
		guest_cooldown -= dt
		if guest_cooldown <= 0.0:
			guest = _create_guest()
			guest_cooldown = 30.0
			guest_arrived = not guest.is_empty()

	return {
		"crops_matured": crops_matured,
		"jobs_finished": jobs_finished,
		"guest_arrived": guest_arrived,
		"weather_changed": weather_changed,
		"radish_helped_plot": radish_helped_plot,
		"radish_helper_id": radish_helper_id
	}

func get_shichen_label() -> String:
	var names: Array[String] = [
		"子时·夜半", "丑时·鸡鸣", "寅时·平旦", "卯时·日出",
		"辰时·食时", "巳时·隅中", "午时·日中", "未时·日昳",
		"申时·哺时", "酉时·日入", "戌时·黄昏", "亥时·人定"
	]
	var idx: int = int(floor(fposmod(time_of_day, 1.0) * 12.0)) % 12
	return names[idx]

func to_json_string() -> String:
	last_saved_unix = Time.get_unix_time_from_system()
	var payload: Dictionary = {
		"version": version,
		"order_seq": order_seq,
		"dec_seq": dec_seq,
		"goal_seq": goal_seq,
		"coins": coins,
		"xp": xp,
		"level": level,
		"time_of_day": time_of_day,
		"day_count": day_count,
		"elapsed_sec": elapsed_sec,
		"last_saved_unix": last_saved_unix,
		"weather": weather,
		"weather_timer": weather_timer,
		"helper_timer": helper_timer,
		"stats": stats,
		"inventory": inventory,
		"plots": plots,
		"workshops": workshops,
		"decorations": decorations,
		"orders": orders,
		"goals": goals,
		"guest": guest,
		"guest_cooldown": guest_cooldown,
		"radish_state": radish_state,
		"discovered": discovered,
		"claimed_almanac": claimed_almanac
	}
	return JSON.stringify(payload)

func export_save_code() -> String:
	return "TY1:" + Marshalls.utf8_to_base64(to_json_string())

static func import_save_code(code: String) -> Dictionary:
	var trimmed := code.strip_edges()
	if not trimmed.begins_with("TY1:"):
		return {"ok": false, "reason": "invalid_prefix"}
	var b64 := trimmed.substr(4)
	var json_str := Marshalls.base64_to_utf8(b64)
	if json_str == "":
		return {"ok": false, "reason": "invalid_base64"}
	var loaded := from_json_string(json_str)
	if not bool(loaded["recovered"]):
		return {"ok": false, "reason": "invalid_payload"}
	return {"ok": true, "state": loaded["state"], "offline_sec": loaded["offline_sec"]}

static func from_json_string(json_str: String, now_unix: float = -1.0) -> Dictionary:
	var parsed: Variant = JSON.parse_string(json_str)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"state": create_initial(), "offline_sec": 0, "recovered": false}
	var d: Dictionary = parsed
	if not d.has("plots") or not d.has("workshops"):
		return {"state": create_initial(), "offline_sec": 0, "recovered": false}

	var s: GameState = create_initial()
	s.order_seq = int(d.get("order_seq", s.order_seq))
	s.dec_seq = int(d.get("dec_seq", s.dec_seq))
	s.goal_seq = int(d.get("goal_seq", s.goal_seq))
	s.coins = int(d.get("coins", s.coins))
	s.xp = int(d.get("xp", s.xp))
	s.level = int(d.get("level", s.level))
	s.time_of_day = float(d.get("time_of_day", s.time_of_day))
	s.day_count = int(d.get("day_count", s.day_count))
	s.elapsed_sec = float(d.get("elapsed_sec", s.elapsed_sec))
	s.last_saved_unix = float(d.get("last_saved_unix", 0.0))
	var w_val := String(d.get("weather", "sunny"))
	s.weather = w_val if GameData.WEATHERS.has(w_val) else "sunny"
	s.weather_timer = float(d.get("weather_timer", 75.0))
	s.helper_timer = float(d.get("helper_timer", 28.0))
	if typeof(d.get("stats")) == TYPE_DICTIONARY:
		for k in d["stats"].keys():
			s.stats[k] = d["stats"][k]
	if typeof(d.get("inventory")) == TYPE_DICTIONARY:
		s.inventory = d["inventory"]
	if typeof(d.get("plots")) == TYPE_ARRAY and d["plots"].size() == 12:
		s.plots.clear()
		for p in d["plots"]:
			s.plots.append(p)
	if typeof(d.get("workshops")) == TYPE_DICTIONARY:
		for wid in GameData.WORKSHOP_ORDER:
			if d["workshops"].has(wid):
				s.workshops[wid] = d["workshops"][wid]
	if typeof(d.get("decorations")) == TYPE_ARRAY:
		s.decorations.clear()
		for dec in d["decorations"]:
			s.decorations.append(dec)
	if typeof(d.get("orders")) == TYPE_ARRAY and d["orders"].size() > 0:
		s.orders.clear()
		for ord in d["orders"]:
			s.orders.append(ord)
	if typeof(d.get("goals")) == TYPE_ARRAY and d["goals"].size() > 0:
		s.goals.clear()
		for g in d["goals"]:
			s.goals.append(g)
	s._ensure_goals()
	if typeof(d.get("guest")) == TYPE_DICTIONARY:
		s.guest = d["guest"]
	s.guest_cooldown = float(d.get("guest_cooldown", s.guest_cooldown))
	if typeof(d.get("radish_state")) == TYPE_DICTIONARY:
		s.radish_state = d["radish_state"]
	s.sync_radish_unlocks()

	if typeof(d.get("discovered")) == TYPE_DICTIONARY:
		s.discovered = d["discovered"]
	if typeof(d.get("claimed_almanac")) == TYPE_DICTIONARY:
		s.claimed_almanac = d["claimed_almanac"]
	s._sync_discovered_from_state(false)

	var now: float = now_unix if now_unix >= 0.0 else Time.get_unix_time_from_system()
	var offline: float = 0.0
	if s.last_saved_unix > 0.0 and now > s.last_saved_unix:
		offline = clampf(now - s.last_saved_unix, 0.0, GameData.MAX_OFFLINE_SECONDS)
		if offline >= 2.0:
			s.tick(offline)
	s.last_saved_unix = now
	return {"state": s, "offline_sec": roundi(offline), "recovered": true}

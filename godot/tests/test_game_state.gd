extends SceneTree

var failures: int = 0
var passed: int = 0

func assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failures += 1
		printerr("FAIL [%s]: expected %s, got %s" % [label, str(expected), str(actual)])

func assert_true(cond: bool, label: String) -> void:
	assert_eq(cond, true, label)

func _init() -> void:
	test_initial_state()
	test_farming_lifecycle()
	test_workshop_and_kitchen()
	test_orders_guest_and_comfort()
	test_move_decoration_and_radish_perks()
	test_goals_and_serialization()
	test_expanded_veggies_dishes_and_assets()
	test_v13_updater_almanac_weather_and_save_code()

	print("Godot 4.8 Headless Engine Tests: %d passed, %d failed" % [passed, failures])
	quit(0 if failures == 0 else 1)

func test_initial_state() -> void:
	var s := GameState.create_initial(42)
	assert_eq(s.level, 1, "initial level")
	assert_eq(s.orders.size(), 3, "initial 3 orders")
	assert_eq(s.goals.size(), 3, "initial 3 goals")
	assert_true(not s.guest.is_empty(), "initial guest present")
	assert_eq(s.compute_comfort(), 33, "initial comfort 33")
	assert_eq(s.get_unlocked_radishes().size(), 2, "initial 2 radishes")

func test_farming_lifecycle() -> void:
	var s := GameState.create_initial(101)
	var before_coins := s.coins
	assert_true(bool(s.plant_plot(3, "wheat")["ok"]), "plant wheat on plot 3")
	assert_eq(s.coins, before_coins - 2, "seed cost deducted")
	assert_true(bool(s.water_plot(3)["ok"]), "water plot 3")
	assert_true(not bool(s.water_plot(3)["ok"]), "cannot double water")
	s.tick(8.0)
	assert_eq(float(s.plots[3]["progress"]), 1.0, "watered wheat matures in 8s")
	var h := s.harvest_plot(3)
	assert_true(bool(h["ok"]), "harvest plot 3")
	var batch := s.harvest_all_ready()
	assert_true(bool(batch["ok"]) and batch["harvested"].size() >= 2, "batch harvest ready plots")

func test_workshop_and_kitchen() -> void:
	var s := GameState.create_initial(11)
	s.inventory["wheat"] = 4
	assert_true(bool(s.start_workshop_job("mill")["ok"]), "start mill job 1")
	assert_true(bool(s.start_workshop_job("mill")["ok"]), "start mill job 2")
	var tr := s.tick(25.0)
	assert_eq(int(tr["jobs_finished"]), 2, "2 mill jobs finish")
	var col := s.collect_workshop_job("mill")
	assert_eq(int(col["count"]), 2, "collect 2 flour")
	assert_eq(int(s.inventory.get("flour", 0)), 2, "flour in inventory")

	s.inventory["cabbage"] = 2
	var cooked := s.cook_dish("stir_fry_cabbage")
	assert_true(bool(cooked["ok"]), "cook stir fry cabbage")
	assert_true(int(s.inventory.get("stir_fry_cabbage", 0)) >= 1, "dish added")

func test_orders_guest_and_comfort() -> void:
	var s := GameState.create_initial(33)
	s.coins = 500
	var placed := s.place_decoration("peach_tree", 2, 2)
	assert_true(bool(placed["ok"]), "place peach tree")
	assert_eq(int(placed["comfort"]), 48, "comfort increased to 48")
	assert_true(s.radish_state.has("chanzui"), "comfort >= 35 unlocks chanzui radish")

	var ord: Dictionary = s.orders[0]
	for k in ord["reqs"].keys():
		s.inventory[k] = int(s.inventory.get(k, 0)) + int(ord["reqs"][k])
	var res := s.fulfill_order(ord["id"])
	assert_true(bool(res["ok"]), "fulfill villager order")

	s.inventory[s.guest["dish_id"]] = int(s.guest["qty"])
	var gres := s.serve_guest()
	assert_true(bool(gres["ok"]), "serve visiting guest")
	assert_true(s.guest.is_empty(), "guest cleared after serving")

func test_move_decoration_and_radish_perks() -> void:
	var s := GameState.create_initial(55)
	var coins_before := s.coins
	# Move starter peach_tree from (1,1) to (0,0) for free
	var mv := s.move_decoration(1, 1, 0, 0)
	assert_true(bool(mv["ok"]) and bool(mv["moved"]), "free move decoration")
	assert_eq(s.coins, coins_before, "moving decoration costs 0 coins")
	assert_eq(s.find_decoration_at(1, 1), -1, "source tile now empty")
	assert_true(s.find_decoration_at(0, 0) >= 0, "target tile now occupied")
	# Cannot move onto occupied stone_lantern at (4,2)
	assert_eq(s.move_decoration(0, 0, 4, 2)["reason"], "tile_occupied", "reject move onto occupied")

	# Dadun radish increases water splash from 0.12 to 0.18
	s.radish_state["dadun"] = {"affection": 1, "last_pet_at": -99.0}
	s.plant_plot(3, "cabbage")
	var w := s.water_plot(3)
	assert_eq(float(w["splash"]), 0.18, "dadun perk boosts watering splash to 0.18")

	# Guanhua radish boosts comfort by +15%
	var base_c := s.compute_comfort()
	s.radish_state["guanhua"] = {"affection": 1, "last_pet_at": -99.0}
	assert_eq(s.compute_comfort(), roundi(float(base_c) * 1.15), "guanhua perk boosts comfort by 15%")

func test_goals_and_serialization() -> void:
	var s := GameState.create_initial(77)
	# Force a deterministic harvest goal to verify progress + claim
	s.goals[0] = {"id": "g_test", "metric": "harvest", "title": "test", "target": 2, "progress": 0, "reward_coins": 30, "reward_xp": 15}
	s.harvest_plot(0) # yields 2 wheat
	assert_eq(int(s.goals[0]["progress"]), 2, "harvest advances goal progress")
	assert_eq(s.get_claimable_goal_count(), 1, "goal now claimable")
	var c_before := s.coins
	var cl := s.claim_goal("g_test")
	assert_true(bool(cl["ok"]), "claim goal succeeds")
	assert_eq(s.coins, c_before + 30, "goal coins awarded")
	assert_true(s.goals[0]["id"] != "g_test", "claimed goal replaced with new goal")

	s.tick(20.0)
	var first := s.interact_radish("gengtian")
	assert_true(bool(first["ok"]) and int(first["bonus_coins"]) > 0, "radish pet gift")
	var second := s.interact_radish("gengtian")
	assert_eq(int(second["bonus_coins"]), 0, "radish cooldown prevents spam gift")

	s.plant_plot(4, "wheat")
	var saved := s.to_json_string()
	var loaded := GameState.from_json_string(saved, s.last_saved_unix + 30.0)
	assert_true(bool(loaded["recovered"]), "save recovered")
	assert_eq(int(loaded["offline_sec"]), 30, "offline 30s applied cleanly")
	var ls: GameState = loaded["state"]
	assert_eq(float(ls.plots[4]["progress"]), 1.0, "offline wheat matured")
	assert_eq(ls.goals.size(), 3, "goals preserved after reload")

	var corrupt := GameState.from_json_string("{bad json")
	assert_true(not bool(corrupt["recovered"]), "corrupt JSON safely falls back")

func test_expanded_veggies_dishes_and_assets() -> void:
	assert_eq(GameData.CROP_ORDER.size(), 10, "10 crops available")
	assert_eq(GameData.RECIPE_ORDER.size(), 12, "12 dishes available")

	# Verify every crop, workshop product, dish, decoration, and radish sprite exists
	for cid in GameData.CROP_ORDER:
		assert_true(ResourceLoader.exists(GameData.CROPS[cid]["sprite"]), "crop sprite exists: " + cid)
	for wid in GameData.WORKSHOP_ORDER:
		assert_true(ResourceLoader.exists(GameData.WORKSHOPS[wid]["product_sprite"]), "craft sprite exists: " + wid)
	for rid in GameData.RECIPE_ORDER:
		assert_true(ResourceLoader.exists(GameData.RECIPES[rid]["sprite"]), "dish sprite exists: " + rid)
	for did in GameData.DECORATION_ORDER:
		assert_true(ResourceLoader.exists(GameData.DECORATIONS[did]["sprite"]), "deco sprite exists: " + did)
	for r in GameData.RADISHES:
		assert_true(ResourceLoader.exists(r["sprite"]), "radish sprite exists: " + r["id"])

	# Verify new Level 1 veggies and dishes can be planted and cooked
	var s := GameState.create_initial(2026)
	assert_true(bool(s.plant_plot(3, "radish_veg")["ok"]), "plant white radish")
	assert_true(bool(s.plant_plot(4, "tomato")["ok"]), "plant red tomato")
	assert_true(bool(s.cook_dish("radish_soup")["ok"]), "cook radish soup with starter radishes")

	# Verify high-level feast hotpot with all new veggies
	s.level = 4
	s.inventory = {"tofu": 1, "eggplant": 1, "cabbage": 1, "tomato": 1, "chili": 1}
	assert_true(bool(s.cook_dish("feast_hotpot")["ok"]), "cook feast hotpot")
	assert_true(int(s.inventory.get("feast_hotpot", 0)) >= 1, "feast hotpot added to inventory")

func test_v13_updater_almanac_weather_and_save_code() -> void:
	# 1. UpdateManager payload parser (pure logic)
	var up_script := load("res://scripts/autoload/update_manager.gd")
	var newer: Dictionary = up_script.parse_update_payload(
		'{"version_code": 9, "version_name": "2.0.0", "apk_url": "https://example.com/a.apk", "notes": "hello"}',
		GameData.APP_VERSION_CODE
	)
	assert_true(bool(newer["ok"]) and bool(newer["has_update"]), "detects newer version_code")
	assert_eq(String(newer["version_name"]), "2.0.0", "parses version_name")

	var same: Dictionary = up_script.parse_update_payload(
		'{"version_code": %d, "version_name": "%s"}' % [GameData.APP_VERSION_CODE, GameData.APP_VERSION_NAME],
		GameData.APP_VERSION_CODE
	)
	assert_true(bool(same["ok"]) and not bool(same["has_update"]), "same version_code reports no update")
	var bad: Dictionary = up_script.parse_update_payload("not json", GameData.APP_VERSION_CODE)
	assert_true(not bool(bad["ok"]), "rejects malformed update json")

	# 2. Almanac discovery & claiming
	var entries := GameData.get_all_almanac_entries()
	assert_eq(entries.size(), 38, "38 total almanac entries (10+4+12+6+6)")
	var s := GameState.create_initial(303)
	assert_eq(s.get_unclaimed_almanac_count(), 0, "starter items pre-claimed")
	s.cook_dish("radish_soup")
	assert_true(s.discovered.has("dish:radish_soup"), "cooking new dish discovers almanac entry")
	assert_eq(s.get_unclaimed_almanac_count(), 1, "1 unclaimed almanac reward")
	var coins_b := s.coins
	assert_true(bool(s.claim_almanac_reward("dish:radish_soup")["ok"]), "claim almanac reward")
	assert_eq(s.coins, coins_b + 20, "almanac reward grants 20 coins")
	assert_true(not bool(s.claim_almanac_reward("dish:radish_soup")["ok"]), "cannot double-claim almanac")

	# 3. Weather rain auto-watering
	s.plant_plot(3, "tomato")
	assert_true(not bool(s.plots[3]["watered"]), "fresh plot starts dry")
	s.weather = "rain"
	s.weather_timer = 30.0
	s.tick(1.0)
	assert_true(bool(s.plots[3]["watered"]), "rain automatically waters dry planted plots")

	# 4. Radish helper auto-watering
	s.weather = "sunny"
	s.plant_plot(4, "wheat")
	s.helper_timer = 0.5
	var ht := s.tick(1.0)
	assert_eq(int(ht["radish_helped_plot"]), 4, "radish helper auto-waters dry plot 4")
	assert_true(bool(s.plots[4]["watered"]), "plot 4 watered by radish helper")

	# 5. Workshop batch fill
	s.inventory["wheat"] = 6
	var fill := s.fill_workshop_queue("mill")
	assert_true(bool(fill["ok"]) and int(fill["added"]) == 3, "fill_workshop_queue queues all 3 slots")

	# 6. Portable TY1 save code round-trip
	s.coins = 777
	var code := s.export_save_code()
	assert_true(code.begins_with("TY1:"), "save code starts with TY1:")
	var imp := GameState.import_save_code(code)
	assert_true(bool(imp["ok"]), "valid save code imports cleanly")
	var restored: GameState = imp["state"]
	assert_eq(restored.coins, 777, "restored coins match")
	assert_true(restored.discovered.has("dish:radish_soup"), "restored almanac discovery preserved")
	assert_true(not bool(GameState.import_save_code("BAD:123")["ok"]), "rejects bad save code prefix")

	# 7. Version constants stay synced with export_presets.cfg
	var cfg_text := FileAccess.get_file_as_string("res://export_presets.cfg")
	assert_true(cfg_text.contains("version/code=%d" % GameData.APP_VERSION_CODE), "export_presets version/code matches GameData")
	assert_true(cfg_text.contains('version/name="%s"' % GameData.APP_VERSION_NAME), "export_presets version/name matches GameData")

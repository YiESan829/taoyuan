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
	test_radish_and_serialization()

	print("Godot 4.8 Headless Engine Tests: %d passed, %d failed" % [passed, failures])
	quit(0 if failures == 0 else 1)

func test_initial_state() -> void:
	var s := GameState.create_initial(42)
	assert_eq(s.level, 1, "initial level")
	assert_eq(s.orders.size(), 3, "initial 3 orders")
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
	assert_eq(int(s.inventory.get("stir_fry_cabbage", 0)), 1, "dish added")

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

func test_radish_and_serialization() -> void:
	var s := GameState.create_initial(77)
	s.tick(20.0)
	var first := s.interact_radish("gengtian")
	assert_true(bool(first["ok"]) and int(first["bonus_coins"]) > 0, "radish pet gift")
	var second := s.interact_radish("gengtian")
	assert_eq(int(second["bonus_coins"]), 0, "radish cooldown prevents spam gift")

	s.plant_plot(4, "wheat")
	var saved := s.to_json_string()
	var loaded := GameState.from_json_string(saved, s.last_saved_unix + 30.0)
	assert_true(bool(loaded["recovered"]), "save recovered")
	assert_eq(int(loaded["offline_sec"]), 30, "offline 30s applied")
	var ls: GameState = loaded["state"]
	assert_eq(float(ls.plots[4]["progress"]), 1.0, "offline wheat matured")

	var corrupt := GameState.from_json_string("{bad json")
	assert_true(not bool(corrupt["recovered"]), "corrupt JSON safely falls back")

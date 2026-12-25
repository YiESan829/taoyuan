extends Node

signal state_changed
signal level_up(info: Dictionary)
signal toast(message: String)
signal plot_feedback(plot_index: int, text: String, color: Color, fx_type: String)
signal tile_feedback(col: int, row: int, text: String, color: Color)
signal building_feedback(building_id: String, text: String, color: Color)
signal radish_spoke(radish_id: String, text: String)
signal open_panel_requested(panel_name: String)
signal decorate_mode_changed(enabled: bool)

const SAVE_PATH: String = "user://save_v1.json"
const SAVE_TMP_PATH: String = "user://save_v1.json.tmp"
const SAVE_BAK_PATH: String = "user://save_v1.json.bak"

var state: GameState
var selected_seed: String = "wheat"
var time_speed: float = 1.0
var decorate_mode: bool = false
var selected_deco: String = "peach_tree" # or "__move__" or "__remove__"
var moving_deco_from: Vector2i = Vector2i(-1, -1)
var offline_welcome_sec: int = 0

var _save_timer: float = 0.0
var _dirty: bool = false

func _ready() -> void:
	load_game()

func _process(delta: float) -> void:
	if state == null:
		return
	var sim_dt: float = minf(delta, 0.1) * time_speed
	var res: Dictionary = state.tick(sim_dt)
	if int(res["jobs_finished"]) > 0:
		toast.emit("工坊有新成品出炉啦！")
		state_changed.emit()
		_dirty = true
	if bool(res["guest_arrived"]) and not state.guest.is_empty():
		toast.emit("%s 来访山门，想品尝农家热菜！" % state.guest["villager_name"])
		state_changed.emit()
	if int(res["crops_matured"]) > 0:
		state_changed.emit()
	var wchg: String = String(res.get("weather_changed", ""))
	if wchg != "" and GameData.WEATHERS.has(wchg):
		var wdef: Dictionary = GameData.WEATHERS[wchg]
		toast.emit("山间天气转为「%s」：%s" % [wdef["name"], wdef["desc"]])
		state_changed.emit()
	var helped_idx: int = int(res.get("radish_helped_plot", -1))
	if helped_idx >= 0:
		var hid: String = String(res.get("radish_helper_id", "gengtian"))
		radish_spoke.emit(hid, "耕田萝：我顺手帮梯田浇了山泉水萝卜~")
		plot_feedback.emit(helped_idx, "萝卜帮忙浇水!", Color("#9FE8F5"), "water")
		state_changed.emit()
		_dirty = true

	_save_timer += delta
	if _save_timer >= 5.0 or (_dirty and _save_timer >= 1.5):
		_save_timer = 0.0
		save_game()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save_game()

func _try_load_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var content := f.get_as_text()
	f.close()
	var loaded := GameState.from_json_string(content)
	if bool(loaded["recovered"]):
		return loaded
	return {}

func load_game() -> void:
	var loaded := _try_load_file(SAVE_PATH)
	if loaded.is_empty():
		loaded = _try_load_file(SAVE_BAK_PATH)
	if not loaded.is_empty():
		state = loaded["state"]
		offline_welcome_sec = int(loaded["offline_sec"])
		state_changed.emit()
		return
	state = GameState.create_initial()
	offline_welcome_sec = 0
	state_changed.emit()

func save_game() -> void:
	if state == null:
		return
	var json_str: String = state.to_json_string()
	var f := FileAccess.open(SAVE_TMP_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(json_str)
	f.flush()
	f.close()

	var abs_save := ProjectSettings.globalize_path(SAVE_PATH)
	var abs_tmp := ProjectSettings.globalize_path(SAVE_TMP_PATH)
	var abs_bak := ProjectSettings.globalize_path(SAVE_BAK_PATH)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(abs_save, abs_bak)
	DirAccess.rename_absolute(abs_tmp, abs_save)
	_dirty = false

func reset_game() -> void:
	state = GameState.create_initial()
	selected_seed = "wheat"
	moving_deco_from = Vector2i(-1, -1)
	set_decorate_mode(false)
	save_game()
	state_changed.emit()
	toast.emit("已重置存档，欢迎重新来到萝萝山~")

func set_decorate_mode(enabled: bool) -> void:
	decorate_mode = enabled
	moving_deco_from = Vector2i(-1, -1)
	decorate_mode_changed.emit(decorate_mode)

func _handle_level_ups(lups: Array) -> void:
	if lups.is_empty():
		return
	AudioManager.play("level_up")
	AudioManager.haptic(45)
	level_up.emit(lups[lups.size() - 1])

func interact_plot(plot_index: int, is_drag: bool) -> void:
	var p: Dictionary = state.plots[plot_index]
	if not bool(p["unlocked"]):
		if is_drag:
			return
		var res := state.unlock_plot(plot_index)
		if bool(res["ok"]):
			AudioManager.play("coin")
			AudioManager.haptic(20)
			plot_feedback.emit(plot_index, "开垦成功!", Color("#FFE599"), "sparkle")
			_handle_level_ups(res["level_ups"])
			_dirty = true
			state_changed.emit()
		elif res["reason"] == "level_locked":
			toast.emit("需要桃源达到 Lv.%d 才能开垦这块梯田" % int(res["req_level"]))
		elif res["reason"] == "insufficient_coins":
			toast.emit("铜钱不足，开垦需要 %d 文" % int(res["cost"]))
		return

	var cid: String = String(p["crop_id"])
	if cid != "" and float(p["progress"]) >= 1.0:
		var h := state.harvest_plot(plot_index)
		if bool(h["ok"]):
			AudioManager.play("harvest")
			AudioManager.haptic(18)
			plot_feedback.emit(plot_index, "+%d %s" % [int(h["yield_count"]), h["crop_name"]], Color("#FFE88A"), "sparkle")
			_handle_level_ups(h["level_ups"])
			_dirty = true
			state_changed.emit()
		return

	if cid != "" and float(p["progress"]) < 1.0:
		if not bool(p["watered"]):
			var w := state.water_plot(plot_index)
			if bool(w["ok"]):
				AudioManager.play("water")
				AudioManager.haptic(14)
				plot_feedback.emit(plot_index, "浇水加速!", Color("#9FE8F5"), "water")
				_dirty = true
				state_changed.emit()
		elif not is_drag:
			var crop: Dictionary = GameData.CROPS[cid]
			toast.emit("%s 生长中（%d%%）" % [crop["name"], roundi(float(p["progress"]) * 100.0)])
		return

	var planted := state.plant_plot(plot_index, selected_seed)
	if bool(planted["ok"]):
		AudioManager.play("plant")
		AudioManager.haptic(12)
		var crop: Dictionary = GameData.CROPS[selected_seed]
		plot_feedback.emit(plot_index, "播下 %s" % crop["name"], Color("#B6F29E"), "plant")
		_dirty = true
		state_changed.emit()
	elif not is_drag:
		if planted["reason"] == "insufficient_coins":
			toast.emit("铜钱不足，可以先交付订单或出售仓房作物~")
		elif planted["reason"] == "level_locked":
			toast.emit("该作物尚未解锁")

func harvest_all() -> void:
	var res := state.harvest_all_ready()
	if bool(res["ok"]):
		AudioManager.play("harvest")
		AudioManager.haptic(26)
		for h in res["harvested"]:
			var crop: Dictionary = GameData.CROPS[h["crop_id"]]
			plot_feedback.emit(int(h["plot_index"]), "+%d %s" % [int(h["yield_count"]), crop["name"]], Color("#FFE88A"), "sparkle")
		toast.emit("一键丰收了 %d 块梯田！" % res["harvested"].size())
		_handle_level_ups(res["level_ups"])
		_dirty = true
		state_changed.emit()

func interact_courtyard(col: int, row: int) -> void:
	if not decorate_mode:
		set_decorate_mode(true)
		toast.emit("已进入庭院装扮模式，可摆放、免费移动或收回摆件~")
		return

	if selected_deco == "__move__":
		if moving_deco_from.x < 0:
			if state.find_decoration_at(col, row) >= 0:
				moving_deco_from = Vector2i(col, row)
				AudioManager.play("click")
				AudioManager.haptic(14)
				toast.emit("已选中摆件，请点击庭院任意空位免费移过去~")
				state_changed.emit()
			else:
				toast.emit("请先点选一个已摆放的摆件")
		else:
			var mv := state.move_decoration(moving_deco_from.x, moving_deco_from.y, col, row)
			if bool(mv["ok"]):
				moving_deco_from = Vector2i(-1, -1)
				AudioManager.play("plant")
				AudioManager.haptic(16)
				if bool(mv.get("moved", false)):
					tile_feedback.emit(col, row, "移动完成!", Color("#C5F2C7"))
				state_changed.emit()
				_dirty = true
			elif mv["reason"] == "tile_occupied":
				# Switch selection directly to the other decoration
				moving_deco_from = Vector2i(col, row)
				AudioManager.play("click")
				toast.emit("已切换选中该摆件，请点击空位移动~")
				state_changed.emit()
		return

	if selected_deco == "__remove__":
		var rem := state.remove_decoration(col, row)
		if bool(rem["ok"]):
			AudioManager.play("coin")
			AudioManager.haptic(18)
			tile_feedback.emit(col, row, "收回 +%d文" % int(rem["refund"]), Color("#F6D788"))
			_dirty = true
			state_changed.emit()
		else:
			toast.emit("这格草地上没有可收回的摆件")
		return

	var placed := state.place_decoration(selected_deco, col, row)
	if bool(placed["ok"]):
		AudioManager.play("harvest")
		AudioManager.haptic(20)
		var def: Dictionary = GameData.DECORATIONS[selected_deco]
		tile_feedback.emit(col, row, "%s 舒适度+%d" % [def["name"], int(def["comfort"])], Color("#FFD4E0"))
		var new_rads: Array = placed["new_radishes"]
		if new_rads.size() > 0:
			toast.emit("新伙伴「%s」来到萝萝山啦！" % new_rads[0]["name"])
		_handle_level_ups(placed["level_ups"])
		_dirty = true
		state_changed.emit()
	elif placed["reason"] == "tile_occupied":
		toast.emit("这格已有摆件，可用「移动」免费挪位或「收回」")
	elif placed["reason"] == "insufficient_coins":
		toast.emit("铜钱不足，先完成几个订单攒钱吧~")
	elif placed["reason"] == "level_locked":
		toast.emit("桃源等级不足，暂未解锁该摆件")

func tap_radish(radish_id: String) -> void:
	var res := state.interact_radish(radish_id)
	if bool(res["ok"]):
		AudioManager.play("radish")
		AudioManager.haptic(16)
		radish_spoke.emit(radish_id, "%s：%s" % [res["name"], res["line"]])
		if int(res["bonus_coins"]) > 0:
			toast.emit("摸了摸 %s，开心掉落 +%d文 铜钱！" % [res["name"], int(res["bonus_coins"])])
			_handle_level_ups(res["level_ups"])
		_dirty = true
		state_changed.emit()

func do_unlock_workshop(wid: String) -> void:
	var res := state.unlock_workshop(wid)
	if bool(res["ok"]):
		AudioManager.play("coin")
		AudioManager.haptic(22)
		building_feedback.emit("workshop", "修建 %s!" % GameData.WORKSHOPS[wid]["name"], Color("#F7E096"))
		_handle_level_ups(res["level_ups"])
		_dirty = true
		state_changed.emit()

func do_start_workshop(wid: String) -> void:
	var res := state.start_workshop_job(wid)
	if bool(res["ok"]):
		AudioManager.play("plant")
		AudioManager.haptic(14)
		_dirty = true
		state_changed.emit()

func do_collect_workshop(wid: String) -> void:
	var res := state.collect_workshop_job(wid)
	if bool(res["ok"]):
		AudioManager.play("harvest")
		AudioManager.haptic(20)
		building_feedback.emit("workshop", "+%d %s" % [int(res["count"]), res["product_name"]], Color("#FFE88A"))
		toast.emit("收取了 %d 份 %s！" % [int(res["count"]), res["product_name"]])
		_handle_level_ups(res["level_ups"])
		_dirty = true
		state_changed.emit()

func do_cook(rid: String) -> void:
	var res := state.cook_dish(rid)
	if bool(res["ok"]):
		AudioManager.play("cook")
		AudioManager.haptic(20)
		if bool(res.get("bonus_dish", false)):
			building_feedback.emit("kitchen", "双份 %s!" % res["recipe_name"], Color("#FFE07D"))
			toast.emit("掌勺萝助力！一次出锅 2 份「%s」！" % res["recipe_name"])
		else:
			building_feedback.emit("kitchen", "出锅 %s!" % res["recipe_name"], Color("#FFD28A"))
			toast.emit("香喷喷的「%s」出锅啦！" % res["recipe_name"])
		_handle_level_ups(res["level_ups"])
		_dirty = true
		state_changed.emit()

func do_fulfill_order(oid: String) -> void:
	var res := state.fulfill_order(oid)
	if bool(res["ok"]):
		AudioManager.play("coin")
		AudioManager.haptic(22)
		building_feedback.emit("orders", "+%d文" % int(res["coins"]), Color("#FFE88A"))
		toast.emit("订单交付成功！获得 %d 文与 %d 经验" % [int(res["coins"]), int(res["xp"])])
		_handle_level_ups(res["level_ups"])
		_dirty = true
		state_changed.emit()

func do_refresh_order(oid: String) -> void:
	AudioManager.play("click")
	state.refresh_order(oid)
	toast.emit("蒲公英带来了新订单~")
	_dirty = true
	state_changed.emit()

func do_serve_guest() -> void:
	var res := state.serve_guest()
	if bool(res["ok"]):
		AudioManager.play("coin")
		AudioManager.haptic(24)
		building_feedback.emit("orders", "招待 +%d文" % int(res["coins"]), Color("#FFE88A"))
		toast.emit("%s 心满意足离开，留下 %d 文赏金！" % [res["villager_name"], int(res["coins"])])
		_handle_level_ups(res["level_ups"])
		_dirty = true
		state_changed.emit()

func do_claim_goal(goal_id: String) -> void:
	var res := state.claim_goal(goal_id)
	if bool(res["ok"]):
		AudioManager.play("coin")
		AudioManager.haptic(24)
		toast.emit("杂记目标达成！领取 %d 文铜钱与 %d 经验！" % [int(res["coins"]), int(res["xp"])])
		_handle_level_ups(res["level_ups"])
		_dirty = true
		state_changed.emit()

func do_sell_item(item_id: String, qty: int) -> void:
	var res := state.sell_item(item_id, qty)
	if bool(res["ok"]):
		AudioManager.play("coin")
		AudioManager.haptic(16)
		toast.emit("售出获得 +%d 文铜钱" % int(res["coins"]))
		_dirty = true
		state_changed.emit()

func do_fill_workshop(wid: String) -> void:
	var res := state.fill_workshop_queue(wid)
	if bool(res["ok"]):
		AudioManager.play("plant")
		AudioManager.haptic(18)
		toast.emit("已一键排入 %d 份加工工单！" % int(res["added"]))
		_dirty = true
		state_changed.emit()

func do_claim_almanac(almanac_key: String) -> void:
	var res := state.claim_almanac_reward(almanac_key)
	if bool(res["ok"]):
		AudioManager.play("coin")
		AudioManager.haptic(22)
		toast.emit("图鉴首发现赏金：+%d文 铜钱 · +%d 经验！" % [int(res["coins"]), int(res["xp"])])
		_handle_level_ups(res["level_ups"])
		_dirty = true
		state_changed.emit()

func copy_save_code_to_clipboard() -> void:
	save_game()
	var code := state.export_save_code()
	DisplayServer.clipboard_set(code)
	AudioManager.play("click")
	toast.emit("存档码已复制到剪贴板，可粘贴保存或跨手机恢复！")

func import_save_code_from_clipboard() -> bool:
	var clip := DisplayServer.clipboard_get()
	var res := GameState.import_save_code(clip)
	if bool(res["ok"]):
		state = res["state"]
		set_decorate_mode(false)
		save_game()
		AudioManager.play("level_up")
		AudioManager.haptic(30)
		state_changed.emit()
		toast.emit("存档码导入成功！欢迎回到你的萝萝山~")
		return true
	toast.emit("剪贴板里没有有效的桃源存档码（需以 TY1: 开头）")
	return false

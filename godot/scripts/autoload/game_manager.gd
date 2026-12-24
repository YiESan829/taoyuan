extends Node

signal state_changed
signal level_up(info: Dictionary)
signal toast(message: String)
signal plot_feedback(plot_index: int, text: String, color: Color)
signal tile_feedback(col: int, row: int, text: String, color: Color)
signal building_feedback(building_id: String, text: String, color: Color)
signal radish_spoke(radish_id: String, text: String)
signal open_panel_requested(panel_name: String)
signal decorate_mode_changed(enabled: bool)

const SAVE_PATH: String = "user://save_v1.json"

var state: GameState
var selected_seed: String = "wheat"
var time_speed: float = 1.0
var decorate_mode: bool = false
var selected_deco: String = "peach_tree"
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

	_save_timer += delta
	if _save_timer >= 5.0 or (_dirty and _save_timer >= 1.5):
		_save_timer = 0.0
		save_game()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save_game()

func load_game() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f != null:
			var content := f.get_as_text()
			f.close()
			var loaded := GameState.from_json_string(content)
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
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(state.to_json_string())
		f.close()
	_dirty = false

func reset_game() -> void:
	state = GameState.create_initial()
	selected_seed = "wheat"
	set_decorate_mode(false)
	save_game()
	state_changed.emit()
	toast.emit("已重置存档，欢迎重新来到萝萝山~")

func set_decorate_mode(enabled: bool) -> void:
	decorate_mode = enabled
	decorate_mode_changed.emit(decorate_mode)

func _handle_level_ups(lups: Array) -> void:
	if lups.is_empty():
		return
	AudioManager.play("level_up")
	level_up.emit(lups[lups.size() - 1])

func interact_plot(plot_index: int, is_drag: bool) -> void:
	var p: Dictionary = state.plots[plot_index]
	if not bool(p["unlocked"]):
		if is_drag:
			return
		var res := state.unlock_plot(plot_index)
		if bool(res["ok"]):
			AudioManager.play("coin")
			plot_feedback.emit(plot_index, "开垦成功!", Color("#FFE599"))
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
			plot_feedback.emit(plot_index, "+%d %s" % [int(h["yield_count"]), h["crop_name"]], Color("#FFE88A"))
			_handle_level_ups(h["level_ups"])
			_dirty = true
			state_changed.emit()
		return

	if cid != "" and float(p["progress"]) < 1.0:
		if not bool(p["watered"]):
			var w := state.water_plot(plot_index)
			if bool(w["ok"]):
				AudioManager.play("water")
				plot_feedback.emit(plot_index, "浇水加速!", Color("#9FE8F5"))
				_dirty = true
				state_changed.emit()
		elif not is_drag:
			var crop: Dictionary = GameData.CROPS[cid]
			toast.emit("%s 生长中（%d%%）" % [crop["name"], roundi(float(p["progress"]) * 100.0)])
		return

	# Empty plot -> plant selected seed
	var planted := state.plant_plot(plot_index, selected_seed)
	if bool(planted["ok"]):
		AudioManager.play("plant")
		var crop: Dictionary = GameData.CROPS[selected_seed]
		plot_feedback.emit(plot_index, "播下 %s" % crop["name"], Color("#B6F29E"))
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
		for h in res["harvested"]:
			var crop: Dictionary = GameData.CROPS[h["crop_id"]]
			plot_feedback.emit(int(h["plot_index"]), "+%d %s" % [int(h["yield_count"]), crop["name"]], Color("#FFE88A"))
		toast.emit("一键丰收了 %d 块梯田！" % res["harvested"].size())
		_handle_level_ups(res["level_ups"])
		_dirty = true
		state_changed.emit()

func interact_courtyard(col: int, row: int) -> void:
	if not decorate_mode:
		set_decorate_mode(true)
		toast.emit("已进入庭院装扮模式，点击草地空位摆放摆件~")
		return
	if selected_deco == "__remove__":
		var rem := state.remove_decoration(col, row)
		if bool(rem["ok"]):
			AudioManager.play("coin")
			tile_feedback.emit(col, row, "收回 +%d文" % int(rem["refund"]), Color("#F6D788"))
			_dirty = true
			state_changed.emit()
		else:
			toast.emit("这格草地上没有可收回的摆件")
		return

	var placed := state.place_decoration(selected_deco, col, row)
	if bool(placed["ok"]):
		AudioManager.play("harvest")
		var def: Dictionary = GameData.DECORATIONS[selected_deco]
		tile_feedback.emit(col, row, "%s 舒适度+%d" % [def["name"], int(def["comfort"])], Color("#FFD4E0"))
		var new_rads: Array = placed["new_radishes"]
		if new_rads.size() > 0:
			toast.emit("新伙伴「%s」来到萝萝山啦！" % new_rads[0]["name"])
		_handle_level_ups(placed["level_ups"])
		_dirty = true
		state_changed.emit()
	elif placed["reason"] == "tile_occupied":
		toast.emit("这格已有摆件，可切换到「收回」移走")
	elif placed["reason"] == "insufficient_coins":
		toast.emit("铜钱不足，先完成几个订单攒钱吧~")
	elif placed["reason"] == "level_locked":
		toast.emit("桃源等级不足，暂未解锁该摆件")

func tap_radish(radish_id: String) -> void:
	var res := state.interact_radish(radish_id)
	if bool(res["ok"]):
		AudioManager.play("radish")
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
		building_feedback.emit("workshop", "修建 %s!" % GameData.WORKSHOPS[wid]["name"], Color("#F7E096"))
		_handle_level_ups(res["level_ups"])
		_dirty = true
		state_changed.emit()

func do_start_workshop(wid: String) -> void:
	var res := state.start_workshop_job(wid)
	if bool(res["ok"]):
		AudioManager.play("plant")
		_dirty = true
		state_changed.emit()

func do_collect_workshop(wid: String) -> void:
	var res := state.collect_workshop_job(wid)
	if bool(res["ok"]):
		AudioManager.play("harvest")
		building_feedback.emit("workshop", "+%d %s" % [int(res["count"]), res["product_name"]], Color("#FFE88A"))
		toast.emit("收取了 %d 份 %s！" % [int(res["count"]), res["product_name"]])
		_handle_level_ups(res["level_ups"])
		_dirty = true
		state_changed.emit()

func do_cook(rid: String) -> void:
	var res := state.cook_dish(rid)
	if bool(res["ok"]):
		AudioManager.play("cook")
		building_feedback.emit("kitchen", "出锅 %s!" % res["recipe_name"], Color("#FFD28A"))
		toast.emit("香喷喷的「%s」出锅啦！" % res["recipe_name"])
		_handle_level_ups(res["level_ups"])
		_dirty = true
		state_changed.emit()

func do_fulfill_order(oid: String) -> void:
	var res := state.fulfill_order(oid)
	if bool(res["ok"]):
		AudioManager.play("coin")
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
		building_feedback.emit("orders", "招待 +%d文" % int(res["coins"]), Color("#FFE88A"))
		toast.emit("%s 心满意足离开，留下 %d 文赏金！" % [res["villager_name"], int(res["coins"])])
		_handle_level_ups(res["level_ups"])
		_dirty = true
		state_changed.emit()

func do_sell_item(item_id: String, qty: int) -> void:
	var res := state.sell_item(item_id, qty)
	if bool(res["ok"]):
		AudioManager.play("coin")
		toast.emit("售出获得 +%d 文铜钱" % int(res["coins"]))
		_dirty = true
		state_changed.emit()

class_name HudUi
extends CanvasLayer

const COLOR_PAPER := Color(0.985, 0.96, 0.905, 0.95)
const COLOR_PAPER_SOLID := Color("#FBF5E7")
const COLOR_PAPER_HEAD := Color("#EFE1C4")
const COLOR_INK := Color("#3C2B1E")
const COLOR_MUTED := Color("#765C44")
const COLOR_JADE := Color("#3C7C68")
const COLOR_JADE_DARK := Color("#2A5E4E")
const COLOR_VERMILION := Color("#C94C3E")
const COLOR_GOLD := Color("#E5B44B")
const COLOR_BORDER := Color(0.50, 0.37, 0.24, 0.45)

var _root_margin: MarginContainer
var _lv_label: Label
var _xp_bar: ProgressBar
var _xp_label: Label
var _coins_label: Label
var _comfort_label: Label
var _shichen_label: Label
var _goals_btn: Button
var _speed_btn: Button
var _bgm_btn: Button
var _sfx_btn: Button
var _harvest_all_btn: Button
var _seed_scroll: ScrollContainer
var _seed_box: HBoxContainer
var _deco_bar: PanelContainer
var _deco_box: HBoxContainer
var _nav_deco_btn: Button
var _nav_ws_btn: Button
var _nav_kitchen_btn: Button
var _nav_orders_btn: Button
var _nav_bag_btn: Button
var _set_btn: Button
var _toast_label: Label
var _toast_panel: PanelContainer
var _toast_timer: float = 0.0

var _modal_backdrop: ColorRect
var _modal_card: PanelContainer
var _modal_scroll: ScrollContainer
var _modal_title: Label
var _modal_content: VBoxContainer
var _current_modal: String = ""
var _bag_tab: String = "warehouse"
var _confirm_reset_armed: bool = false
var _last_level_up: Dictionary = {}
var _ui_refresh_timer: float = 0.0
var _back_exit_timer: float = 0.0

func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	_build_paper_atmosphere()
	_build_hud()
	_build_modal()
	_apply_safe_area_and_sizes()

	get_viewport().size_changed.connect(_apply_safe_area_and_sizes)
	GameManager.state_changed.connect(_refresh_all)
	GameManager.decorate_mode_changed.connect(_on_decorate_mode_changed)
	GameManager.open_panel_requested.connect(_open_modal)
	GameManager.toast.connect(_show_toast)
	GameManager.level_up.connect(_on_level_up)
	UpdateManager.status_changed.connect(_refresh_all)

	_refresh_all()
	if GameManager.offline_welcome_sec >= 10:
		_show_toast("欢迎回到萝萝山！离线 %d 秒期间庄稼与工坊已继续生长~" % GameManager.offline_welcome_sec)
	else:
		_show_toast("欢迎来到萝萝山！滑过梯田可连片播种收割，双指捏合可缩放山景~")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _current_modal != "":
			_close_modal()
		elif GameManager.decorate_mode:
			GameManager.set_decorate_mode(false)
		elif _back_exit_timer > 0.0:
			GameManager.save_game()
			get_tree().quit()
		else:
			_back_exit_timer = 2.2
			_show_toast("再按一次返回键保存并退出萝萝山")
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		GameManager.save_game()
		get_tree().quit()

func _apply_safe_area_and_sizes() -> void:
	var vp := get_viewport().get_visible_rect().size
	var m_left: int = 16
	var m_right: int = 16
	var m_top: int = 12
	var m_bottom: int = 12

	var screen_size := DisplayServer.screen_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if screen_size.x > 0 and screen_size.y > 0 and safe.size.x > 0 and safe.size.y > 0:
		var sx: float = vp.x / float(screen_size.x)
		var sy: float = vp.y / float(screen_size.y)
		m_left = maxi(16, int(ceil(float(safe.position.x) * sx)) + 8)
		m_top = maxi(12, int(ceil(float(safe.position.y) * sy)) + 6)
		m_right = maxi(16, int(ceil(float(screen_size.x - safe.end.x) * sx)) + 8)
		m_bottom = maxi(12, int(ceil(float(screen_size.y - safe.end.y) * sy)) + 6)

	if _root_margin != null:
		_root_margin.add_theme_constant_override("margin_left", m_left)
		_root_margin.add_theme_constant_override("margin_right", m_right)
		_root_margin.add_theme_constant_override("margin_top", m_top)
		_root_margin.add_theme_constant_override("margin_bottom", m_bottom)

	if _modal_card != null and _modal_scroll != null:
		var mw: float = clampf(vp.x * 0.84, 520.0, 820.0)
		var mh: float = clampf(vp.y * 0.80, 360.0, 540.0)
		_modal_card.custom_minimum_size = Vector2(mw, mh)
		_modal_scroll.custom_minimum_size = Vector2(mw - 16.0, mh - 70.0)

	if _seed_scroll != null:
		var max_seed_w: float = clampf(vp.x - 560.0, 220.0, 500.0)
		_seed_scroll.custom_minimum_size = Vector2(max_seed_w, 56.0)

func _build_paper_atmosphere() -> void:
	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/paper_atmosphere.gdshader")
	overlay.material = mat
	add_child(overlay)

func _make_box_style(bg: Color, border: Color = COLOR_BORDER, radius: int = 16, pad_h: int = 14, pad_v: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb

func _style_button(btn: Button, bg: Color, fg: Color, radius: int = 12, font_sz: int = 16) -> void:
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_disabled_color", fg.lerp(Color(0.5, 0.5, 0.5), 0.55))
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_stylebox_override("normal", _make_box_style(bg, COLOR_BORDER, radius, 12, 8))
	btn.add_theme_stylebox_override("hover", _make_box_style(bg.lightened(0.06), COLOR_BORDER, radius, 12, 8))
	btn.add_theme_stylebox_override("pressed", _make_box_style(bg.darkened(0.08), COLOR_BORDER, radius, 12, 8))
	btn.add_theme_stylebox_override("disabled", _make_box_style(bg.darkened(0.15) * Color(1, 1, 1, 0.55), COLOR_BORDER, radius, 12, 8))

func _make_pill() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _make_box_style(COLOR_PAPER, COLOR_BORDER, 22, 13, 7))
	return p

func _build_hud() -> void:
	_root_margin = MarginContainer.new()
	_root_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root_margin)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_margin.add_child(vbox)

	# --- TOP BAR ---
	var top_bar := HBoxContainer.new()
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_theme_constant_override("separation", 8)
	vbox.add_child(top_bar)

	var lv_pill := _make_pill()
	var lv_row := HBoxContainer.new()
	lv_row.add_theme_constant_override("separation", 7)
	lv_pill.add_child(lv_row)
	_lv_label = Label.new()
	_lv_label.add_theme_font_size_override("font_size", 17)
	_lv_label.add_theme_color_override("font_color", COLOR_VERMILION)
	lv_row.add_child(_lv_label)
	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(88.0, 11.0)
	_xp_bar.show_percentage = false
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var xp_bg := StyleBoxFlat.new()
	xp_bg.bg_color = Color(0.5, 0.38, 0.25, 0.25)
	xp_bg.set_corner_radius_all(6)
	var xp_fg := StyleBoxFlat.new()
	xp_fg.bg_color = Color("#5CA678")
	xp_fg.set_corner_radius_all(6)
	_xp_bar.add_theme_stylebox_override("background", xp_bg)
	_xp_bar.add_theme_stylebox_override("fill", xp_fg)
	lv_row.add_child(_xp_bar)
	_xp_label = Label.new()
	_xp_label.add_theme_font_size_override("font_size", 14)
	_xp_label.add_theme_color_override("font_color", COLOR_MUTED)
	lv_row.add_child(_xp_label)
	top_bar.add_child(lv_pill)

	var coin_pill := _make_pill()
	_coins_label = Label.new()
	_coins_label.add_theme_font_size_override("font_size", 16)
	_coins_label.add_theme_color_override("font_color", COLOR_INK)
	coin_pill.add_child(_coins_label)
	top_bar.add_child(coin_pill)

	var comf_pill := _make_pill()
	_comfort_label = Label.new()
	_comfort_label.add_theme_font_size_override("font_size", 15)
	_comfort_label.add_theme_color_override("font_color", COLOR_JADE_DARK)
	comf_pill.add_child(_comfort_label)
	top_bar.add_child(comf_pill)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(spacer)

	var time_pill := _make_pill()
	_shichen_label = Label.new()
	_shichen_label.add_theme_font_size_override("font_size", 15)
	_shichen_label.add_theme_color_override("font_color", COLOR_INK)
	time_pill.add_child(_shichen_label)
	top_bar.add_child(time_pill)

	_goals_btn = Button.new()
	_goals_btn.text = "杂记"
	_goals_btn.custom_minimum_size = Vector2(68.0, 42.0)
	_style_button(_goals_btn, COLOR_PAPER, COLOR_INK, 20, 15)
	_goals_btn.pressed.connect(func():
		AudioManager.play("click")
		_open_modal("goals")
	)
	top_bar.add_child(_goals_btn)

	_speed_btn = Button.new()
	_speed_btn.text = "1x"
	_speed_btn.custom_minimum_size = Vector2(48.0, 42.0)
	_style_button(_speed_btn, COLOR_PAPER, COLOR_INK, 20, 15)
	_speed_btn.pressed.connect(func():
		AudioManager.play("click")
		GameManager.time_speed = 2.0 if GameManager.time_speed < 1.5 else 1.0
		_speed_btn.text = "2x" if GameManager.time_speed > 1.5 else "1x"
		_style_button(_speed_btn, COLOR_JADE if GameManager.time_speed > 1.5 else COLOR_PAPER, Color.WHITE if GameManager.time_speed > 1.5 else COLOR_INK, 20, 15)
		_show_toast("已开启 2 倍时光流速~" if GameManager.time_speed > 1.5 else "恢复悠闲 1 倍流速")
	)
	top_bar.add_child(_speed_btn)

	_bgm_btn = Button.new()
	_bgm_btn.text = "乐"
	_bgm_btn.custom_minimum_size = Vector2(44.0, 42.0)
	_style_button(_bgm_btn, COLOR_JADE, Color.WHITE, 20, 15)
	_bgm_btn.pressed.connect(func():
		var m := AudioManager.toggle_bgm()
		_bgm_btn.text = "停" if m else "乐"
		_style_button(_bgm_btn, COLOR_PAPER if m else COLOR_JADE, COLOR_MUTED if m else Color.WHITE, 20, 15)
	)
	top_bar.add_child(_bgm_btn)

	_sfx_btn = Button.new()
	_sfx_btn.text = "声"
	_sfx_btn.custom_minimum_size = Vector2(44.0, 42.0)
	_style_button(_sfx_btn, COLOR_PAPER, COLOR_INK, 20, 15)
	_sfx_btn.pressed.connect(func():
		var m := AudioManager.toggle_sfx()
		_sfx_btn.text = "静" if m else "声"
	)
	top_bar.add_child(_sfx_btn)

	_set_btn = Button.new()
	_set_btn.text = "手记"
	_set_btn.custom_minimum_size = Vector2(60.0, 42.0)
	_style_button(_set_btn, COLOR_PAPER, COLOR_INK, 20, 15)
	_set_btn.pressed.connect(func():
		AudioManager.play("click")
		_confirm_reset_armed = false
		_open_modal("settings")
	)
	top_bar.add_child(_set_btn)

	# --- DECORATE FLOATING TOOLBAR ---
	_deco_bar = PanelContainer.new()
	_deco_bar.add_theme_stylebox_override("panel", _make_box_style(COLOR_PAPER, COLOR_GOLD, 18, 10, 8))
	_deco_bar.visible = false
	var deco_scroll := ScrollContainer.new()
	deco_scroll.custom_minimum_size = Vector2(0.0, 52.0)
	deco_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_deco_bar.add_child(deco_scroll)
	_deco_box = HBoxContainer.new()
	_deco_box.add_theme_constant_override("separation", 8)
	deco_scroll.add_child(_deco_box)
	vbox.add_child(_deco_bar)

	var mid_spacer := Control.new()
	mid_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(mid_spacer)

	# --- TOAST BANNER ---
	var toast_center := CenterContainer.new()
	toast_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(toast_center)
	_toast_panel = PanelContainer.new()
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.23, 0.16, 0.11, 0.90), Color(0.95, 0.86, 0.65, 0.5), 20, 18, 7))
	_toast_panel.visible = false
	_toast_label = Label.new()
	_toast_label.add_theme_font_size_override("font_size", 16)
	_toast_label.add_theme_color_override("font_color", Color("#FFF8EA"))
	_toast_panel.add_child(_toast_label)
	toast_center.add_child(_toast_panel)

	# --- BOTTOM ACTION DOCK ---
	var bottom_row := HBoxContainer.new()
	bottom_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_row.add_theme_constant_override("separation", 10)
	vbox.add_child(bottom_row)

	var farm_dock := PanelContainer.new()
	farm_dock.add_theme_stylebox_override("panel", _make_box_style(COLOR_PAPER, COLOR_BORDER, 22, 10, 7))
	var farm_hbox := HBoxContainer.new()
	farm_hbox.add_theme_constant_override("separation", 8)
	farm_dock.add_child(farm_hbox)

	_harvest_all_btn = Button.new()
	_harvest_all_btn.text = "一键收割"
	_harvest_all_btn.custom_minimum_size = Vector2(114.0, 52.0)
	_style_button(_harvest_all_btn, COLOR_GOLD, Color("#4D2D0E"), 14, 16)
	_harvest_all_btn.pressed.connect(func(): GameManager.harvest_all())
	farm_hbox.add_child(_harvest_all_btn)

	_seed_scroll = ScrollContainer.new()
	_seed_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_seed_scroll.custom_minimum_size = Vector2(420.0, 56.0)
	farm_hbox.add_child(_seed_scroll)

	_seed_box = HBoxContainer.new()
	_seed_box.add_theme_constant_override("separation", 6)
	_seed_scroll.add_child(_seed_box)
	bottom_row.add_child(farm_dock)

	var bspacer := Control.new()
	bspacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bspacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_row.add_child(bspacer)

	var nav_dock := PanelContainer.new()
	nav_dock.add_theme_stylebox_override("panel", _make_box_style(COLOR_PAPER, COLOR_BORDER, 22, 10, 7))
	var nav_hbox := HBoxContainer.new()
	nav_hbox.add_theme_constant_override("separation", 7)
	nav_dock.add_child(nav_hbox)

	_nav_ws_btn = _make_nav_button("工坊", func(): _open_modal("workshop"))
	_nav_kitchen_btn = _make_nav_button("灶台", func(): _open_modal("kitchen"))
	_nav_orders_btn = _make_nav_button("订单", func(): _open_modal("orders"))
	_nav_deco_btn = _make_nav_button("装扮", func():
		AudioManager.play("click")
		GameManager.set_decorate_mode(not GameManager.decorate_mode)
	)
	_nav_bag_btn = _make_nav_button("仓房", func(): _open_modal("bag"))

	nav_hbox.add_child(_nav_ws_btn)
	nav_hbox.add_child(_nav_kitchen_btn)
	nav_hbox.add_child(_nav_orders_btn)
	nav_hbox.add_child(_nav_deco_btn)
	nav_hbox.add_child(_nav_bag_btn)
	bottom_row.add_child(nav_dock)

func _make_nav_button(label_txt: String, cb: Callable) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.custom_minimum_size = Vector2(72.0, 52.0)
	_style_button(btn, Color("#F3E8D0"), COLOR_INK, 14, 16)
	btn.pressed.connect(func():
		AudioManager.play("click")
		cb.call()
	)
	return btn

func _build_modal() -> void:
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.12, 0.09, 0.06, 0.48)
	_modal_backdrop.visible = false
	_modal_backdrop.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			_close_modal()
	)
	add_child(_modal_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_backdrop.add_child(center)

	_modal_card = PanelContainer.new()
	_modal_card.custom_minimum_size = Vector2(760.0, 480.0)
	_modal_card.add_theme_stylebox_override("panel", _make_box_style(COLOR_PAPER_SOLID, Color("#8F6B46"), 22, 0, 0))
	center.add_child(_modal_card)

	var mvbox := VBoxContainer.new()
	mvbox.add_theme_constant_override("separation", 0)
	_modal_card.add_child(mvbox)

	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", _make_box_style(COLOR_PAPER_HEAD, COLOR_BORDER, 20, 18, 12))
	var hrow := HBoxContainer.new()
	header.add_child(hrow)
	_modal_title = Label.new()
	_modal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_title.add_theme_font_size_override("font_size", 22)
	_modal_title.add_theme_color_override("font_color", COLOR_INK)
	hrow.add_child(_modal_title)
	var close_btn := Button.new()
	close_btn.text = "关闭"
	close_btn.custom_minimum_size = Vector2(72.0, 40.0)
	_style_button(close_btn, COLOR_PAPER_SOLID, COLOR_INK, 14, 15)
	close_btn.pressed.connect(_close_modal)
	hrow.add_child(close_btn)
	mvbox.add_child(header)

	_modal_scroll = ScrollContainer.new()
	_modal_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_modal_scroll.custom_minimum_size = Vector2(740.0, 410.0)
	mvbox.add_child(_modal_scroll)

	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 18)
	pad.add_theme_constant_override("margin_right", 18)
	pad.add_theme_constant_override("margin_top", 14)
	pad.add_theme_constant_override("margin_bottom", 18)
	_modal_scroll.add_child(pad)

	_modal_content = VBoxContainer.new()
	_modal_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_content.add_theme_constant_override("separation", 12)
	pad.add_child(_modal_content)

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false
	if _back_exit_timer > 0.0:
		_back_exit_timer = maxf(0.0, _back_exit_timer - delta)
	_ui_refresh_timer += delta
	if _ui_refresh_timer >= 0.6:
		_ui_refresh_timer = 0.0
		_refresh_hud_numbers()
		if _current_modal == "workshop" or _current_modal == "orders":
			_render_modal_body()

func _show_toast(msg: String) -> void:
	_toast_label.text = msg
	_toast_panel.visible = true
	_toast_timer = 2.6

func _on_decorate_mode_changed(enabled: bool) -> void:
	_deco_bar.visible = enabled
	_style_button(_nav_deco_btn, COLOR_JADE if enabled else Color("#F3E8D0"), Color.WHITE if enabled else COLOR_INK, 14, 16)
	if enabled:
		_close_modal()
		_rebuild_deco_bar()

func _on_level_up(info: Dictionary) -> void:
	_last_level_up = info
	_open_modal("levelup")

func _open_modal(panel_name: String) -> void:
	GameManager.set_decorate_mode(false)
	_current_modal = panel_name
	_modal_backdrop.visible = true
	_render_modal_body()

func _close_modal() -> void:
	_current_modal = ""
	_confirm_reset_armed = false
	_modal_backdrop.visible = false

func _refresh_all() -> void:
	_refresh_hud_numbers()
	_rebuild_seed_bar()
	if GameManager.decorate_mode:
		_rebuild_deco_bar()
	if _current_modal != "":
		_render_modal_body()

func _refresh_hud_numbers() -> void:
	if GameManager.state == null:
		return
	var st := GameManager.state
	_lv_label.text = "Lv.%d 萝萝山" % st.level
	var prev_xp: int = GameData.LEVEL_XP[st.level - 1]
	var next_xp: int = st.get_xp_for_next_level()
	if next_xp < 0:
		_xp_bar.value = 100.0
		_xp_label.text = "满级"
	else:
		_xp_bar.value = clampf(float(st.xp - prev_xp) / maxf(1.0, float(next_xp - prev_xp)) * 100.0, 0.0, 100.0)
		_xp_label.text = "%d/%d" % [st.xp - prev_xp, next_xp - prev_xp]

	_coins_label.text = "铜钱 %d 文" % st.coins
	var comf: int = st.compute_comfort()
	var bonus_pct: int = roundi(st.get_comfort_bonus_rate() * 100.0)
	_comfort_label.text = "舒适 %d (+%d%%)" % [comf, bonus_pct]
	var wshort: String = String(GameData.WEATHERS.get(st.weather, {}).get("short", "晴"))
	_shichen_label.text = "第%d日 · %s · %s" % [st.day_count, st.get_shichen_label(), wshort]

	var claimable_goals: int = st.get_claimable_goal_count()
	_goals_btn.text = "杂记(%d)" % claimable_goals if claimable_goals > 0 else "杂记"
	_style_button(_goals_btn, COLOR_GOLD if claimable_goals > 0 else COLOR_PAPER, Color("#4D2D0E") if claimable_goals > 0 else COLOR_INK, 20, 15)

	if _set_btn != null:
		if UpdateManager.update_available:
			_set_btn.text = "手记(新)"
			_style_button(_set_btn, COLOR_VERMILION, Color.WHITE, 20, 15)
		else:
			_set_btn.text = "手记"
			_style_button(_set_btn, COLOR_PAPER, COLOR_INK, 20, 15)

	var ready_plots: int = 0
	for p in st.plots:
		if bool(p["unlocked"]) and String(p["crop_id"]) != "" and float(p["progress"]) >= 1.0:
			ready_plots += 1
	_harvest_all_btn.disabled = ready_plots == 0
	_harvest_all_btn.text = "一键收割(%d)" % ready_plots if ready_plots > 0 else "一键收割"

	var ws_ready: int = 0
	for wid in GameData.WORKSHOP_ORDER:
		ws_ready += int(st.workshops[wid]["ready_count"])
	_nav_ws_btn.text = "工坊(%d)" % ws_ready if ws_ready > 0 else "工坊"

	var ord_ready: int = 0
	for ord in st.orders:
		if st.has_items(ord["reqs"]):
			ord_ready += 1
	if not st.guest.is_empty() and st.has_items({st.guest["dish_id"]: int(st.guest["qty"])}):
		ord_ready += 1
	_nav_orders_btn.text = "订单(%d)" % ord_ready if ord_ready > 0 else "订单"

	if _nav_bag_btn != null:
		var alm_new: int = st.get_unclaimed_almanac_count()
		_nav_bag_btn.text = "仓房(%d)" % alm_new if alm_new > 0 else "仓房"

var _tex_cache: Dictionary = {}

func _get_tex(path: String) -> Texture2D:
	if path == "":
		return null
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path)
	return _tex_cache[path]

func _make_thumb(path: String, size_px: float = 58.0, dimmed: bool = false) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(size_px, size_px)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.add_theme_stylebox_override("panel", _make_box_style(Color("#F8EED8"), Color(0.55, 0.42, 0.28, 0.40), 12, 4, 4))
	var tr := TextureRect.new()
	tr.texture = _get_tex(path)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(size_px - 8.0, size_px - 8.0)
	if dimmed:
		tr.modulate = Color(0.35, 0.32, 0.28, 0.55)
	frame.add_child(tr)
	return frame

func _rebuild_seed_bar() -> void:
	for c in _seed_box.get_children():
		c.queue_free()
	var st := GameManager.state
	for cid in GameData.CROP_ORDER:
		var crop: Dictionary = GameData.CROPS[cid]
		var locked: bool = st.level < int(crop["unlock_level"])
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(96.0, 50.0)
		btn.text = "%s\n%s" % [crop["name"], "Lv.%d" % int(crop["unlock_level"]) if locked else "%d文" % int(crop["seed_cost"])]
		btn.icon = _get_tex(String(crop["sprite"]))
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 30)
		var sel := GameManager.selected_seed == cid
		_style_button(btn, Color("#D8EFE4") if sel else Color("#F3E8D0"), COLOR_JADE_DARK if sel else COLOR_INK, 12, 13)
		btn.modulate.a = 0.55 if locked else 1.0
		btn.pressed.connect(func():
			if locked:
				_show_toast("%s 将在桃源 Lv.%d 解锁" % [crop["name"], int(crop["unlock_level"])])
				return
			AudioManager.play("click")
			GameManager.selected_seed = cid
			GameManager.set_decorate_mode(false)
			_rebuild_seed_bar()
		)
		_seed_box.add_child(btn)

func _rebuild_deco_bar() -> void:
	for c in _deco_box.get_children():
		c.queue_free()
	var st := GameManager.state

	var done_btn := Button.new()
	done_btn.text = "完成装扮"
	done_btn.custom_minimum_size = Vector2(94.0, 44.0)
	_style_button(done_btn, COLOR_JADE, Color.WHITE, 12, 15)
	done_btn.pressed.connect(func():
		AudioManager.play("click")
		GameManager.set_decorate_mode(false)
	)
	_deco_box.add_child(done_btn)

	var move_btn := Button.new()
	move_btn.text = "移动(免费)"
	move_btn.custom_minimum_size = Vector2(104.0, 44.0)
	var move_sel := GameManager.selected_deco == "__move__"
	_style_button(move_btn, COLOR_GOLD if move_sel else Color("#FDF2D4"), Color("#4D2D0E"), 12, 14)
	move_btn.pressed.connect(func():
		AudioManager.play("click")
		GameManager.selected_deco = "__move__"
		GameManager.moving_deco_from = Vector2i(-1, -1)
		_rebuild_deco_bar()
		_show_toast("点选已摆放的摆件，再点庭院空位即可免费移动~")
	)
	_deco_box.add_child(move_btn)

	var rem_btn := Button.new()
	rem_btn.text = "收回(返60%)"
	rem_btn.custom_minimum_size = Vector2(108.0, 44.0)
	var rem_sel := GameManager.selected_deco == "__remove__"
	_style_button(rem_btn, COLOR_VERMILION if rem_sel else Color("#FAE5E1"), Color.WHITE if rem_sel else COLOR_VERMILION, 12, 14)
	rem_btn.pressed.connect(func():
		AudioManager.play("click")
		GameManager.selected_deco = "__remove__"
		GameManager.moving_deco_from = Vector2i(-1, -1)
		_rebuild_deco_bar()
	)
	_deco_box.add_child(rem_btn)

	for did in GameData.DECORATION_ORDER:
		var def: Dictionary = GameData.DECORATIONS[did]
		var locked: bool = st.level < int(def["unlock_level"])
		var sel: bool = GameManager.selected_deco == did
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(160.0, 44.0)
		btn.text = "%s (%s)" % [def["name"], "Lv.%d" % int(def["unlock_level"]) if locked else "%d文 +%d" % [int(def["cost"]), int(def["comfort"])]]
		btn.icon = _get_tex(String(def["sprite"]))
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 26)
		_style_button(btn, COLOR_JADE if sel else COLOR_PAPER_SOLID, Color.WHITE if sel else COLOR_INK, 12, 14)
		btn.modulate.a = 0.55 if locked else 1.0
		btn.pressed.connect(func():
			if locked:
				_show_toast("%s 将在 Lv.%d 解锁" % [def["name"], int(def["unlock_level"])])
				return
			AudioManager.play("click")
			GameManager.selected_deco = did
			GameManager.moving_deco_from = Vector2i(-1, -1)
			_rebuild_deco_bar()
		)
		_deco_box.add_child(btn)

func _add_hint(text_val: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _make_box_style(Color("#E3F1E9"), Color(0.24, 0.49, 0.41, 0.35), 12, 14, 10))
	var l := Label.new()
	l.text = text_val
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", COLOR_JADE_DARK)
	p.add_child(l)
	_modal_content.add_child(p)

func _make_item_card(highlight: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg := Color("#F4FBF6") if highlight else Color("#FFFDF7")
	var bd := COLOR_JADE if highlight else COLOR_BORDER
	p.add_theme_stylebox_override("panel", _make_box_style(bg, bd, 14, 14, 12))
	return p

func _format_reqs_text(reqs: Dictionary) -> String:
	var parts: Array[String] = []
	for k in reqs.keys():
		var meta := GameData.get_item_meta(k)
		var have: int = int(GameManager.state.inventory.get(k, 0))
		var need: int = int(reqs[k])
		parts.append("%s %d/%d" % [meta["name"], have, need])
	return "需要：" + "  ·  ".join(parts)

func _render_modal_body() -> void:
	for c in _modal_content.get_children():
		c.queue_free()
	var st := GameManager.state

	if _current_modal == "goals":
		_modal_title.text = "山中杂记 · 每日小愿"
		_add_hint("闲来无事按心愿慢悠悠经营萝萝山，达成后即可领取铜钱与桃源经验并刷新新目标。")
		for g in st.goals:
			var prog: int = int(g["progress"])
			var target: int = int(g["target"])
			var done: bool = prog >= target
			var card := _make_item_card(done)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 12)
			card.add_child(row)
			var left := VBoxContainer.new()
			left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(left)
			var t := Label.new()
			t.text = "%s   （%d / %d）" % [g["title"], prog, target]
			t.add_theme_font_size_override("font_size", 18)
			t.add_theme_color_override("font_color", COLOR_INK)
			left.add_child(t)
			var bar := ProgressBar.new()
			bar.custom_minimum_size = Vector2(0.0, 10.0)
			bar.show_percentage = false
			bar.value = clampf(float(prog) / maxf(1.0, float(target)) * 100.0, 0.0, 100.0)
			left.add_child(bar)
			var rew := Label.new()
			rew.text = "奖励：铜钱 %d 文 · 经验 %d" % [int(g["reward_coins"]), int(g["reward_xp"])]
			rew.add_theme_font_size_override("font_size", 14)
			rew.add_theme_color_override("font_color", COLOR_MUTED)
			left.add_child(rew)
			var gid: String = g["id"]
			var btn := Button.new()
			btn.text = "领取赏银" if done else "进行中"
			btn.custom_minimum_size = Vector2(114.0, 46.0)
			btn.disabled = not done
			_style_button(btn, COLOR_GOLD if done else COLOR_PAPER_HEAD, Color("#4D2D0E") if done else COLOR_MUTED, 12, 15)
			btn.pressed.connect(func(): GameManager.do_claim_goal(gid))
			row.add_child(btn)
			_modal_content.add_child(card)

	elif _current_modal == "workshop":
		_modal_title.text = "山间工坊"
		_add_hint("将收获的农作物送入工坊细作，每个工坊可排 3 份工单，离线时也会继续加工。")
		for wid in GameData.WORKSHOP_ORDER:
			var def: Dictionary = GameData.WORKSHOPS[wid]
			var ws: Dictionary = st.workshops[wid]
			var card := _make_item_card(int(ws["ready_count"]) > 0)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 12)
			card.add_child(row)
			row.add_child(_make_thumb(String(def["product_sprite"]), 60.0, not bool(ws["unlocked"])))

			var left := VBoxContainer.new()
			left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(left)
			var title := Label.new()
			title.text = "%s  →  %s（%d秒）" % [def["name"], def["product_name"], int(def["duration"])]
			title.add_theme_font_size_override("font_size", 18)
			title.add_theme_color_override("font_color", COLOR_INK)
			left.add_child(title)

			var sub := Label.new()
			sub.add_theme_font_size_override("font_size", 14)
			sub.add_theme_color_override("font_color", COLOR_MUTED)
			if not bool(ws["unlocked"]):
				sub.text = "%s · 需 Lv.%d，修建花费 %d 文" % [def["desc"], int(def["unlock_level"]), int(def["unlock_cost"])]
				left.add_child(sub)
				var ubtn := Button.new()
				ubtn.text = "修建(%d文)" % int(def["unlock_cost"])
				ubtn.custom_minimum_size = Vector2(124.0, 44.0)
				ubtn.disabled = st.level < int(def["unlock_level"]) or st.coins < int(def["unlock_cost"])
				_style_button(ubtn, COLOR_GOLD, Color("#4D2D0E"), 12, 15)
				ubtn.pressed.connect(func(): GameManager.do_unlock_workshop(wid))
				row.add_child(ubtn)
			else:
				var q: Array = ws["queue"]
				var status := "空闲中"
				if q.size() > 0:
					var rem := maxi(0, ceili(float(q[0]["duration"]) - float(q[0]["elapsed"])))
					status = "加工中：剩 %d秒（队列 %d/3）" % [rem, q.size()]
				sub.text = "%s  |  %s" % [status, _format_reqs_text(def["inputs"])]
				left.add_child(sub)

				if int(ws["ready_count"]) > 0:
					var cbtn := Button.new()
					cbtn.text = "收取 x%d" % int(ws["ready_count"])
					cbtn.custom_minimum_size = Vector2(106.0, 44.0)
					_style_button(cbtn, COLOR_GOLD, Color("#4D2D0E"), 12, 15)
					cbtn.pressed.connect(func(): GameManager.do_collect_workshop(wid))
					row.add_child(cbtn)

				var sbtn := Button.new()
				sbtn.text = "加工"
				sbtn.custom_minimum_size = Vector2(78.0, 44.0)
				sbtn.disabled = q.size() >= GameData.WORKSHOP_MAX_QUEUE or not st.has_items(def["inputs"])
				_style_button(sbtn, COLOR_JADE, Color.WHITE, 12, 15)
				sbtn.pressed.connect(func(): GameManager.do_start_workshop(wid))
				row.add_child(sbtn)

				var fbtn := Button.new()
				fbtn.text = "排满"
				fbtn.custom_minimum_size = Vector2(72.0, 44.0)
				fbtn.disabled = q.size() >= GameData.WORKSHOP_MAX_QUEUE or not st.has_items(def["inputs"])
				_style_button(fbtn, COLOR_PAPER_HEAD, COLOR_INK, 12, 15)
				fbtn.pressed.connect(func(): GameManager.do_fill_workshop(wid))
				row.add_child(fbtn)

			_modal_content.add_child(card)

	elif _current_modal == "kitchen":
		_modal_title.text = "农家灶台 · 十二道风味"
		_add_hint("柴火生烟，现炒现出锅！热菜可用来交付蒲公英订单或招待山门来访食客（掌勺萝在场时有 18% 概率多出 1 份）。")
		var guest_dish: String = String(st.guest.get("dish_id", ""))
		for rid in GameData.RECIPE_ORDER:
			var r: Dictionary = GameData.RECIPES[rid]
			var locked: bool = st.level < int(r["unlock_level"])
			var wanted: bool = guest_dish == rid
			var card := _make_item_card(wanted and not locked)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 12)
			card.add_child(row)
			row.add_child(_make_thumb(String(r["sprite"]), 68.0, locked))

			var left := VBoxContainer.new()
			left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(left)
			var title := Label.new()
			title.text = "%s%s  （已有 %d 份 · +%d经验）" % [r["name"], "  [食客想吃]" if wanted else "", int(st.inventory.get(rid, 0)), int(r["xp"])]
			title.add_theme_font_size_override("font_size", 18)
			title.add_theme_color_override("font_color", COLOR_INK)
			left.add_child(title)

			var sub := Label.new()
			sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			sub.text = "%s  |  %s" % [r["desc"], _format_reqs_text(r["inputs"])]
			sub.add_theme_font_size_override("font_size", 14)
			sub.add_theme_color_override("font_color", COLOR_MUTED)
			left.add_child(sub)

			var btn := Button.new()
			btn.text = "Lv.%d解锁" % int(r["unlock_level"]) if locked else "生火下厨"
			btn.custom_minimum_size = Vector2(114.0, 46.0)
			btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			btn.disabled = locked or not st.has_items(r["inputs"])
			_style_button(btn, COLOR_JADE, Color.WHITE, 12, 15)
			btn.pressed.connect(func(): GameManager.do_cook(rid))
			row.add_child(btn)
			_modal_content.add_child(card)

	elif _current_modal == "orders":
		_modal_title.text = "蒲公英订单与来访食客"
		var bpct: int = roundi(st.get_comfort_bonus_rate() * 100.0)
		_add_hint("当前庭院舒适度带来 +%d%% 订单铜钱加成，装扮庭院可进一步提升收益。" % bpct)

		if not st.guest.is_empty():
			var g := st.guest
			var dish: Dictionary = GameData.RECIPES[g["dish_id"]]
			var greq := {g["dish_id"]: int(g["qty"])}
			var can_serve_g := st.has_items(greq)
			var bonus_g: float = st.get_comfort_bonus_rate() + (0.10 if st.has_radish("chanzui") else 0.0)
			var payout: int = roundi(float(g["reward_coins"]) * (1.0 + bonus_g))
			var gcard := _make_item_card(true)
			var grow := HBoxContainer.new()
			grow.add_theme_constant_override("separation", 10)
			gcard.add_child(grow)
			grow.add_child(_make_thumb(String(dish["sprite"]), 64.0, false))
			var gleft := VBoxContainer.new()
			gleft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			gleft.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			grow.add_child(gleft)
			var gt := Label.new()
			gt.text = "山门食客 · %s（%s）· 停留 %d秒" % [g["villager_name"], g["villager_role"], maxi(1, ceili(float(g["remaining_time"])))]
			gt.add_theme_font_size_override("font_size", 18)
			gt.add_theme_color_override("font_color", COLOR_VERMILION)
			gleft.add_child(gt)
			var gs := Label.new()
			gs.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			gs.text = "想品尝 %s  |  %s  |  赏金 %d文 · %d经验" % [dish["name"], _format_reqs_text(greq), payout, int(g["reward_xp"])]
			gs.add_theme_font_size_override("font_size", 14)
			gs.add_theme_color_override("font_color", COLOR_INK)
			gleft.add_child(gs)
			if not can_serve_g:
				var cook_jump := Button.new()
				cook_jump.text = "去下厨"
				cook_jump.custom_minimum_size = Vector2(82.0, 44.0)
				cook_jump.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				_style_button(cook_jump, COLOR_PAPER_SOLID, COLOR_JADE_DARK, 12, 15)
				cook_jump.pressed.connect(func(): AudioManager.play("click"); _open_modal("kitchen"))
				grow.add_child(cook_jump)
			var gbtn := Button.new()
			gbtn.text = "端菜招待"
			gbtn.custom_minimum_size = Vector2(106.0, 44.0)
			gbtn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			gbtn.disabled = not can_serve_g
			_style_button(gbtn, COLOR_GOLD, Color("#4D2D0E"), 12, 15)
			gbtn.pressed.connect(func(): GameManager.do_serve_guest())
			grow.add_child(gbtn)
			_modal_content.add_child(gcard)
		else:
			_add_hint("山门清静，下一位食客正在上山途中（约 %d 秒后到达）…" % maxi(1, ceili(st.guest_cooldown)))

		for ord in st.orders:
			var can_do := st.has_items(ord["reqs"])
			var needs_missing_dish := false
			for rk in ord["reqs"].keys():
				if GameData.RECIPES.has(rk) and int(st.inventory.get(rk, 0)) < int(ord["reqs"][rk]):
					needs_missing_dish = true
			var payout: int = roundi(float(ord["reward_coins"]) * (1.0 + st.get_comfort_bonus_rate()))
			var xp_show: int = roundi(float(ord["reward_xp"]) * (1.20 if st.has_radish("banyun") else 1.0))
			var card := _make_item_card(can_do)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			card.add_child(row)
			var thumbs_box := HBoxContainer.new()
			thumbs_box.add_theme_constant_override("separation", 4)
			for req_k in ord["reqs"].keys():
				var rmeta := GameData.get_item_meta(req_k)
				if String(rmeta.get("sprite", "")) != "":
					thumbs_box.add_child(_make_thumb(String(rmeta["sprite"]), 44.0, false))
			row.add_child(thumbs_box)
			var left := VBoxContainer.new()
			left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(left)
			var t := Label.new()
			t.text = "%s（%s） · 赏金 %d文 · %d经验" % [ord["villager_name"], ord["villager_role"], payout, xp_show]
			t.add_theme_font_size_override("font_size", 17)
			t.add_theme_color_override("font_color", COLOR_INK)
			left.add_child(t)
			var s := Label.new()
			s.text = _format_reqs_text(ord["reqs"])
			s.add_theme_font_size_override("font_size", 14)
			s.add_theme_color_override("font_color", COLOR_MUTED)
			left.add_child(s)

			if needs_missing_dish and not can_do:
				var qcook := Button.new()
				qcook.text = "去下厨"
				qcook.custom_minimum_size = Vector2(78.0, 44.0)
				qcook.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				_style_button(qcook, COLOR_PAPER_SOLID, COLOR_JADE_DARK, 12, 14)
				qcook.pressed.connect(func(): AudioManager.play("click"); _open_modal("kitchen"))
				row.add_child(qcook)

			var oid: String = ord["id"]
			var rbtn := Button.new()
			rbtn.text = "换单"
			rbtn.custom_minimum_size = Vector2(68.0, 44.0)
			rbtn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_style_button(rbtn, COLOR_PAPER_SOLID, COLOR_INK, 12, 15)
			rbtn.pressed.connect(func(): GameManager.do_refresh_order(oid))
			row.add_child(rbtn)

			var fbtn := Button.new()
			fbtn.text = "交付"
			fbtn.custom_minimum_size = Vector2(82.0, 44.0)
			fbtn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			fbtn.disabled = not can_do
			_style_button(fbtn, COLOR_JADE, Color.WHITE, 12, 15)
			fbtn.pressed.connect(func(): GameManager.do_fulfill_order(oid))
			row.add_child(fbtn)
			_modal_content.add_child(card)

	elif _current_modal == "bag":
		_modal_title.text = "仓房 · 图鉴 · 小萝卜人"
		var alm_entries := GameData.get_all_almanac_entries()
		var alm_found: int = st.get_almanac_discovered_count()
		var alm_new: int = st.get_unclaimed_almanac_count()
		var tabs := HBoxContainer.new()
		tabs.add_theme_constant_override("separation", 8)
		var t1 := Button.new()
		t1.text = "仓房物资"
		t1.custom_minimum_size = Vector2(114.0, 42.0)
		_style_button(t1, COLOR_JADE if _bag_tab == "warehouse" else COLOR_PAPER_HEAD, Color.WHITE if _bag_tab == "warehouse" else COLOR_INK, 18, 15)
		t1.pressed.connect(func(): _bag_tab = "warehouse"; _render_modal_body())
		tabs.add_child(t1)
		var t_alm := Button.new()
		t_alm.text = "桃源图鉴(%d/%d)%s" % [alm_found, alm_entries.size(), "!" if alm_new > 0 else ""]
		t_alm.custom_minimum_size = Vector2(168.0, 42.0)
		_style_button(t_alm, COLOR_JADE if _bag_tab == "almanac" else (COLOR_GOLD if alm_new > 0 else COLOR_PAPER_HEAD), Color.WHITE if _bag_tab == "almanac" else COLOR_INK, 18, 15)
		t_alm.pressed.connect(func(): _bag_tab = "almanac"; _render_modal_body())
		tabs.add_child(t_alm)
		var t2 := Button.new()
		t2.text = "萝萝名册 (%d/%d)" % [st.get_unlocked_radishes().size(), GameData.RADISHES.size()]
		t2.custom_minimum_size = Vector2(154.0, 42.0)
		_style_button(t2, COLOR_JADE if _bag_tab == "radishes" else COLOR_PAPER_HEAD, Color.WHITE if _bag_tab == "radishes" else COLOR_INK, 18, 15)
		t2.pressed.connect(func(): _bag_tab = "radishes"; _render_modal_body())
		tabs.add_child(t2)
		_modal_content.add_child(tabs)

		if _bag_tab == "warehouse":
			var keys := st.inventory.keys()
			if keys.is_empty():
				_add_hint("仓房空空如也，快去梯田收割作物吧~")
			else:
				for item_id in keys:
					var count: int = int(st.inventory[item_id])
					if count <= 0:
						continue
					var meta := GameData.get_item_meta(item_id)
					var card := _make_item_card()
					var row := HBoxContainer.new()
					row.add_theme_constant_override("separation", 10)
					card.add_child(row)
					if String(meta.get("sprite", "")) != "":
						row.add_child(_make_thumb(String(meta["sprite"]), 50.0, false))
					var lbl := Label.new()
					lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
					lbl.text = "%s  ×%d   （市价 %d 文/份）" % [meta["name"], count, int(meta["sell_price"])]
					lbl.add_theme_font_size_override("font_size", 17)
					lbl.add_theme_color_override("font_color", COLOR_INK)
					row.add_child(lbl)
					var b1 := Button.new()
					b1.text = "卖1份"
					b1.custom_minimum_size = Vector2(82.0, 42.0)
					b1.size_flags_vertical = Control.SIZE_SHRINK_CENTER
					_style_button(b1, COLOR_PAPER_SOLID, COLOR_INK, 12, 14)
					b1.pressed.connect(func(): GameManager.do_sell_item(item_id, 1))
					row.add_child(b1)
					if count > 1:
						var ba := Button.new()
						ba.text = "全卖(%d文)" % (int(meta["sell_price"]) * count)
						ba.custom_minimum_size = Vector2(118.0, 42.0)
						ba.size_flags_vertical = Control.SIZE_SHRINK_CENTER
						_style_button(ba, COLOR_GOLD, Color("#4D2D0E"), 12, 14)
						ba.pressed.connect(func(): GameManager.do_sell_item(item_id, count))
						row.add_child(ba)
					_modal_content.add_child(card)
		elif _bag_tab == "almanac":
			_add_hint("收录萝萝山全部 38 项手绘风物（10种作物 · 4种工坊 · 12道佳肴 · 6件庭院 · 6位小萝卜人）。每解锁新图鉴可领取首发现赏金 +20文、+10经验！")
			for entry in alm_entries:
				var ekey: String = entry["key"]
				var found: bool = st.discovered.has(ekey)
				var claimed: bool = st.claimed_almanac.has(ekey)
				var claimable: bool = found and not claimed
				var card := _make_item_card(claimable)
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 12)
				card.add_child(row)
				row.add_child(_make_thumb(String(entry["sprite"]), 56.0, not found))
				var left := VBoxContainer.new()
				left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				row.add_child(left)
				var t := Label.new()
				t.text = "[%s] %s" % [entry["category"], entry["name"] if found else "？？？"]
				t.add_theme_font_size_override("font_size", 17)
				t.add_theme_color_override("font_color", COLOR_INK if found else COLOR_MUTED)
				left.add_child(t)
				var d := Label.new()
				d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				d.text = entry["desc"] if found else "尚未发现，继续种田、下厨与装扮即可点亮图鉴"
				d.add_theme_font_size_override("font_size", 14)
				d.add_theme_color_override("font_color", COLOR_MUTED)
				left.add_child(d)
				if claimable:
					var cbtn := Button.new()
					cbtn.text = "领 +20文"
					cbtn.custom_minimum_size = Vector2(98.0, 42.0)
					cbtn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
					_style_button(cbtn, COLOR_GOLD, Color("#4D2D0E"), 12, 14)
					cbtn.pressed.connect(func(): GameManager.do_claim_almanac(ekey))
					row.add_child(cbtn)
				elif found:
					var done_lbl := Label.new()
					done_lbl.text = "已收录"
					done_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
					done_lbl.add_theme_font_size_override("font_size", 14)
					done_lbl.add_theme_color_override("font_color", COLOR_JADE)
					row.add_child(done_lbl)
				_modal_content.add_child(card)
		else:
			_add_hint("每位小萝卜人安居萝萝山后都会自动提供专属被动加成！点按它们可以逗趣互动、涨好感并掉落铜钱。")
			for r in GameData.RADISHES:
				var rid: String = r["id"]
				var unlocked := st.radish_state.has(rid)
				var card := _make_item_card(unlocked)
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 12)
				card.add_child(row)
				row.add_child(_make_thumb(String(r["sprite"]), 58.0, not unlocked))
				var left := VBoxContainer.new()
				left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				row.add_child(left)
				var t := Label.new()
				t.text = "%s · %s   [被动：%s]" % [r["name"], r["title"], r["perk"]]
				t.add_theme_font_size_override("font_size", 16)
				t.add_theme_color_override("font_color", COLOR_INK if unlocked else COLOR_MUTED)
				left.add_child(t)
				var s := Label.new()
				s.add_theme_font_size_override("font_size", 14)
				s.add_theme_color_override("font_color", COLOR_MUTED)
				if unlocked:
					var rs: Dictionary = st.radish_state[rid]
					s.text = "好感 %d  |  「%s」" % [int(rs.get("affection", 1)), r["lines"][0]]
					left.add_child(s)
					var pbtn := Button.new()
					pbtn.text = "摸摸头"
					pbtn.custom_minimum_size = Vector2(96.0, 42.0)
					pbtn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
					_style_button(pbtn, COLOR_JADE, Color.WHITE, 12, 15)
					pbtn.pressed.connect(func(): GameManager.tap_radish(rid))
					row.add_child(pbtn)
				else:
					s.text = "桃源 Lv.%d 或 舒适度 %d 时来到萝萝山" % [int(r["unlock_level"]), int(r["unlock_comfort"])]
					left.add_child(s)
				_modal_content.add_child(card)

	elif _current_modal == "settings":
		_modal_title.text = "桃源手记 · 更新与存档"
		_add_hint("• 梯田耕种：单指滑过梯田连片播种/浇水/收割；山间细雨与耕田萝都会自动帮你浇水。\n• 视角操控：单指空地拖动平移，双指捏合缩放。\n• 离线优先：无网也能畅玩；有网时可在此一键检查并覆盖更新，不丢进度。")

		# In-App Updater Card
		var up_card := _make_item_card(UpdateManager.update_available)
		var up_row := HBoxContainer.new()
		up_row.add_theme_constant_override("separation", 10)
		up_card.add_child(up_row)
		var up_left := VBoxContainer.new()
		up_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		up_row.add_child(up_left)
		var up_title := Label.new()
		up_title.text = "应用版本：v%s（构建 #%d）" % [GameData.APP_VERSION_NAME, GameData.APP_VERSION_CODE]
		up_title.add_theme_font_size_override("font_size", 17)
		up_title.add_theme_color_override("font_color", COLOR_INK)
		up_left.add_child(up_title)
		var up_sub := Label.new()
		up_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		up_sub.add_theme_font_size_override("font_size", 14)
		up_sub.add_theme_color_override("font_color", COLOR_VERMILION if UpdateManager.update_available else COLOR_MUTED)
		if UpdateManager.status == "checking":
			up_sub.text = "正在检查 GitHub Release 最新版本…"
		elif UpdateManager.update_available:
			up_sub.text = "发现新版本 v%s！%s" % [UpdateManager.latest_version_name, UpdateManager.latest_notes]
		elif UpdateManager.status == "up_to_date":
			up_sub.text = "当前已是最新正式版，安心种田吧~"
		elif UpdateManager.status == "offline":
			up_sub.text = UpdateManager.last_error
		else:
			up_sub.text = "点击右侧「检查更新」可获取最新安卓安装包（离线不影响游玩）。"
		up_left.add_child(up_sub)

		var chk_btn := Button.new()
		chk_btn.text = "检查中…" if UpdateManager.status == "checking" else "检查更新"
		chk_btn.custom_minimum_size = Vector2(104.0, 44.0)
		chk_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chk_btn.disabled = UpdateManager.status == "checking"
		_style_button(chk_btn, COLOR_PAPER_SOLID, COLOR_INK, 12, 15)
		chk_btn.pressed.connect(func(): AudioManager.play("click"); UpdateManager.check_for_updates(true))
		up_row.add_child(chk_btn)

		if UpdateManager.update_available:
			var dl_btn := Button.new()
			dl_btn.text = "下载 v%s" % UpdateManager.latest_version_name
			dl_btn.custom_minimum_size = Vector2(118.0, 44.0)
			dl_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_style_button(dl_btn, COLOR_GOLD, Color("#4D2D0E"), 12, 15)
			dl_btn.pressed.connect(func(): AudioManager.play("click"); UpdateManager.open_download())
			up_row.add_child(dl_btn)
		_modal_content.add_child(up_card)

		# Stats card
		var stat_card := _make_item_card()
		var slbl := Label.new()
		slbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		slbl.text = "山中岁时记：收获 %d 份作物 · 烹制 %d 道菜肴 · 完成 %d 份订单 · 招待 %d 位食客 · 达成 %d 项杂记 · 点亮 %d/%d 图鉴" % [
			int(st.stats.get("harvested", 0)), int(st.stats.get("cooked", 0)),
			int(st.stats.get("orders_completed", 0)), int(st.stats.get("guests_served", 0)),
			int(st.stats.get("goals_claimed", 0)), st.get_almanac_discovered_count(), GameData.get_all_almanac_entries().size()
		]
		slbl.add_theme_font_size_override("font_size", 15)
		slbl.add_theme_color_override("font_color", COLOR_INK)
		stat_card.add_child(slbl)
		_modal_content.add_child(stat_card)

		# Portable Save Code Backup/Restore row
		var backup_row := HBoxContainer.new()
		backup_row.add_theme_constant_override("separation", 10)
		var copy_code_btn := Button.new()
		copy_code_btn.text = "复制存档码(备份)"
		copy_code_btn.custom_minimum_size = Vector2(162.0, 44.0)
		_style_button(copy_code_btn, COLOR_PAPER_HEAD, COLOR_INK, 12, 15)
		copy_code_btn.pressed.connect(func(): GameManager.copy_save_code_to_clipboard())
		backup_row.add_child(copy_code_btn)

		var paste_code_btn := Button.new()
		paste_code_btn.text = "从剪贴板恢复存档"
		paste_code_btn.custom_minimum_size = Vector2(168.0, 44.0)
		_style_button(paste_code_btn, COLOR_PAPER_SOLID, COLOR_JADE_DARK, 12, 15)
		paste_code_btn.pressed.connect(func():
			if GameManager.import_save_code_from_clipboard():
				_close_modal()
		)
		backup_row.add_child(paste_code_btn)
		_modal_content.add_child(backup_row)

		# Settings & Reset row
		var act := HBoxContainer.new()
		act.add_theme_constant_override("separation", 10)

		var hap_btn := Button.new()
		hap_btn.text = "触觉震动：开" if AudioManager.haptics_enabled else "触觉震动：关"
		hap_btn.custom_minimum_size = Vector2(142.0, 44.0)
		_style_button(hap_btn, COLOR_PAPER_HEAD, COLOR_INK, 12, 15)
		hap_btn.pressed.connect(func():
			AudioManager.haptics_enabled = not AudioManager.haptics_enabled
			AudioManager.play("click")
			_render_modal_body()
		)
		act.add_child(hap_btn)

		var save_btn := Button.new()
		save_btn.text = "立即保存存档"
		save_btn.custom_minimum_size = Vector2(138.0, 44.0)
		_style_button(save_btn, COLOR_JADE, Color.WHITE, 12, 15)
		save_btn.pressed.connect(func(): GameManager.save_game(); AudioManager.play("click"); _show_toast("桃源进度已安全双备份保存！"))
		act.add_child(save_btn)

		if not _confirm_reset_armed:
			var reset_btn := Button.new()
			reset_btn.text = "重开新存档"
			reset_btn.custom_minimum_size = Vector2(126.0, 44.0)
			_style_button(reset_btn, Color("#FAE5E1"), COLOR_VERMILION, 12, 15)
			reset_btn.pressed.connect(func():
				AudioManager.play("click")
				_confirm_reset_armed = true
				_render_modal_body()
			)
			act.add_child(reset_btn)
		else:
			var ok_reset := Button.new()
			ok_reset.text = "确认清空并重开"
			ok_reset.custom_minimum_size = Vector2(150.0, 44.0)
			_style_button(ok_reset, COLOR_VERMILION, Color.WHITE, 12, 15)
			ok_reset.pressed.connect(func():
				GameManager.reset_game()
				_close_modal()
			)
			act.add_child(ok_reset)
			var cancel_reset := Button.new()
			cancel_reset.text = "取消"
			cancel_reset.custom_minimum_size = Vector2(72.0, 44.0)
			_style_button(cancel_reset, COLOR_PAPER_SOLID, COLOR_INK, 12, 15)
			cancel_reset.pressed.connect(func():
				_confirm_reset_armed = false
				_render_modal_body()
			)
			act.add_child(cancel_reset)
		_modal_content.add_child(act)

	elif _current_modal == "levelup" and not _last_level_up.is_empty():
		var lv: int = int(_last_level_up["level"])
		_modal_title.text = "桃源晋升 · Lv.%d" % lv
		_add_hint("恭喜！你的萝萝山生机盎然，升至 Lv.%d，获赠山民贺礼 %d 文铜钱！" % [lv, int(_last_level_up["coin_gift"])])
		var unlocks: Array[String] = []
		for cid in GameData.CROP_ORDER:
			if int(GameData.CROPS[cid]["unlock_level"]) == lv:
				unlocks.append("新作物：" + GameData.CROPS[cid]["name"])
		for wid in GameData.WORKSHOP_ORDER:
			if int(GameData.WORKSHOPS[wid]["unlock_level"]) == lv:
				unlocks.append("新工坊：" + GameData.WORKSHOPS[wid]["name"])
		for rid in GameData.RECIPE_ORDER:
			if int(GameData.RECIPES[rid]["unlock_level"]) == lv:
				unlocks.append("新食谱：" + GameData.RECIPES[rid]["name"])
		for did in GameData.DECORATION_ORDER:
			if int(GameData.DECORATIONS[did]["unlock_level"]) == lv:
				unlocks.append("新摆件：" + GameData.DECORATIONS[did]["name"])
		if not unlocks.is_empty():
			var ucard := _make_item_card(true)
			var ul := Label.new()
			ul.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ul.text = "本级新解锁：\n" + "  ·  ".join(unlocks)
			ul.add_theme_font_size_override("font_size", 16)
			ul.add_theme_color_override("font_color", COLOR_JADE_DARK)
			ucard.add_child(ul)
			_modal_content.add_child(ucard)
		var ok_btn := Button.new()
		ok_btn.text = "收下贺礼"
		ok_btn.custom_minimum_size = Vector2(140.0, 48.0)
		_style_button(ok_btn, COLOR_GOLD, Color("#4D2D0E"), 14, 17)
		ok_btn.pressed.connect(_close_modal)
		_modal_content.add_child(ok_btn)

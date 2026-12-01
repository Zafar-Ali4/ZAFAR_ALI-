class_name GameScreen
extends AppScreen
## صفحه‌ی مسابقه: دنیا + HUD + پدال‌های چندلمسی

var race: Race
var view: RaceView
var running := false
var paused := false
var last := [0, 1, 0]
var msg: Label
var s_time: Label
var s_react: Label
var s_60: Label
var tcs_btn: Button
var msg_until := 0.0
var overlay: Control = null
var pedals := {}      # نام → Button
var touches := {}     # شناسه‌ی لمس → نام پدال
var held := {"gas": false, "shift": false, "nitro": false}

func _init(a = null) -> void:
	super(a)
	view = RaceView.new()
	add_child(view)
	var ex := UI.button(G.T("game.exit"), "dark", 13)
	UI.place(ex, 0.01, 0.01, 0.1, 0.09)
	ex.pressed.connect(exit_race)
	add_child(ex)
	var ps := UI.button(G.T("game.pause"), "dark", 13)
	UI.place(ps, 0.12, 0.01, 0.1, 0.09)
	ps.pressed.connect(toggle_pause)
	add_child(ps)
	tcs_btn = UI.button("", "dark", 13)
	UI.place(tcs_btn, 0.23, 0.01, 0.16, 0.09)
	tcs_btn.pressed.connect(func():
		app.toggle_tcs()
		_update_tcs())
	add_child(tcs_btn)
	s_time = UI.label("", 15)
	UI.place(s_time, 0.78, 0.01, 0.21, 0.07)
	add_child(s_time)
	s_react = UI.label("", 15)
	UI.place(s_react, 0.58, 0.01, 0.2, 0.07)
	add_child(s_react)
	s_60 = UI.label("", 15)
	UI.place(s_60, 0.4, 0.01, 0.18, 0.07)
	add_child(s_60)
	msg = UI.label("", 26, Color("#fde047"))
	UI.place(msg, 0.2, 0.2, 0.6, 0.1)
	add_child(msg)
	pedals["nitro"] = _pedal("game.nitro", "cyan", 0.02, 0.3, 0.16, 0.2)
	pedals["shift"] = _pedal("game.shift", "orange", 0.02, 0.06, 0.16, 0.2)
	pedals["gas"] = _pedal("game.gas", "green", 0.76, 0.56, 0.22, 0.4)

func _pedal(key: String, kind: String, fx: float, fy: float, fw: float, fh: float) -> Button:
	var b := UI.button(G.T(key), kind, 20)
	UI.place(b, fx, fy, fw, fh)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE   # لمس‌ها را خودمان مدیریت می‌کنیم (چندلمسی)
	add_child(b)
	return b

func _update_tcs() -> void:
	tcs_btn.text = G.T("game.tcs", {"state": G.T("on") if G.profile.prefs.get("tcs", true) else G.T("off")})

# ---------- ورودی چندلمسی ----------
func _pedal_at(pos: Vector2) -> String:
	for k in pedals:
		if pedals[k].get_global_rect().grow(8.0).has_point(pos):
			return k
	return ""

func _input(event: InputEvent) -> void:
	if not running or paused or not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			var k := _pedal_at(event.position)
			if k != "":
				touches[event.index] = k
		else:
			touches.erase(event.index)
		_recalc()
	elif event is InputEventScreenDrag:
		var k2 := _pedal_at(event.position)
		if k2 != "":
			touches[event.index] = k2
		else:
			touches.erase(event.index)
		_recalc()

func _recalc() -> void:
	for k in held:
		held[k] = false
	for idx in touches:
		held[touches[idx]] = true
	for k in pedals:
		pedals[k].modulate = Color(0.7, 0.7, 0.7, 1) if held[k] else Color.WHITE

func _unhandled_key_input(event: InputEvent) -> void:
	# امتحان روی کامپیوتر: Space = گاز ، Shift/E = دنده ، N = نیترو
	if event is InputEventKey and not event.echo:
		var down: bool = event.pressed
		match event.keycode:
			KEY_SPACE:
				held.gas = down
			KEY_E, KEY_SHIFT:
				held.shift = down
			KEY_N:
				held.nitro = down

# ---------- شروع / پایان ----------
func start(dist: int, diff: int, scene: int) -> void:
	_close_overlay()
	paused = false
	touches.clear()
	_recalc()
	race = Race.new(dist, diff, scene)
	last = [dist, diff, scene]
	view.set_race(race, scene)
	G.audio.set_car(race.player.key)
	G.audio.set_bot_car(race.bot.key)
	_update_tcs()
	s_time.text = G.T("game.time") + " " + Calc.fa2(0.0)
	s_react.text = G.T("game.react") + " --"
	s_60.text = G.T("game.sixty") + " --"
	msg.text = ""
	race.pop_events()
	race.emit("msg", G.T("game.hintStart"), false, 3200)
	running = true

func stop_loop() -> void:
	running = false
	G.audio.silence()

func on_hide() -> void:
	stop_loop()

func exit_race() -> void:
	stop_loop()
	app.go("setup")

func toggle_pause() -> void:
	if race == null or race.phase == "result":
		return
	paused = not paused
	if paused:
		G.audio.silence()
		_show_overlay(G.T("game.paused"), G.T("game.pausedText"), ["game.resume"])
	else:
		_close_overlay()

# ---------- حلقه ----------
func _process(dt: float) -> void:
	if not running or race == null or paused:
		return
	var t0 := Time.get_ticks_usec()
	race.in_gas = held.gas
	race.in_shift = held.shift
	race.in_nitro = held.nitro
	race.update(dt)
	_handle(race.pop_events())
	var p := race.player
	var b := race.bot
	if race.phase != "result":
		G.audio.engine(p.rpm, p.thr, p.limiter)
		G.audio.engine_bot(b.rpm, b.thr, b.limiter, absf(b.dist - p.dist))
		G.audio.nitro_loop(p.fl > 0.3 and p.v > 1.5, p.fl)
	view.update(minf(dt, 0.05))
	if race.phase == "racing":
		s_time.text = G.T("game.time") + " " + Calc.fa2(race.elapsed if p.fin_t == null else float(p.fin_t) / 1000.0)
		if race.react_p != null:
			s_react.text = G.T("game.react") + " " + Calc.fa2(float(race.react_p))
		if p.t60 != null:
			s_60.text = G.T("game.sixty") + " " + Calc.fa2(float(p.t60) / 1000.0)
	if msg_until > 0.0 and Time.get_ticks_msec() > msg_until:
		msg.text = ""
		msg_until = 0.0
	view.perf(float(Time.get_ticks_usec() - t0) / 1000000.0)

func _handle(evs: Array) -> void:
	for e in evs:
		match e[0]:
			"msg":
				msg.text = e[1]
				msg.add_theme_color_override("font_color", Color("#fb7185") if e[2] else Color("#fde047"))
				msg_until = Time.get_ticks_msec() + float(e[3])
			"sfx":
				G.audio.sfx(e[1])
			"pop":
				G.audio.pop(e[1])
			"popBot":
				G.audio.pop_bot()
			"nitroKick":
				G.audio.nitro_kick()
			"silence":
				G.audio.silence()
			"result":
				var r = e[1]
				call_deferred("_show_result", r)

func _show_result(res: Dictionary) -> void:
	var title: String = G.T("result.blown") if res.blown else (G.T("result.win") if res.win else G.T("result.lose"))
	var lines := []
	lines.append(G.T("result.yourTime") + " " + _tm(res.player))
	lines.append(G.T("result.botTime") + " " + _tm(res.bot))
	if res.react != null:
		lines.append(G.T("result.react") + " " + Calc.fa2(float(res.react)) + " " + G.T("unit.sec"))
	if res.t60 != null:
		lines.append(G.T("result.sixty") + " " + Calc.fa2(float(res.t60) / 1000.0) + " " + G.T("unit.sec"))
	if res.new_best:
		lines.append(G.T("result.newBest"))
	lines.append(G.T("result.prize") + " " + Calc.fa_num(int(res.prize)))
	_show_overlay(title, "\n".join(lines), ["game.retry", "game.toSetup", "game.toMenu"])
	app.refresh_bank()

func _tm(x: Array) -> String:
	if x[0] == null:
		return "--"
	return Calc.fa2(float(x[0]) / 1000.0) + (" *" if x[1] else "") + " " + G.T("unit.sec")

# ---------- پنجره‌ی روی بازی ----------
func _show_overlay(title: String, text: String, buttons: Array) -> void:
	_close_overlay()
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.14, 0.94)
	sb.set_corner_radius_all(16)
	pc.add_theme_stylebox_override("panel", sb)
	UI.place(pc, 0.25, 0.12, 0.5, 0.76)
	var v := UI.vbox(8)
	pc.add_child(UI.margin(v, 14))
	v.add_child(UI.stretch(UI.label(title, 28), 0.2))
	v.add_child(UI.stretch(UI.label(text, 17, Color("#c4d1e3")), 0.45))
	for bk in buttons:
		var kinds := {"game.resume": "green", "game.retry": "blue", "game.toSetup": "purple", "game.toMenu": "dark"}
		var b := UI.button(G.T(bk), kinds[bk], 17)
		b.size_flags_stretch_ratio = 0.14
		var key: String = bk
		b.pressed.connect(func(): _overlay_action(key))
		v.add_child(b)
	overlay = pc
	add_child(pc)

func _close_overlay() -> void:
	if overlay != null:
		overlay.queue_free()
		overlay = null

func _overlay_action(bk: String) -> void:
	match bk:
		"game.resume":
			toggle_pause()
		"game.retry":
			start(last[0], last[1], last[2])
		"game.toSetup":
			exit_race()
		_:
			stop_loop()
			app.go("menu")

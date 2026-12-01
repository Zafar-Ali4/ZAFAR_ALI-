extends Control
## برنامه‌ی اصلی: صفحه‌ها، ناوبری، پیام‌ها، سکه‌ی رایگان

const AD_COOLDOWN := 45.0
var screens := {}
var current := ""
var bank: Label
var toast_l: Label
var toast_tween: Tween
var last_ad := -1000.0
var popup: Control = null

func _ready() -> void:
	UI.full(self)
	screens = {
		"menu": MenuScreen.new(self), "setup": SetupScreen.new(self), "garage": GarageScreen.new(self),
		"upgrade": UpgradeScreen.new(self), "dyno": DynoScreen.new(self), "settings": SettingsScreen.new(self), "game": GameScreen.new(self),
	}
	for k in screens:
		screens[k].visible = false
		add_child(screens[k])
	bank = UI.label("", 20, Color("#fde047"))
	UI.place(bank, 0.38, 0.0, 0.24, 0.07)
	add_child(bank)
	toast_l = UI.label("", 18)
	toast_l.modulate.a = 0.0
	UI.place(toast_l, 0.15, 0.44, 0.7, 0.12)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.75)
	sb.set_corner_radius_all(12)
	toast_l.add_theme_stylebox_override("normal", sb)
	add_child(toast_l)
	G.audio.start_music()
	go("menu")

func go(name: String) -> void:
	if current != "" and screens.has(current):
		screens[current].on_hide()
		screens[current].visible = false
	current = name
	screens[name].visible = true
	screens[name].on_show()
	bank.visible = not (name == "game" or name == "dyno")
	refresh_bank()
	G.audio.apply_music()

func start_race(dist: int, diff: int, scene: int) -> void:
	go("game")
	screens["game"].start(dist, diff, scene)

func refresh_bank() -> void:
	if bank:
		bank.text = "⭐ " + Calc.fa_num(G.profile.bank())

func toast(msg: String, secs: float = 2.2) -> void:
	if msg == "":
		return
	toast_l.text = msg
	if toast_tween:
		toast_tween.kill()
	toast_l.modulate.a = 1.0
	toast_tween = create_tween()
	toast_tween.tween_interval(secs)
	toast_tween.tween_property(toast_l, "modulate:a", 0.0, 0.3)

func free_coins(amount: int = 1000) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - last_ad < AD_COOLDOWN:
		toast(G.T("ad.wait"))
		return
	# جای اتصال تبلیغ پاداشی (AdMob و ...): فعلاً مستقیم سکه می‌دهد
	last_ad = now
	G.profile.add_coins(amount)
	G.audio.sfx("coin")
	toast(G.T("ad.got", {"coins": Calc.fa_num(amount)}))
	refresh_bank()

func set_vol(key: String, v: int) -> void:
	G.profile.prefs[key] = v
	G.profile.save_prefs()
	G.audio.apply_volumes()

func toggle_tcs() -> void:
	var p = G.profile.prefs
	p.tcs = not p.get("tcs", true)
	G.profile.save_prefs()
	toast(G.T("set.tcsToast", {"state": G.T("on") if p.tcs else G.T("off")}))
	screens["settings"].refresh()

func cycle_quality() -> void:
	var order := ["auto", "normal", "high", "ultra"]
	var p = G.profile.prefs
	p.quality = order[(order.find(str(p.get("quality", "auto"))) + 1) % 4]
	G.profile.save_prefs()
	screens["settings"].refresh()

func _close_popup() -> void:
	if popup != null:
		popup.queue_free()
		popup = null

func _make_popup(title: String, text: String, buttons: Array) -> void:
	_close_popup()
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.16, 0.97)
	sb.set_corner_radius_all(16)
	pc.add_theme_stylebox_override("panel", sb)
	UI.place(pc, 0.2, 0.2, 0.6, 0.6)
	var v := UI.vbox(8)
	pc.add_child(UI.margin(v, 14))
	v.add_child(UI.stretch(UI.label(title, 26), 0.25))
	v.add_child(UI.stretch(UI.label(text, 16, Color("#c4d1e3")), 0.45))
	var row := UI.stretch(UI.hbox(10), 0.22)
	for b in buttons:
		row.add_child(b)
	v.add_child(row)
	popup = pc
	add_child(pc)

func confirm_reset() -> void:
	var no := UI.button(G.T("close"), "dark", 16)
	no.pressed.connect(_close_popup)
	var yes := UI.button(G.T("set.resetBtn"), "red", 16)
	yes.pressed.connect(func():
		G.profile.reset()
		_close_popup()
		toast(G.T("set.resetDone"))
		refresh_bank()
		screens["settings"].refresh())
	_make_popup("", G.T("set.resetConfirm"), [no, yes])

func creator() -> void:
	var b := UI.button(G.T("close"), "purple", 16)
	b.pressed.connect(_close_popup)
	_make_popup(G.T("creator.title"), G.T("creator.by") + " " + G.T("creator.name") + "\n\n" + G.T("creator.desc"), [b])

# ---- دکمه‌ی برگشت اندروید / چرخه‌ی عمر ----
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if popup != null:
			_close_popup()
		elif current == "game":
			screens["game"].toggle_pause()
		elif current == "dyno":
			go("upgrade")
		elif current != "menu":
			go("menu")
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if G.audio:
			G.audio.pause_all()
		if current == "game":
			var g = screens["game"]
			if g.race and (g.race.phase == "tree" or g.race.phase == "racing") and not g.paused:
				g.toggle_pause()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		if G.audio:
			G.audio.resume()

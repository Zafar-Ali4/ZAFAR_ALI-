class_name GarageScreen
extends AppScreen

var cur := 0
var name_l: Label
var preview: CarPreview
var ph: Label
var stats: Label
var col_btns := []
var sel: Button
var daily: Button
var edit_sl := {}
var _editing := false

func _init(a = null) -> void:
	super(a)
	var v := column(10, 6)
	var top := UI.stretch(UI.hbox(8), 0.1)
	top.add_child(back_button("menu"))
	daily = UI.button(G.T("garage.daily"), "green", 14)
	daily.pressed.connect(_claim)
	top.add_child(daily)
	var fc := UI.button(G.T("freeCoins"), "purple", 14)
	fc.pressed.connect(func(): app.free_coins())
	top.add_child(fc)
	v.add_child(top)
	name_l = UI.stretch(UI.label("", 24), 0.09)
	v.add_child(name_l)
	var mid := UI.stretch(UI.hbox(4), 0.5)
	var pb := UI.button("<", "dark", 24)
	pb.size_flags_stretch_ratio = 0.1
	pb.pressed.connect(func(): _step(-1))
	var nb := UI.button(">", "dark", 24)
	nb.size_flags_stretch_ratio = 0.1
	nb.pressed.connect(func(): _step(1))
	preview = CarPreview.new()
	UI.fill(preview)
	preview.size_flags_stretch_ratio = 1.0
	mid.add_child(pb)
	mid.add_child(preview)
	mid.add_child(nb)
	v.add_child(mid)
	ph = UI.stretch(UI.label(G.T("garage.placeholder"), 12, Color("#fbbf24")), 0.05)
	v.add_child(ph)
	stats = UI.stretch(UI.label("", 15, Color("#c4d1e3")), 0.08)
	v.add_child(stats)
	var cr := UI.stretch(UI.hbox(6), 0.1)
	for c in G.colors:
		var b := UI.button("", c, 12)
		b.add_theme_color_override("font_color", Color.BLACK)
		var cc: String = c
		b.pressed.connect(func(): _pick_color(cc))
		cr.add_child(b)
		col_btns.append(b)
	v.add_child(cr)
	sel = UI.stretch(UI.button("", "blue", 20), 0.12)
	sel.pressed.connect(_buy_or_select)
	v.add_child(sel)
	if G.EDIT_MODE:
		_build_edit()

func refresh() -> void:
	var p: Profile = G.profile
	var k: String = G.car_keys[cur]
	var owned: bool = p.data.owned.has(k)
	name_l.text = G.T("car." + k) + ("" if owned else " 🔒")
	preview.edit = G.EDIT_MODE
	preview.show_car(k, p.color_of(k))
	ph.visible = Art.is_placeholder(k)
	var up := p.car_upg(k)
	var s := Calc.eff_stats(k, up)
	stats.text = "%s %s %s   |   %s %s %s   |   %s %s %s" % [
		G.T("garage.statPower"), Calc.fa_num(int(roundf(s.power / 746.0))), G.T("unit.hp"),
		G.T("garage.stat0100"), Calc.fa1(Calc.est_0100(k, up)), G.T("unit.sec"),
		G.T("garage.statVmax"), Calc.fa_num(int(roundf(s.vmax * 3.6))), G.T("unit.kmh")]
	if owned:
		sel.text = G.T("garage.selected") if p.sel() == k else G.T("garage.select")
		UI.set_kind(sel, "blue")
	else:
		sel.text = G.T("garage.buy", {"price": Calc.fa_num(int(G.cars[k].price))})
		UI.set_kind(sel, "orange")
	var cur_c := p.color_of(k)
	for i in G.colors.size():
		var c: String = G.colors[i]
		UI.set_kind(col_btns[i], c)
		col_btns[i].modulate = Color(1, 1, 1, 1.0 if p.color_unlocked(k, c) else 0.35)
		col_btns[i].text = "✔" if c == cur_c else ""
	daily.text = G.T("garage.dailyDone") if p.data.get("dailyLast", "") == p.day_key() else G.T("garage.daily")
	app.refresh_bank()
	if not edit_sl.is_empty():
		_sync_edit()
	G.audio.set_car(k)

func _step(d: int) -> void:
	cur = (cur + d + G.car_keys.size()) % G.car_keys.size()
	refresh()

func _claim() -> void:
	var r: Array = G.profile.claim_daily()
	app.toast(r[1])
	if r[0]:
		G.audio.sfx("coin")
	refresh()

func _pick_color(c: String) -> void:
	var r: Array = G.profile.pick_color(G.car_keys[cur], c)
	if r[1] == "coin":
		G.audio.sfx("coin")
	elif r[1] != "":
		app.toast(r[1])
	refresh()

func _buy_or_select() -> void:
	var r: Array = G.profile.buy_or_select_car(G.car_keys[cur])
	app.toast(r[1])
	if r[0] and r[1] != G.T("garage.picked"):
		G.audio.sfx("coin")
	refresh()

# ---- پنل تنظیم جای چرخ/اگزوز (فقط EDIT_MODE) ----
func _build_edit() -> void:
	var pnl := GridContainer.new()
	pnl.columns = 2
	UI.place(pnl, 0.55, 0.12, 0.43, 0.6)
	for e in [["length", 50, 200], ["wheelbase", 30, 120], ["wheelSize", 5, 20], ["wheelRearX", -60, 60], ["wheelFrontX", -60, 60], ["wheelY", -60, 40], ["exhaustX", 0, 0.3], ["exhaustY", 0.3, 1]]:
		var f: String = e[0]
		var l := UI.label(f, 12)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pnl.add_child(l)
		var s := HSlider.new()
		s.min_value = float(e[1])
		s.max_value = float(e[2])
		s.step = 0.001 if float(e[2]) <= 1.0 else 0.5
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.value_changed.connect(func(v): _edit_set(f, v))
		pnl.add_child(s)
		edit_sl[f] = s
	var sv := UI.button(G.T("edit.copy"), "green", 13)
	sv.pressed.connect(_edit_save)
	pnl.add_child(sv)
	add_child(pnl)

func _sync_edit() -> void:
	var m = G.cmodel[G.car_keys[cur]]
	_editing = true
	for f in edit_sl:
		edit_sl[f].value = float(m.get(f, edit_sl[f].min_value))
	_editing = false

func _edit_set(f: String, v: float) -> void:
	if _editing:
		return
	G.cmodel[G.car_keys[cur]][f] = snappedf(v, 0.001)
	preview.queue_redraw()

func _edit_save() -> void:
	var fh := FileAccess.open("user://cmodel_override.json", FileAccess.WRITE)
	if fh:
		fh.store_string(JSON.stringify(G.cmodel))
	print("CMODEL[", G.car_keys[cur], "] = ", G.cmodel[G.car_keys[cur]])
	app.toast(G.T("edit.copied") + "\n" + ProjectSettings.globalize_path("user://cmodel_override.json"))

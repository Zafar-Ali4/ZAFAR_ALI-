class_name UpgradeScreen
extends AppScreen

var car_l: Label
var rows := {}

func _init(a = null) -> void:
	super(a)
	var v := column(12, 6)
	var top := UI.stretch(UI.hbox(8), 0.1)
	top.add_child(back_button("menu"))
	top.add_child(UI.fill(UI.label(G.T("upg.title"), 24)))
	var d := UI.button(G.T("upg.dyno"), "blue", 15)
	d.pressed.connect(func(): app.go("dyno"))
	top.add_child(d)
	v.add_child(top)
	car_l = UI.stretch(UI.label("", 17, Color("#c4d1e3")), 0.07)
	v.add_child(car_l)
	for key in G.upg:
		var row := UI.stretch(UI.hbox(8), 0.11)
		var btn := UI.button("", "orange", 15)
		btn.size_flags_stretch_ratio = 0.25
		var k: String = key
		btn.pressed.connect(func(): _buy(k))
		var pips := UI.label("", 20, Color("#43e6ae"))
		pips.size_flags_stretch_ratio = 0.3
		pips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var hint := UI.label(G.T("upg.%s.hint" % key), 12, Color("#9fb0c8"))
		hint.size_flags_stretch_ratio = 0.25
		hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nm := UI.label(G.T("upg." + key), 18, Color.WHITE)
		nm.size_flags_stretch_ratio = 0.2
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for w in [btn, pips, hint, nm]:
			row.add_child(w)
		v.add_child(row)
		rows[key] = [pips, btn]

func refresh() -> void:
	var p: Profile = G.profile
	var k := p.sel()
	car_l.text = G.T("car." + k)
	var u := p.car_upg(k)
	for key in rows:
		var lv := int(u[key])
		var mx := int(G.upg[key].max)
		rows[key][0].text = "●".repeat(lv) + "○".repeat(mx - lv)
		var btn: Button = rows[key][1]
		if lv >= mx:
			btn.text = G.T("upg.max")
			UI.set_kind(btn, "dark")
		else:
			btn.text = Calc.fa_num(p.upgrade_cost(k, key)) + " " + G.T("coins") if G.texts.has("coins") else Calc.fa_num(p.upgrade_cost(k, key))
			UI.set_kind(btn, "orange")
	app.refresh_bank()

func _buy(key: String) -> void:
	var r: Array = G.profile.buy_upgrade(G.profile.sel(), key)
	if r[1] != "":
		app.toast(r[1])
	if r[0]:
		G.audio.sfx("coin")
	refresh()

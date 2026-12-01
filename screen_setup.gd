class_name SetupScreen
extends AppScreen

var dist := 0
var diff := 1
var scene := 0
var dist_btns := []
var diff_btns := []
var scene_name: Label
var scene_desc: Label
var buy_btn: Button
var start_btn: Button

func _init(a = null) -> void:
	super(a)
	var v := column(14, 8)
	v.add_child(UI.stretch(UI.label(G.T("setup.title"), 28), 0.09))
	v.add_child(UI.stretch(UI.label(G.T("setup.distance"), 16, Color("#9fb0c8")), 0.05))
	var dr := UI.stretch(UI.hbox(8), 0.2)
	for i in G.dists.size():
		var b := UI.button("", "dark", 17)
		b.pressed.connect(func():
			dist = i
			refresh())
		dr.add_child(b)
		dist_btns.append(b)
	v.add_child(dr)
	v.add_child(UI.stretch(UI.label(G.T("setup.opponent"), 16, Color("#9fb0c8")), 0.05))
	var fr := UI.stretch(UI.hbox(8), 0.11)
	for i in G.diffs.size():
		var b := UI.button(G.T("diff.%s.name" % G.diffs[i].key), "dark", 18)
		b.pressed.connect(func():
			diff = i
			refresh())
		fr.add_child(b)
		diff_btns.append(b)
	v.add_child(fr)
	v.add_child(UI.stretch(UI.label(G.T("setup.place"), 16, Color("#9fb0c8")), 0.05))
	var sr := UI.stretch(UI.hbox(8), 0.2)
	var pb := UI.button("<", "dark", 22)
	pb.size_flags_stretch_ratio = 0.12
	pb.pressed.connect(func(): _step(-1))
	var nb := UI.button(">", "dark", 22)
	nb.size_flags_stretch_ratio = 0.12
	nb.pressed.connect(func(): _step(1))
	var mid := UI.vbox(2)
	UI.stretch(mid, 1.0)
	scene_name = UI.label("", 20)
	scene_desc = UI.label("", 13, Color("#9fb0c8"))
	mid.add_child(UI.fill(scene_name))
	mid.add_child(UI.fill(scene_desc))
	buy_btn = UI.button("", "purple", 15)
	buy_btn.size_flags_stretch_ratio = 0.3
	buy_btn.pressed.connect(_buy)
	sr.add_child(pb)
	sr.add_child(mid)
	sr.add_child(buy_btn)
	sr.add_child(nb)
	v.add_child(sr)
	var bot := UI.stretch(UI.hbox(8), 0.14)
	bot.add_child(back_button("menu"))
	var fc := UI.button(G.T("freeCoins"), "purple", 15)
	fc.pressed.connect(func(): app.free_coins())
	bot.add_child(fc)
	start_btn = UI.button(G.T("setup.start"), "green", 20)
	start_btn.pressed.connect(_start)
	bot.add_child(start_btn)
	v.add_child(bot)

func refresh() -> void:
	var best = G.profile.data.best
	for i in G.dists.size():
		var m: int = int(G.dists[i].m)
		var txt: String = G.T("dist.%d.name" % m) + "\n" + G.T("dist.%d.sub" % m)
		var tm = best.get(str(m))
		if tm != null:
			txt += "\n" + G.T("setup.best", {"time": Calc.fa2(float(tm) / 1000.0)})
		dist_btns[i].text = txt
		UI.set_kind(dist_btns[i], "green" if i == dist else "dark")
	for i in diff_btns.size():
		UI.set_kind(diff_btns[i], "blue" if i == diff else "dark")
	scene_name.text = G.T("scene.%d.name" % scene)
	scene_desc.text = G.T("scene.%d.desc" % scene)
	var owned: bool = G.profile.data.scenes.has(scene)
	buy_btn.visible = not owned
	if not owned:
		buy_btn.text = G.T("setup.buyPrice", {"price": Calc.fa_num(int(G.scenes[scene].cost))})
	start_btn.text = G.T("setup.start") if owned else G.T("setup.locked")

func _step(d: int) -> void:
	scene = (scene + d + G.scenes.size()) % G.scenes.size()
	refresh()

func _buy() -> void:
	var r: Array = G.profile.buy_scene(scene)
	app.toast(r[1])
	if r[0]:
		G.audio.sfx("coin")
	app.refresh_bank()
	refresh()

func _start() -> void:
	if not G.profile.data.scenes.has(scene):
		app.toast(G.T("scene.lockedToast"))
		return
	app.start_race(dist, diff, scene)

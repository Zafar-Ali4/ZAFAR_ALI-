class_name DynoScreen
extends AppScreen

var dyno: Dyno
var view: CarPreview
var title: Label
var readout: Label
var peak: Label
var thr: VSlider
var key_btn: Button
var base_hp := 0.0
var active := false

func _init(a = null) -> void:
	super(a)
	view = CarPreview.new()
	view.mode = "dyno"
	UI.full(view)
	add_child(view)
	title = UI.label("", 20)
	UI.place(title, 0.2, 0.0, 0.6, 0.09)
	add_child(title)
	var back := back_button("upgrade")
	UI.place(back, 0.01, 0.01, 0.15, 0.09)
	add_child(back)
	readout = UI.label("", 18, Color("#43e6ae"))
	UI.place(readout, 0.66, 0.1, 0.32, 0.2)
	add_child(readout)
	peak = UI.label("", 13, Color("#fde047"))
	UI.place(peak, 0.58, 0.3, 0.4, 0.2)
	add_child(peak)
	thr = VSlider.new()
	thr.min_value = 0.0
	thr.max_value = 1.0
	thr.step = 0.01
	UI.place(thr, 0.93, 0.5, 0.06, 0.48)
	add_child(thr)
	key_btn = UI.button(G.T("dyno.key.on"), "green", 16)
	UI.place(key_btn, 0.01, 0.88, 0.14, 0.1)
	key_btn.pressed.connect(_toggle_key)
	add_child(key_btn)
	var auto := UI.button(G.T("dyno.auto"), "green", 15)
	UI.place(auto, 0.38, 0.88, 0.24, 0.1)
	auto.pressed.connect(_run_auto)
	add_child(auto)

func on_show() -> void:
	var p: Profile = G.profile
	dyno = Dyno.new()
	view.dyno = dyno
	view.show_car(p.sel(), p.color_of(p.sel()))
	title.text = G.T("dyno.title", {"car": G.T("car." + p.sel())})
	base_hp = Calc.eff_stats(p.sel(), Calc.zero_upg()).power / 746.0
	thr.value = 0.0
	key_btn.text = G.T("dyno.key.on")
	UI.set_kind(key_btn, "green")
	G.audio.set_car(p.sel())
	active = true

func on_hide() -> void:
	active = false
	G.audio.silence()

func _toggle_key() -> void:
	dyno.on = not dyno.on
	key_btn.text = G.T("dyno.key.on") if dyno.on else G.T("dyno.key.off")
	UI.set_kind(key_btn, "green" if dyno.on else "red")
	if not dyno.on:
		dyno.auto = false

func _run_auto() -> void:
	if not dyno.start_auto():
		app.toast(G.T("dyno.needKey"))

func _process(dt: float) -> void:
	if not active or dyno == null:
		return
	var d := dyno
	if not d.auto:
		d.thr = float(thr.value) if d.on else 0.0
	else:
		thr.set_value_no_signal(d.thr)
	var out := d.step(minf(dt, 0.05))
	var hp: float = out[0]
	var nm: float = out[1]
	var c = G.cars[G.profile.sel()]
	if d.on:
		G.audio.engine(d.rpm, d.thr, d.rpm >= c.redline * 0.995 and d.thr > 0.5)
	else:
		G.audio.silence()
	readout.text = "%s %s\n%s %s\n%s %s" % [Calc.fa_num(int(roundf(d.rpm))), G.T("dyno.rpm"), Calc.fa_num(int(roundf(hp))), G.T("unit.hp"), Calc.fa_num(int(roundf(nm))), G.T("dyno.nm")]
	if d.peak_hp > 0.0:
		var vs: float = d.peak_hp - base_hp
		peak.text = "%s %s %s (%s)\n%s %s %s (%s)\n%s %s%s" % [
			G.T("dyno.peakPower"), Calc.fa_num(int(roundf(d.peak_hp))), G.T("unit.hp"), G.T("dyno.atRpm", {"rpm": Calc.fa_num(int(roundf(d.peak_hp_rpm)))}),
			G.T("dyno.peakTorque"), Calc.fa_num(int(roundf(d.peak_nm))), G.T("dyno.nm"), G.T("dyno.atRpm", {"rpm": Calc.fa_num(int(roundf(d.peak_nm_rpm)))}),
			G.T("dyno.vsStock", {"hp": Calc.fa_num(int(roundf(base_hp)))}), "+" if vs >= 0.0 else "", Calc.fa_num(int(roundf(vs)))]
	else:
		peak.text = G.T("dyno.testing") if d.auto else ""

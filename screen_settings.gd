class_name SettingsScreen
extends AppScreen

var sl := {}
var tcs: Button
var qual: Button

func _init(a = null) -> void:
	super(a)
	var v := column(20, 8)
	var top := UI.stretch(UI.hbox(8), 0.12)
	var b := back_button("menu")
	b.size_flags_stretch_ratio = 0.3
	top.add_child(b)
	top.add_child(UI.fill(UI.label(G.T("set.title"), 26)))
	v.add_child(top)
	for e in [["sfx", "set.sfx"], ["eng", "set.engine"], ["music", "set.music"]]:
		var row := UI.stretch(UI.hbox(10), 0.12)
		var s := HSlider.new()
		s.min_value = 0
		s.max_value = 100
		s.step = 1
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var key: String = e[0]
		s.value_changed.connect(func(val): app.set_vol(key, int(val)))
		row.add_child(s)
		var l := UI.label(G.T(e[1]), 18)
		l.size_flags_stretch_ratio = 0.35
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		v.add_child(row)
		sl[key] = s
	var r1 := UI.stretch(UI.hbox(10), 0.12)
	tcs = UI.button("", "blue", 16)
	tcs.size_flags_stretch_ratio = 0.35
	tcs.pressed.connect(func(): app.toggle_tcs())
	r1.add_child(tcs)
	r1.add_child(UI.fill(UI.label(G.T("set.tcs"), 18)))
	v.add_child(r1)
	var r2 := UI.stretch(UI.hbox(10), 0.12)
	qual = UI.button("", "purple", 16)
	qual.size_flags_stretch_ratio = 0.35
	qual.pressed.connect(func(): app.cycle_quality())
	r2.add_child(qual)
	r2.add_child(UI.fill(UI.label(G.T("set.quality"), 18)))
	v.add_child(r2)
	var r3 := UI.stretch(UI.hbox(10), 0.12)
	var rb := UI.button(G.T("set.resetBtn"), "red", 16)
	rb.size_flags_stretch_ratio = 0.35
	rb.pressed.connect(func(): app.confirm_reset())
	r3.add_child(rb)
	r3.add_child(UI.fill(UI.label(G.T("set.reset"), 18)))
	v.add_child(r3)

func refresh() -> void:
	var p = G.profile.prefs
	for k in sl:
		sl[k].set_value_no_signal(float(p.get(k, 50)))
	tcs.text = G.T("on") if p.get("tcs", true) else G.T("off")
	qual.text = G.T("set.quality." + str(p.get("quality", "auto")))

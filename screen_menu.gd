class_name MenuScreen
extends AppScreen

func _init(a = null) -> void:
	super(a)
	var v := column(24, 10)
	v.add_child(UI.stretch(UI.label(G.T("menu.title"), 54, Color("#43e6ae")), 0.25))
	v.add_child(UI.stretch(UI.label(G.T("menu.sub"), 18, Color("#9fb0c8")), 0.1))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	UI.stretch(grid, 0.55)
	for e in [["menu.race", "green", "setup"], ["menu.garage", "purple", "garage"], ["menu.upgrade", "orange", "upgrade"], ["menu.settings", "blue", "settings"]]:
		var b := UI.button(G.T(e[0]), e[1], 26)
		var to: String = e[2]
		b.pressed.connect(func(): app.go(to))
		grid.add_child(b)
	v.add_child(grid)
	v.add_child(UI.stretch(UI.label(G.T("menu.version"), 14, Color("#6b7a90")), 0.08))
	var cb := UI.button("!", "dark", 20)
	cb.custom_minimum_size = Vector2(52, 52)
	cb.size_flags_horizontal = 0
	cb.size_flags_vertical = 0
	cb.anchor_left = 1.0
	cb.anchor_right = 1.0
	cb.anchor_top = 1.0
	cb.anchor_bottom = 1.0
	cb.offset_left = -64
	cb.offset_right = -12
	cb.offset_top = -64
	cb.offset_bottom = -12
	cb.pressed.connect(func(): app.creator())
	add_child(cb)

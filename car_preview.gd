class_name CarPreview
extends Control
## پیش‌نمایش ماشین (گاراژ) و صحنه‌ی داینو. از draw_* خودِ کنترل استفاده می‌کند

var k := ""
var color := "#ffffff"
var mode := "garage"   # garage | dyno
var dyno: Dyno = null
var edit := false

static func info(k: String, color: String, px: float) -> Dictionary:
	var sp = Art.sprite(k, color)
	var wt: Texture2D = Art.wheel(k)
	if sp != null:
		return {"sp": sp, "g": CarMath.geometry(G.cmodel[k], px, sp.w, sp.h), "wt": wt}
	return {"sp": null, "g": CarMath.fallback_geometry(px), "wt": wt}

static func body(c: CanvasItem, inf: Dictionary, cx: float, gy: float, rot: float, blur: bool, pitch: float) -> void:
	var g = inf.g
	var sp = inf.sp
	c.draw_set_transform(Vector2(cx, gy), pitch, Vector2.ONE)
	if sp != null:
		c.draw_texture_rect(sp.tex, Rect2(g.left, g.img_top, g.sw, g.sh), false, sp.mod)
	else:
		c.draw_rect(Rect2(g.left, g.img_top, g.sw, g.sh * 0.9), Color("#8892a0"))
	var wR: float = g.wR
	var wt: Texture2D = inf.wt
	for wx in [g.rwx, g.fwx]:
		var wc := Vector2(cx, gy) + Vector2(wx, g.wcy).rotated(pitch)
		c.draw_set_transform(wc, pitch + rot, Vector2.ONE)
		if wt != null:
			c.draw_texture_rect(wt, Rect2(-wR, -wR, wR * 2.0, wR * 2.0), false)
		else:
			c.draw_circle(Vector2.ZERO, wR, Color("#0a0d14"))
		if blur and wt != null:
			c.draw_set_transform(wc, pitch + rot + 0.5, Vector2.ONE)
			c.draw_texture_rect(wt, Rect2(-wR, -wR, wR * 2.0, wR * 2.0), false, Color(1, 1, 1, 0.4))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func show_car(key: String, col: String) -> void:
	k = key
	color = col
	queue_redraw()

func _draw() -> void:
	if k == "":
		return
	var W := size.x
	var H := size.y
	if mode == "dyno":
		_draw_dyno(W, H)
		return
	var px := minf(W * 0.9, H * 2.5)
	var cx := W / 2.0
	var gy := H * 0.78
	draw_texture_rect(Art.gen("glowW"), Rect2(cx - W * 0.42, 0, W * 0.84, gy), false, Color(1, 1, 1, 0.12))
	draw_texture_rect(Art.gen("glowW"), Rect2(cx - W * 0.5, gy - W * 0.07, W, W * 0.2), false, Color(0.47, 0.63, 0.9, 0.5))
	var inf := info(k, color, px)
	var g = inf.g
	draw_texture_rect(Art.gen("dark"), Rect2(cx - px * 0.5, gy + 3.0 - px * 0.05, px, px * 0.2), false, Color(0, 0, 0, 0.5))
	var sp = inf.sp
	if sp != null and sp.refl != null:
		draw_texture_rect(sp.refl, Rect2(cx + g.left, gy + 1.0 - g.below, g.sw, g.sh * 0.5), false, sp.mod)
	body(self, inf, cx, gy, 0.6, false, 0.0)
	if edit:
		for pt in [g.exh, g.get("exh2", null), Vector2(g.rwx, g.wcy), Vector2(g.fwx, g.wcy)]:
			if pt == null:
				continue
			draw_line(Vector2(cx + pt.x - 10.0, gy + pt.y), Vector2(cx + pt.x + 10.0, gy + pt.y), Color("#ff3b3b"), 2.0)
			draw_line(Vector2(cx + pt.x, gy + pt.y - 10.0), Vector2(cx + pt.x, gy + pt.y + 10.0), Color("#ff3b3b"), 2.0)

func _process(_dt: float) -> void:
	if mode == "dyno":
		queue_redraw()

func _draw_dyno(W: float, H: float) -> void:
	var d := dyno
	if d == null:
		return
	var m = G.cars[k]
	draw_texture_rect(Art.gen("dyno_bg"), Rect2(0, 0, W, H), false)
	var px := minf(W * 0.56, H * 1.28)
	var cx := W * 0.40
	var floor_y := H * 0.8
	var box_h := H * 0.1
	var gy := floor_y - box_h
	var inf := info(k, color, px)
	var g = inf.g
	var rx := cx + float(g.rwx)
	var fx := cx + float(g.fwx)
	var bw := px * 0.3
	draw_rect(Rect2(rx, gy + box_h * 0.35, fx - rx, box_h * 0.65), Color("#1b222c"))
	for wx in [rx, fx]:
		draw_rect(Rect2(wx - bw / 2.0, gy, bw, floor_y - gy), Color("#22a35a"))
		draw_rect(Rect2(wx - bw * 0.3, gy + box_h * 0.45, bw * 0.6, box_h * 0.18), Color("#0e1a12"))
		draw_rect(Rect2(wx + bw * 0.18, gy + box_h * 0.7, bw * 0.18, box_h * 0.12), Color("#facc15"))
	var vib := 0.0
	if d.on:
		vib = sin(d.t * (34.0 + d.rpm / 70.0)) * (0.5 + d.thr * 1.6) * (d.rpm / m.redline)
	body(self, inf, cx, gy + vib, d.rot, d.rpm > 3500.0, 0.0)
	if not d.on:
		draw_rect(Rect2(W * 0.5 - 120.0, H * 0.9 - 18.0, 240.0, 30.0), Color(0, 0, 0, 0.55))
		var s := G.T("dyno.keyOff")
		draw_string(G.font, Vector2(W * 0.5 - 110.0, H * 0.9 + 4.0), s, HORIZONTAL_ALIGNMENT_CENTER, 220.0, 15, Color.WHITE)
	_curve(W, H, d, m)

func _curve(W: float, H: float, d: Dyno, m) -> void:
	var x0 := W * 0.04
	var y0 := H * 0.18
	var w := W * 0.3
	var h := H * 0.28
	draw_rect(Rect2(x0, y0, w, h), Color(0, 0, 0, 0.45))
	var steps := 40
	var mx_hp := 1.0
	var rows := []
	for i in range(steps + 1):
		var rpm: float = 900.0 + (m.redline - 900.0) * i / steps
		var hp := d.hp(rpm, 1.0)
		mx_hp = maxf(mx_hp, hp)
		rows.append([rpm, hp, Dyno.nm(hp, rpm)])
	var mx_nm := 1.0
	for r in rows:
		mx_nm = maxf(mx_nm, r[2])
	var hp_line := PackedVector2Array()
	var nm_line := PackedVector2Array()
	for i in rows.size():
		hp_line.append(Vector2(x0 + w * i / steps, y0 + h - h * 0.9 * rows[i][1] / mx_hp))
		nm_line.append(Vector2(x0 + w * i / steps, y0 + h - h * 0.9 * rows[i][2] / mx_nm))
	draw_polyline(hp_line, Color("#34d27a"), 2.0)
	draw_polyline(nm_line, Color("#38bdf8"), 2.0)
	if d.rpm > 900.0:
		var mx := x0 + w * (d.rpm - 900.0) / (m.redline - 900.0)
		draw_line(Vector2(mx, y0), Vector2(mx, y0 + h), Color(1, 1, 1, 0.8), 1.5)

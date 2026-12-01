class_name RaceView
extends Node2D
## رسم مسابقه. ساختار: world (لرزش/زوم) ← base + add(افزایشی) ؛ بعد top و top_add (دورسنج، وینیت)
## مختصات مثل نسخه‌ی وب: y رو به پایین، مبدأ بالا-چپ

var race: Race
var scene_i := 0
var W := 1280.0
var H := 720.0
var cam := 0.0
var t := 0.0
var q := 1
var pf := [0.0, 0, 0]
var rpm_show := -1.0
var edit := false
var fx_list := []
var fx_marks := []
var fx_amb := []
var fx_speed := []
var world: Node2D
var base: DrawProxy
var add: DrawProxy
var top: DrawProxy
var top_add: DrawProxy

var FLAME := {
	"outer": [[0.0, Color8(190, 220, 255, 255)], [0.25, Color8(90, 150, 255, 204)], [0.7, Color8(110, 60, 255, 89)], [1.0, Color8(90, 40, 255, 0)]],
	"mid": [[0.0, Color8(255, 255, 255, 255)], [0.3, Color8(170, 235, 255, 230)], [1.0, Color8(60, 160, 255, 0)]],
	"core": [[0.0, Color8(255, 255, 255, 255)], [1.0, Color8(255, 255, 255, 0)]],
	"pop": [[0.0, Color8(255, 250, 210, 255)], [0.35, Color8(255, 170, 50, 217)], [1.0, Color8(255, 60, 0, 0)]],
}

func _ready() -> void:
	world = Node2D.new()
	add_child(world)
	base = DrawProxy.new()
	base.fn = Callable(self, "_draw_base")
	world.add_child(base)
	add = DrawProxy.new()
	add.fn = Callable(self, "_draw_add")
	add.material = _add_mat()
	world.add_child(add)
	top = DrawProxy.new()
	top.fn = Callable(self, "_draw_top")
	add_child(top)
	top_add = DrawProxy.new()
	top_add.fn = Callable(self, "_draw_top_add")
	top_add.material = _add_mat()
	add_child(top_add)

func _add_mat() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m

# ---------- وضعیت ----------
func set_race(r: Race, scene: int) -> void:
	race = r
	scene_i = scene
	W = get_viewport_rect().size.x
	H = get_viewport_rect().size.y
	fx_list = []
	fx_marks = []
	var th: String = G.scenes[scene].theme
	var n := 0
	if th == "snow":
		n = 90
	elif th == "desert":
		n = 22
	elif th == "forest":
		n = 30
	fx_amb = []
	for i in n:
		fx_amb.append({"x": randf() * W, "y": randf() * H * 0.75, "s": 0.6 + randf() * 2.0, "v": 0.4 + randf()})
	fx_speed = []
	for i in 16:
		fx_speed.append({"x": randf() * W, "y": H * 0.1 + randf() * H * 0.8, "l": 40.0 + randf() * 120.0, "v": 0.6 + randf() * 0.8, "a": 0.06 + randf() * 0.14})
	rpm_show = -1.0
	for rc in [r.player, r.bot]:
		rc.pitch = 0.0
		rc.pitch_v = 0.0
		rc.fx = {}

func quality() -> int:
	match str(G.profile.prefs.get("quality", "auto")):
		"normal":
			return 0
		"high":
			return 1
		"ultra":
			return 2
	return q

func perf(raw: float) -> void:
	if str(G.profile.prefs.get("quality", "auto")) != "auto" or race == null or race.phase != "racing":
		return
	pf[0] += raw
	pf[1] += 1
	if pf[1] >= 150:
		var avg: float = pf[0] / pf[1] * 1000.0
		if avg > 27.0 and q > 0:
			q -= 1
			pf[2] = 0
		elif avg < 13.5:
			pf[2] += 1
			if pf[2] >= 4 and q < 2:
				q += 1
				pf[2] = 0
		else:
			pf[2] = 0
		pf[0] = 0.0
		pf[1] = 0

func rs() -> float:
	return W / 22.0

func sx(m: float) -> float:
	return m * rs() - cam * rs()

func lane_y(is_top: bool) -> float:
	return H * (0.52 if is_top else 0.72)

# ---------- به‌روزرسانی ظاهری ----------
func emit_fx(spr: String, x: float, y: float, vx: float, vy: float, life: float, s0: float, s1: float, a0: float, additive: bool = false) -> void:
	var lim: int = [160, 320, 520][quality()]
	if fx_list.size() >= lim:
		return
	fx_list.append({"spr": spr, "x": x, "y": y, "vx": vx, "vy": vy, "life": life, "max": life, "s0": s0, "s1": s1, "a0": a0, "add": additive})

func update(dt: float) -> void:
	if race == null:
		return
	W = get_viewport_rect().size.x
	H = get_viewport_rect().size.y
	t += dt
	var p := race.player
	var b := race.bot
	var rsc := rs()
	var qq := quality()
	var th: String = G.scenes[scene_i].theme
	for r in [p, b]:
		var tgt: float = -maxf(-16.0, minf(12.0, r.acc)) * 0.0032
		r.pitch_v += ((tgt - r.pitch) * 110.0 - r.pitch_v * 13.0) * dt
		r.pitch += r.pitch_v * dt
		r.pitch = clampf(r.pitch, -0.05, 0.06)
		var f = r.fx
		if f.is_empty():
			continue
		var wx: float = cam + f.rwx / rsc
		var launching: bool = r.launched and r.v < 14.0 and r.thr > 0.5 and r.acc > 5.0
		if r.spinning or (launching and randf() < 0.5):
			for i in (2 if r.spinning else 1):
				emit_fx("puff", wx - 0.3, f.rwy - 4.0, -1.5 - randf() * 2.0, -30.0 - randf() * 50.0, 0.9 + randf() * 0.7, f.px * 0.07, f.px * 0.34, 0.85 if r.spinning else 0.5)
		if r.v > 6.0 and qq >= 1 and randf() < dt * (7.0 if th == "city" else 22.0):
			emit_fx("puff", wx - 0.2, f.rwy - 3.0, -r.v * 0.15, -20.0 - randf() * 40.0, 0.6 + randf() * 0.5, f.px * 0.03, f.px * 0.13, 0.16 if th == "city" else 0.32)
		if r.thr > 0.6 and r.v < 18.0 and randf() < dt * 28.0:
			emit_fx("dark", cam + f.ex / rsc - 0.1, f.ey, -2.0 - randf() * 2.0, -10.0 - randf() * 20.0, 0.7, f.px * 0.025, f.px * 0.1, 0.45)
		if r.spinning and r.v < 25.0 and fx_marks.size() < 260:
			fx_marks.append({"x": r.dist - 0.8, "lane": r == p, "len": maxf(0.3, r.v * dt * 1.1), "a": 0.5})
		if r.fl > 0.3 and r.v > 2.0:
			for i in (3 if qq >= 2 else 2):
				emit_fx("glowB", cam + f.ex / rsc - 0.3, f.ey + (randf() - 0.5) * f.px * 0.02, -(r.v * 0.25 + 6.0 + randf() * 10.0), (randf() - 0.5) * 30.0, 0.35 + randf() * 0.25, f.px * 0.07, f.px * 0.02, 0.8, true)
			if randf() < 0.5:
				emit_fx("glowO", cam + f.ex / rsc - 0.2, f.ey, -(r.v * 0.3 + 10.0 + randf() * 14.0), (randf() - 0.5) * 60.0, 0.25, f.px * 0.025, f.px * 0.008, 0.9, true)
		if r.pop_t > 0.0 and randf() < 0.8:
			emit_fx("glowO", cam + f.ex / rsc - 0.2, f.ey, -(8.0 + randf() * 10.0), (randf() - 0.5) * 70.0, 0.2, f.px * 0.04, f.px * 0.01, 0.95, true)
	var idx := fx_list.size() - 1
	while idx >= 0:
		var o = fx_list[idx]
		o.life -= dt
		if o.life <= 0.0:
			fx_list.remove_at(idx)
		else:
			o.x += o.vx * dt
			o.y += o.vy * dt
			o.vx *= pow(0.5, dt)
			o.vy *= pow(0.55, dt)
		idx -= 1
	for m in fx_marks:
		m.a -= dt * 0.06
	fx_marks = fx_marks.filter(func(m): return m.a > 0.0)
	var v := p.v * rsc
	for a in fx_amb:
		if th == "snow":
			a.y += a.v * 40.0 * dt
			a.x -= (v * 0.12 + 8.0 * a.v) * dt
		elif th == "desert":
			a.x -= (v * 0.9 * a.v + 60.0) * dt
			a.y += sin(a.x * 0.01) * 8.0 * dt
		else:
			a.x -= (v * 0.15 + 10.0 * a.v) * dt
			a.y += sin(a.x * 0.02 + a.v) * 14.0 * dt
		if a.x < -40.0:
			a.x = W + 20.0
		if a.y > H * 0.78:
			a.y = -5.0
	for s in fx_speed:
		s.x -= (v * s.v * 1.4 + 200.0) * dt
		if s.x < -s.l:
			s.x = W + randf() * 100.0
	# دوربین
	var view_m := W / rsc
	var ahead := maxf(0.0, b.dist - p.dist)
	cam = maxf(-view_m * 0.2, p.dist - view_m * 0.2 + minf(ahead, 4.0))
	# لرزش و زوم (روی گره‌ی world)
	var zoom := 1.0 + 0.04 * p.fl + (0.012 * minf(1.0, p.acc / 8.0) if (race.phase == "racing" and p.v < 10.0 and p.launched) else 0.0)
	var piv := Vector2(W * 0.3, H * 0.58)
	world.scale = Vector2(zoom, zoom)
	world.position = piv * (1.0 - zoom)
	if race.shake > 0.0:
		world.position += Vector2((randf() - 0.5) * race.shake, (randf() - 0.5) * race.shake)
	base.queue_redraw()
	add.queue_redraw()
	top.queue_redraw()
	top_add.queue_redraw()

# ---------- ابزارهای رسم ----------
func _rect(c: Node2D, x: float, y: float, w: float, h: float, col: Color) -> void:
	c.draw_rect(Rect2(x, y, w, h), col)

func _tex(c: Node2D, tx: Texture2D, x: float, y: float, w: float, h: float, mod: Color = Color.WHITE) -> void:
	if tx != null and w > 0.0 and h > 0.0:
		c.draw_texture_rect(tx, Rect2(x, y, w, h), false, mod)

func _glow(c: Node2D, name: String, cx: float, cy: float, size: float, mod: Color = Color.WHITE) -> void:
	_tex(c, Art.gen(name), cx - size / 2.0, cy - size / 2.0, size, size, mod)

func _text(c: Node2D, s: String, x: float, y: float, size: int, col: Color = Color.WHITE) -> void:
	var f: Font = G.font
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	c.draw_string(f, Vector2(x - w / 2.0, y + size * 0.35), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

static func _grad_at(stops: Array, u: float) -> Color:
	for i in range(stops.size() - 1):
		if u <= stops[i + 1][0]:
			var a = stops[i]
			var b = stops[i + 1]
			var k: float = (u - a[0]) / maxf(0.0001, b[0] - a[0])
			return a[1].lerp(b[1], clampf(k, 0.0, 1.0))
	return stops[stops.size() - 1][1]

## شعله‌ی قطره‌ای در امتداد +x محلی؛ قبل از فراخوانی draw_set_transform روی نقطه‌ی اگزوز تنظیم شده است
func _teardrop(c: Node2D, l: float, ww: float, stops: Array, alpha: float) -> void:
	var n := 10
	var j1 := 0.9 + randf() * 0.15
	var j2 := 0.9 + randf() * 0.15
	var prev_up := Vector2.ZERO
	var prev_dn := Vector2.ZERO
	var prev_col := Color.WHITE
	for i in range(n + 1):
		var s: float = minf(float(i) / float(n), 0.97)
		var x: float = 2.0 * (1.0 - s) * s * 0.42 * l + s * s * l
		var up: float = pow(1.0 - s, 2.0) * (-ww * 0.5) + 2.0 * (1.0 - s) * s * (-ww * j1)
		var dn: float = pow(1.0 - s, 2.0) * (ww * 0.5) + 2.0 * (1.0 - s) * s * (ww * j2)
		var col: Color = _grad_at(stops, x / maxf(l, 0.001))
		col.a *= alpha
		if i > 0:
			c.draw_polygon(PackedVector2Array([prev_up, Vector2(x, up), Vector2(x, dn), prev_dn]), PackedColorArray([prev_col, col, col, prev_col]))
		prev_up = Vector2(x, up)
		prev_dn = Vector2(x, dn)
		prev_col = col

func _reset(c: Node2D) -> void:
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# ---------- رسم پایه ----------
func _draw_base(c: Node2D) -> void:
	if race == null:
		return
	var qq := quality()
	var th: String = G.scenes[scene_i].theme
	_backdrop(c, qq, th)
	_road(c, qq, th)
	_tree(c)
	_racer(c, race.bot, false, qq, th)
	_racer(c, race.player, true, qq, th)

func _backdrop(c: Node2D, qq: int, th: String) -> void:
	var ry := H * 0.435
	var bw := W * 1.08
	var prog := clampf(cam / (race.dist + 30.0), 0.0, 1.0)
	var maxs := (bw - W) / 2.0
	var shift := -maxs * (2.0 * prog - 1.0) * 0.9
	_tex(c, Art.gen("bd_%d" % scene_i), (W - bw) / 2.0 + shift, 0.0, bw, ry + 2.0)
	var cam_px := cam * rs()
	var fs := [0.03, 0.09, 0.24]
	for j in 3:
		var lt: Texture2D = Art.gen("layer_%d_%d" % [scene_i, j])
		if lt == null:
			continue
		var tw := float(lt.get_width())
		var lh := float(lt.get_height())
		var off := fposmod(cam_px * fs[j], tw)
		var x := -off
		while x < W:
			c.draw_texture(lt, Vector2(x, ry - lh))
			x += tw

func _road(c: Node2D, qq: int, th: String) -> void:
	var sc = G.scenes[scene_i]
	var ry := H * 0.435
	var rsc := rs()
	var cam_px := cam * rsc
	var m_end := cam + W / rsc
	var g := Color(sc.ground)
	_rect(c, 0, ry, W, H * 0.12, g.darkened(0.35))
	_rect(c, 0, ry + H * 0.12, W, H * 0.3, g)
	_rect(c, 0, ry + H * 0.42, W, H - ry - H * 0.42, g.lightened(0.1))
	var at: Texture2D = Art.gen("asph")
	var off := fposmod(cam_px, 256.0)
	var x := -off
	while x < W:
		var y := ry
		while y < H:
			c.draw_texture_rect(at, Rect2(x, y, 256, 256), false, Color(1, 1, 1, 0.55))
			y += 256.0
		x += 256.0
	# جمعیت
	var ct: Texture2D = Art.gen("crowd")
	var ch := float(ct.get_height())
	for seg in [[-9.0, 26.0], [race.dist - 24.0, race.dist + 22.0]]:
		var x0 := sx(seg[0])
		var x1 := sx(seg[1])
		if x1 < 0.0 or x0 > W:
			continue
		var offc := fposmod(cam_px * 0.995, 512.0)
		var tx := -offc + floorf((x0 + offc) / 512.0) * 512.0
		while tx < x1:
			var l := maxf(tx, maxf(x0, 0.0))
			var r := minf(tx + 512.0, minf(x1, W))
			if r > l:
				c.draw_texture_rect_region(ct, Rect2(l, ry - ch - 10.0, r - l, ch), Rect2(l - tx, 0, r - l, ch))
			tx += 512.0
	# نرده
	_rect(c, 0, ry - 15.0, W, 7.0, Color("#abb5c0"))
	_rect(c, 0, ry - 8.0, W, 2.0, Color(0, 0, 0, 0.25))
	var m := floorf(cam / 5.0) * 5.0
	while m < m_end + 5.0:
		var px := m * rsc - cam_px
		_rect(c, px - 2.0, ry - 14.0, 4.0, 14.0, Color("#3d4756"))
		_rect(c, px - 1.5, ry - 12.0, 3.0, 3.0, Color("#ff5a3c"))
		m += 5.0
	# حاشیه‌ی راه‌راه
	m = floorf(cam / 2.0) * 2.0
	while m < m_end + 2.0:
		var px := m * rsc - cam_px
		_rect(c, px, ry, 2.0 * rsc, 6.0, Color("#d94a3a") if (int(m / 2.0) & 1) == 1 else Color("#f1f1f1"))
		m += 2.0
	_rect(c, 0, ry + 6.0, W, 3.0, Color(0, 0, 0, 0.3))
	# تیر چراغ
	m = floorf(cam / 17.0) * 17.0
	while m < m_end + 17.0:
		var px := m * rsc - cam_px
		_rect(c, px - 2.0, ry - 44.0, 4.0, 30.0, Color("#8d99a8"))
		_rect(c, px - 2.0, ry - 44.0, 20.0, 3.0, Color("#8d99a8"))
		_rect(c, px + 12.0, ry - 41.0, 10.0, 4.0, Color("#fff2b0"))
		m += 17.0
	# خط‌ها
	_rect(c, 0, ry + H * 0.04, W, 3.0, Color(1, 1, 1, 0.85))
	_rect(c, 0, H * 0.935, W, 3.0, Color(1, 1, 1, 0.85))
	var mid_y := (lane_y(true) + lane_y(false)) / 2.0 + H * 0.035
	var d := 3.0 * rsc
	x = -fposmod(cam_px, 6.0 * rsc)
	while x < W:
		_rect(c, x, mid_y - 2.0, d, 4.0, Color(1, 1, 1, 0.9))
		x += 2.0 * d
	# ربر پرتاب
	var s0 := sx(0.0)
	var s1 := sx(45.0)
	if s1 > 0.0 and s0 < W:
		for ab in [[0.5, 0.62], [0.7, 0.82]]:
			_rect(c, s0 - 30.0, H * ab[0], (s1 - s0 + 30.0) * 0.6, H * (ab[1] - ab[0]), Color(0, 0, 0, 0.32))
	# رد لاستیک
	for mk in fx_marks:
		var mx := sx(mk.x)
		var my := H * 0.545 if mk.lane else H * 0.745
		if mx > -20.0 and mx < W + 20.0:
			var ww := maxf(2.0, mk.len * rsc)
			_rect(c, mx, my - 3.0, ww, 2.5, Color(0.04, 0.04, 0.04, 0.55))
			_rect(c, mx, my + 3.0, ww, 2.5, Color(0.04, 0.04, 0.04, 0.55))
	# نشانگر مسافت
	var mk2 := 100.0
	while mk2 < race.dist:
		var mx2 := sx(mk2)
		if mx2 > -60.0 and mx2 < W + 60.0:
			_rect(c, mx2 - 22.0, ry - 70.0, 44.0, 22.0, Color("#1b5fb5"))
			_rect(c, mx2 - 2.0, ry - 48.0, 4.0, 34.0, Color.WHITE)
			_text(c, Calc.fa_num(int(mk2)), mx2, ry - 59.0, int(maxf(12.0, H * 0.034)), Color.WHITE)
			_text(c, Calc.fa_num(int(mk2)) + "m", mx2, ry + H * 0.075, int(maxf(12.0, H * 0.034)), Color(1, 1, 1, 0.55))
		mk2 += 100.0
	# خط شروع
	var st_x := sx(0.0)
	if st_x > -40.0 and st_x < W + 40.0:
		_rect(c, st_x - 2.0, ry + 6.0, 4.0, H - ry, Color.WHITE)
	# خط پایان و سردر
	var fin_x := sx(race.dist)
	if fin_x > -80.0 and fin_x < W + 80.0:
		var cw := maxf(7.0, rsc * 0.35)
		var rows := int(ceil((H - ry) / cw))
		for r in rows:
			for i in 3:
				_rect(c, fin_x + (i - 1.5) * cw, ry + 6.0 + r * cw, cw, cw, Color.WHITE if ((r + i) & 1) == 1 else Color("#101010"))
		var tp := ry - H * 0.27
		_rect(c, fin_x - 2.2 * rsc, tp, 8.0, H * 0.27, Color("#cfd6df"))
		_rect(c, fin_x + 2.2 * rsc - 8.0, tp, 8.0, H * 0.27, Color("#cfd6df"))
		_rect(c, fin_x - 2.2 * rsc, tp - 6.0, 4.4 * rsc, 18.0, Color("#2c3644"))
		_rect(c, fin_x - 2.0 * rsc, tp + 12.0, 4.0 * rsc, H * 0.075, Color("#101a30"))
		var blink := int(t * 1000.0 / 180.0)
		for i in 10:
			_rect(c, fin_x - 2.0 * rsc + i * (4.0 * rsc / 10.0), tp + 12.0 + H * 0.075 - 4.0, 4.0 * rsc / 10.0 - 2.0, 4.0, Color("#fde047") if (i + blink) % 2 == 1 else Color("#ef4444"))
		_text(c, G.T("game.finishSign"), fin_x, tp + 12.0 + H * 0.05, int(maxf(13.0, H * 0.04)), Color("#fde047"))

func _tree(c: Node2D) -> void:
	var x := sx(0.0) - 34.0
	if x < -60.0:
		return
	var y0 := lane_y(true) - 70.0
	_rect(c, x - 3.0, y0, 6.0, H * 0.2, Color("#3b4352"))
	_rect(c, x - 14.0, y0 - 16.0, 28.0, 4.0 * 30.0 + 22.0, Color("#1d2330"))
	var tms := [0.0, 0.5, 1.0, 1.5]
	for i in 4:
		var on: bool = (race.phase == "tree" and race.tree_t >= tms[i]) or (race.phase == "racing" and (tms[i] < 1.5 or race.lights[3]))
		var col := Color("#22c55e") if i == 3 else Color("#fbbf24")
		c.draw_circle(Vector2(x, y0 + i * 30.0), 10.0, col if on else Color("#1a202b"))
		if on:
			c.draw_circle(Vector2(x - 2.0, y0 + i * 30.0 - 3.0), 3.5, Color(1, 1, 1, 0.9))

# ---------- ماشین ----------
func _car_info(k: String, color: String, px: float) -> Dictionary:
	var sp = Art.sprite(k, color)
	var wt: Texture2D = Art.wheel(k)
	if sp != null:
		return {"sp": sp, "g": CarMath.geometry(G.cmodel[k], px, sp.w, sp.h), "wt": wt}
	return {"sp": null, "g": CarMath.fallback_geometry(px), "wt": wt}

func _draw_body(c: Node2D, info: Dictionary, cx: float, gy: float, rot: float, blur: bool, pitch: float, alpha: float = 1.0) -> void:
	var g = info.g
	var sp = info.sp
	c.draw_set_transform(Vector2(cx, gy), pitch, Vector2.ONE)
	if sp != null:
		var mod: Color = sp.mod
		mod.a = alpha
		c.draw_texture_rect(sp.tex, Rect2(g.left, g.img_top, g.sw, g.sh), false, mod)
	else:
		c.draw_rect(Rect2(g.left, g.img_top, g.sw, g.sh * 0.9), Color("#8892a0"))
	var wR: float = g.wR
	var wt: Texture2D = info.wt
	for wx in [g.rwx, g.fwx]:
		var wc := Vector2(cx, gy) + Vector2(wx, g.wcy).rotated(pitch)
		c.draw_set_transform(wc, pitch + rot, Vector2.ONE)
		if wt != null:
			c.draw_texture_rect(wt, Rect2(-wR, -wR, wR * 2.0, wR * 2.0), false, Color(1, 1, 1, alpha))
		else:
			c.draw_circle(Vector2.ZERO, wR, Color("#0a0d14"))
		if blur and wt != null:
			c.draw_set_transform(wc, pitch + rot + 0.5, Vector2.ONE)
			c.draw_texture_rect(wt, Rect2(-wR, -wR, wR * 2.0, wR * 2.0), false, Color(1, 1, 1, 0.4 * alpha))
	_reset(c)

func _racer(c: Node2D, r: Racer, is_top: bool, qq: int, th: String) -> void:
	var rsc := rs()
	var px: float = rsc * float(r.car["len"]) * 1.02
	var x := sx(r.dist) + px * 0.5
	var gy := lane_y(is_top) + px * 0.12
	var pitch := r.pitch
	var rot := fposmod(r.dist / G.WHEEL_R, TAU)
	var info := _car_info(r.key, r.color, px)
	var g = info.g
	var sp = info.sp
	# سایه
	_tex(c, Art.gen("dark"), x - px * 0.58, gy + 3.0 - px * 0.58 * 0.11, px * 1.16, px * 1.16 * 0.22, Color(0, 0, 0, 0.5))
	# انعکاس
	if qq >= 1 and sp != null and sp.refl != null:
		var rm := Color(sp.mod)
		c.draw_texture_rect(sp.refl, Rect2(x + g.left, gy + 1.0 - g.below, g.sw, g.sh * 0.5), false, rm)
	_draw_body(c, info, x, gy, rot, r.v > 14.0, pitch)
	var E: Vector2 = Vector2(g.exh).rotated(pitch)
	var RW: Vector2 = Vector2(g.rw).rotated(pitch)
	var TL: Vector2 = Vector2(g.tail).rotated(pitch)
	r.fx = {"ex": x + E.x, "ey": gy + E.y, "rwx": x + RW.x, "rwy": gy + RW.y, "px": px, "x": x, "gy": gy, "pitch": pitch, "tail": Vector2(x + TL.x, gy + TL.y)}
	if g.has("exh2"):
		var E2: Vector2 = Vector2(g.exh2).rotated(pitch)
		r.fx["ex2"] = x + E2.x
		r.fx["ey2"] = gy + E2.y
	if r.is_bot:
		_text(c, r.bot_name, x, gy + g.top - 16.0, 12, Color(1, 1, 1, 0.8))
	if r.fin_t != null:
		_text(c, "FINISH", x, gy + g.top - 30.0, 12, Color("#ffe14d"))
	if edit:
		for pt in [g.exh, g.get("exh2", null), Vector2(g.rwx, g.wcy), Vector2(g.fwx, g.wcy)]:
			if pt == null:
				continue
			var o: Vector2 = Vector2(pt).rotated(pitch)
			c.draw_line(Vector2(x + o.x - 10.0, gy + o.y), Vector2(x + o.x + 10.0, gy + o.y), Color("#ff3b3b"), 2.0)
			c.draw_line(Vector2(x + o.x, gy + o.y - 10.0), Vector2(x + o.x, gy + o.y + 10.0), Color("#ff3b3b"), 2.0)

# ---------- لایه‌ی افزایشی (شعله، درخشش، ذرات) ----------
func _draw_add(c: Node2D) -> void:
	if race == null:
		return
	var qq := quality()
	var th: String = G.scenes[scene_i].theme
	var rsc := rs()
	var cam_px := cam * rsc
	var ry := H * 0.435
	if qq >= 1:
		var al: float = {"city": 0.32, "snow": 0.4, "desert": 0.5, "forest": 0.32}[th]
		_glow(c, "glowW", W * 0.84, ry * 0.2, maxf(W, H) * 0.9, Color(1, 0.9, 0.7, al))
		var m := floorf(cam / 17.0) * 17.0
		while m < cam + W / rsc + 17.0:
			var px := m * rsc - cam_px
			_glow(c, "glowO", px + 22.0, ry - 41.0, 38.0, Color(1, 0.8, 0.4, 0.5))
			m += 17.0
	# چراغ‌های ترافیک
	var x := sx(0.0) - 34.0
	var y0 := lane_y(true) - 70.0
	var tms := [0.0, 0.5, 1.0, 1.5]
	for i in 4:
		var on: bool = (race.phase == "tree" and race.tree_t >= tms[i]) or (race.phase == "racing" and (tms[i] < 1.5 or race.lights[3]))
		if on:
			_glow(c, "glowO", x, y0 + i * 30.0, 48.0, Color(1, 0.8, 0.4, 1))
	# ذرات افزایشی
	for o in fx_list:
		if not o.add:
			continue
		var k: float = 1.0 - o.life / o.max
		var s: float = o.s0 + (o.s1 - o.s0) * k
		var a: float = o.a0 * (1.0 - k)
		_glow(c, o.spr, o.x * rsc - cam_px, o.y, s, Color(1, 1, 1, maxf(0.0, a)))
	for r in [race.bot, race.player]:
		_flames(c, r)
	# خطوط سرعت
	var p := race.player
	var f := clampf((p.v - 22.0) / 40.0, 0.0, 1.0) + (0.35 if p.fl > 0.3 else 0.0)
	if qq >= 1 and f > 0.02:
		for s in fx_speed:
			c.draw_line(Vector2(s.x, s.y), Vector2(s.x + s.l * (0.6 + f), s.y), Color(1, 1, 1, s.a * f), 1.5)

func _flames(c: Node2D, r: Racer) -> void:
	var f = r.fx
	if f.is_empty():
		return
	var px: float = f.px
	var ang: float = PI + float(f.pitch)
	# نیترو: دقیقاً از اگزوز
	if r.fl > 0.02 and r.v > 1.5:
		var ln: float = px * (0.55 + minf(0.5, r.v / 60.0))
		var wd: float = px * 0.08
		var pts := [Vector2(f.ex, f.ey)]
		if f.has("ex2"):
			pts.append(Vector2(f.ex2, f.ey2))
		for pt in pts:
			c.draw_set_transform(pt, ang, Vector2.ONE)
			var fl := 0.9 + randf() * 0.2
			var L: float = ln * r.fl * fl
			var w: float = wd * (0.6 + 0.4 * r.fl)
			_teardrop(c, L, w, FLAME.outer, 0.7)
			_teardrop(c, L * 0.72, w * 0.62, FLAME.mid, 0.95)
			_teardrop(c, L * 0.4, w * 0.3, FLAME.core, 1.0)
			_reset(c)
			_glow(c, "glowB", pt.x, pt.y, wd * 4.2)
		_glow(c, "glowB", f.ex - ln * 0.4, f.gy + 2.0, ln * 1.4, Color(1, 1, 1, 0.35 * r.fl))
	# بک‌فایر / ریدلاین
	if r.pop_t > 0.0 or (r.limiter and randf() < 0.45):
		var I: float = r.pop_t / 0.16 if r.pop_t > 0.0 else 0.5 + randf() * 0.5
		var pts2 := [Vector2(f.ex, f.ey)]
		if f.has("ex2"):
			pts2.append(Vector2(f.ex2, f.ey2))
		for pt in pts2:
			c.draw_set_transform(pt, ang + (randf() - 0.5) * 0.2, Vector2.ONE)
			var L2: float = px * 0.28 * I * (0.7 + randf() * 0.5)
			_teardrop(c, L2, px * 0.28 * 0.12 * I * 1.1, FLAME.pop, 1.0)
			_reset(c)
			_glow(c, "glowO", pt.x, pt.y, px * 0.28 * 0.3 * I)
	# چراغ ترمز
	if r.braking or (r.launched and r.thr < 0.05 and r.fin_t == null and race.phase == "racing" and not r.is_bot):
		var s: float = px * (0.16 if r.braking else 0.09)
		_glow(c, "glowR", f.tail.x, f.tail.y, s)

# ---------- لایه‌ی بالایی ----------
func _draw_top(c: Node2D) -> void:
	if race == null:
		return
	var th: String = G.scenes[scene_i].theme
	var qq := quality()
	var p := race.player
	# ذرات عادی (دود)
	var rsc := rs()
	var cam_px := cam * rsc
	for o in fx_list:
		if o.add:
			continue
		var k: float = 1.0 - o.life / o.max
		var s: float = o.s0 + (o.s1 - o.s0) * k
		var a: float = o.a0 * minf(1.0, (1.0 - k) * 1.4)
		var pos := Vector2(o.x * rsc - cam_px, o.y) * world.scale + world.position
		_tex(c, Art.gen(o.spr), pos.x - s / 2.0, pos.y - s / 2.0, s, s, Color(1, 1, 1, maxf(0.0, a)))
	if qq >= 1:
		for a2 in fx_amb:
			if th == "snow":
				c.draw_circle(Vector2(a2.x, a2.y), a2.s, Color(1, 1, 1, minf(1.0, 0.5 + a2.s * 0.2)))
			elif th == "desert":
				c.draw_line(Vector2(a2.x, a2.y), Vector2(a2.x + 40.0 * a2.v + 20.0, a2.y + 2.0), Color(1, 0.92, 0.75, 0.25), 1.5)
			else:
				c.draw_circle(Vector2(a2.x, a2.y), a2.s * 0.9, Color(1, 0.97, 0.69, 0.4))
		var tint: Color = {"city": Color(1, 0.92, 0.78, 0.07), "snow": Color(0.67, 0.78, 1, 0.08), "desert": Color(1, 0.63, 0.24, 0.1), "forest": Color(0.75, 1, 0.78, 0.05)}[th]
		_rect(c, 0, 0, W, H, tint)
	c.draw_texture_rect(Art.gen("vig"), Rect2(0, 0, W, H), false)
	if race.flash > 0.0:
		_rect(c, 0, 0, W, H, Color(1, 1, 1, 0.5 * race.flash))
	if p.fl > 0.05:
		_rect(c, 0, 0, W, H, Color(0, 0.55, 1, 0.12 * p.fl))
	_gauge(c, p)
	_hints(c, p)

func _draw_top_add(c: Node2D) -> void:
	pass

func _gauge(c: Node2D, p: Racer) -> void:
	var c0 = p.car
	var R := maxf(38.0, minf(H * 0.165, W * 0.085))
	var cx := W * 0.5
	var cy := H - R * 0.9 - 12.0
	var a0 := PI * 0.85
	var span := PI * 1.3
	var max_r: float = c0.redline + 700.0
	var face: Texture2D = Art.gen("gauge_" + p.key)
	if face != null:
		c.draw_texture_rect(face, Rect2(cx - R * 1.3, cy - R * 1.3, R * 2.6, R * 2.6), false)
	var shift_now: bool = p.rpm >= c0.redline * 0.94 and p.gear < c0.gears and p.fin_t == null and race.phase == "racing"
	var n := 9
	var lit := clampi(int(roundf((p.rpm / c0.redline - 0.62) / 0.38 * n)), 0, n)
	var blink: bool = shift_now and (int(t * 1000.0 / 90.0) % 2) == 1
	for i in n:
		var on: bool = blink or i < lit
		var col := Color("#60a5fa") if blink else (Color("#22c55e") if i < 3 else (Color("#facc15") if i < 6 else Color("#ef4444")))
		var lx := cx + (i - (n - 1) / 2.0) * R * 0.2
		var ly := cy - R * 1.36
		c.draw_circle(Vector2(lx, ly), R * 0.075, col if on else Color("#1e293b"))
	var rp := minf(1.0, p.rpm / max_r)
	var arc_col := Color("#ff6b6b") if p.rpm > c0.redline else Color("#43e6ae")
	if rp > 0.01:
		c.draw_arc(Vector2(cx, cy), R, a0, a0 + span * rp, 48, arc_col, maxf(1.5, R * 0.035), true)
	rpm_show = p.rpm if rpm_show < 0.0 else rpm_show + (p.rpm - rpm_show) * 0.4
	var na := a0 + span * minf(1.0, rpm_show / max_r)
	var d := Vector2(cos(na), sin(na))
	var nrm := Vector2(-d.y, d.x)
	var ctr := Vector2(cx, cy)
	c.draw_colored_polygon(PackedVector2Array([ctr + d * R * 0.86, ctr - d * R * 0.12 + nrm * R * 0.03, ctr - d * R * 0.12 - nrm * R * 0.03]), Color("#ff4d4d"))
	c.draw_circle(ctr, R * 0.12, Color("#d5dbe3"))
	_text(c, Calc.fa_num(p.gear), cx, cy + R * 0.36, int(maxf(15.0, R * 0.44)), Color("#fde047"))
	_text(c, Calc.fa_num(int(roundf(p.v * 3.6))) + " " + G.T("unit.kmh"), cx, cy + R * 0.72, int(maxf(11.0, R * 0.24)), Color("#43e6ae"))
	var bw := R * 1.5
	var bx := cx - bw / 2.0
	var by := cy + R * 0.98
	var fr := clampf(p.nitro / p.st.nitroCap, 0.0, 1.0)
	_rect(c, bx - 1.0, by - 1.0, bw + 2.0, 8.0, Color("#0b1424"))
	_rect(c, bx, by, bw * fr, 6.0, Color("#22d3ee") if p.nitro_on else Color("#38bdf8"))

func _hints(c: Node2D, p: Racer) -> void:
	var s := ""
	if race.phase == "staging":
		s = G.T("game.hintStaging", {"rpm": Calc.fa_num(int(G.LAUNCH_LIMIT))})
	elif race.phase == "tree":
		s = G.T("game.hintTree")
	elif race.phase == "racing" and not p.launched:
		s = G.T("game.hintNow")
	elif race.phase == "racing" and p.launched and p.fin_t == null:
		s = G.T("game.left", {"m": Calc.fa1(maxf(0.0, race.dist - p.dist))})
	if s != "":
		_text(c, s, W / 2.0, H * 0.29, 14, Color(1, 1, 1, 0.93))

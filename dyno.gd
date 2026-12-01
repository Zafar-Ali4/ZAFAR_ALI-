class_name Dyno
extends RefCounted

var on := true
var rpm := 0.0
var thr := 0.0
var auto := false
var auto_t := 0.0
var peak_hp := 0.0
var peak_nm := 0.0
var peak_hp_rpm := 0.0
var peak_nm_rpm := 0.0
var rot := 0.0
var t := 0.0
var done := false

static func tq(c, r: float) -> float:
	return maxf(0.35, 1.0 - pow((r / c.redline - 0.72) / 0.55, 2.0))

func hp(r: float, th: float) -> float:
	var k: String = G.profile.sel()
	var S = Calc.eff_stats(k, G.profile.car_upg(k))
	if th <= 0.04:
		return 0.0
	return S.power / 746.0 * tq(G.cars[k], r) * (0.12 + 0.88 * th)

static func nm(h: float, r: float) -> float:
	return h * 7123.0 / r if r > 300.0 else 0.0

func start_auto() -> bool:
	if not on:
		return false
	auto = true
	auto_t = 0.0
	peak_hp = 0.0
	peak_nm = 0.0
	done = false
	return true

func step(dt: float) -> Array:
	var k: String = G.profile.sel()
	var c = G.cars[k]
	t += dt
	if auto:
		auto_t += dt
		thr = minf(1.0, auto_t / 0.5)
		if rpm >= c.redline * 0.985 or auto_t > 16.0:
			auto = false
			thr = 0.0
			done = true
	var target: float = 900.0 + thr * (c.redline - 900.0) if on else 0.0
	var up: float = (2300.0 if thr > 0.04 else 1800.0) * (0.5 + 0.5 * thr)
	var dn := 2800.0
	var d := target - rpm
	rpm += maxf(-dn * dt, minf(up * dt, d * minf(1.0, dt * 3.5)))
	if not on and rpm < 30.0:
		rpm = 0.0
	if rpm > c.redline:
		rpm = c.redline - randf() * 70.0
	var h := hp(rpm, thr) if on else 0.0
	var n := nm(h, rpm)
	if on and thr > 0.9 and rpm > 1200.0:
		if h > peak_hp:
			peak_hp = h
			peak_hp_rpm = rpm
		if n > peak_nm:
			peak_nm = n
			peak_nm_rpm = rpm
	rot += rpm / (c.ratios[2] * c["final"]) / 60.0 * PI * 2.0 * dt * 0.4
	return [h, n]

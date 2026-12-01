class_name Calc
extends RefCounted
## محاسبات خالص (مشخصات مؤثر ماشین، دور موتور، ربات‌ها)

static func zero_upg() -> Dictionary:
	var u := {}
	for k in G.upg:
		u[k] = 0
	return u

static func eff_stats(k: String, upg: Dictionary) -> Dictionary:
	var c = G.cars[k]
	var power: float = c.hp * 746.0 * (1.0 + 0.08 * upg.engine + 0.07 * upg.turbo)
	var mass: float = c.mass * (1.0 - 0.028 * upg.weight)
	var vmax: float = (c.vmaxKmh / 3.6) * (1.0 + 0.02 * (upg.engine + upg.turbo))
	return {
		"power": power, "mass": mass, "vmax": vmax,
		"grip": c.grip * (1.0 + 0.07 * upg.tire),
		"shift": maxf(0.10, 0.40 - 0.045 * upg.gearbox),
		"nitroCap": 100.0 + 30.0 * upg.nitro,
		"nitroF": 8000.0 * (1.0 + 0.12 * upg.nitro),
		"drag": power / pow(vmax, 3.0),
	}

static func est_0100(k: String, upg: Dictionary) -> float:
	var s = eff_stats(k, upg)
	var v := 0.0
	var t := 0.0
	while v < 27.7 and t < 60.0:
		var F: float = s.power * 0.85 / maxf(v, 1.2)
		var a: float = minf(F, 8000.0) / s.mass
		t += 0.05
		v += a * 0.05
	return t

static func rpm_at(v: float, gear: int, c) -> float:
	return v / (2.0 * PI * G.WHEEL_R) * c.ratios[gear - 1] * c["final"] * 60.0

static func bot_upg(pk_upg: Dictionary, diff) -> Dictionary:
	var sum := 0.0
	for k in G.upg:
		sum += pk_upg.get(k, 0)
	var avg: float = sum / float(G.upg.size())
	var f := 1.0
	if diff.key == "easy":
		f = 0.5
	elif diff.key == "normal":
		f = 0.8
	var lvl := int(clampf(roundf(avg * f), 0.0, 5.0))
	var u := {}
	for k in G.upg:
		u[k] = lvl
	return u

static func pick_bot_car(pk: String, pk_upg: Dictionary) -> String:
	var ps = eff_stats(pk, pk_upg)
	var pr: float = ps.power / ps.mass
	var pool := []
	for k in G.car_keys:
		if k == pk:
			continue
		var s = eff_stats(k, zero_upg())
		pool.append([absf(s.power / s.mass - pr), k])
	pool.sort_custom(func(a, b): return a[0] < b[0])
	var n := mini(3, pool.size())
	return pool[randi() % n][1]

static func fa_num(n) -> String:
	var s := str(n)
	var out := ""
	for ch in s:
		if ch >= "0" and ch <= "9":
			out += "۰۱۲۳۴۵۶۷۸۹"[int(ch)]
		elif ch == ".":
			out += "٫"
		else:
			out += ch
	return out

static func fa1(x: float) -> String:
	return fa_num("%.1f" % x)

static func fa2(x: float) -> String:
	return fa_num("%.2f" % x)

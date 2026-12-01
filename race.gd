class_name Race
extends RefCounted
## مسابقه (بدون UI). هر فریم: race.update(dt) و بعد race.pop_events()

var diff
var dist := 200.0
var dist_cfg
var scene := 0
var player: Racer
var bot: Racer
var phase := "staging"
var elapsed := 0.0
var pre_t := 0.0
var tree_t := 0.0
var green_t := 0.0
var react_p = null
var shake := 0.0
var timeout := 0.0
var result_shown := false
var fin_at = null
var bot_fin_at = null
var flash := 0.0
var gas_pressed_at := -1.0
var lights := [false, false, false, false]
var events := []
var result = null
# ورودی‌ها
var in_gas := false
var in_shift := false
var in_nitro := false
var _shift_prev := false
var _acc := 0.0

func _init(dist_index: int, diff_index: int, scene_index: int) -> void:
	diff = G.diffs[diff_index]
	dist_cfg = G.dists[dist_index]
	dist = float(dist_cfg.m)
	scene = scene_index
	var pk: String = G.profile.sel()
	var pu = G.profile.car_upg(pk)
	var bk := Calc.pick_bot_car(pk, pu)
	player = Racer.new(pk, false, diff, pu)
	bot = Racer.new(bk, true, diff, Calc.bot_upg(pu, diff))
	emit("msg", G.T("game.hintStart"), false, 3200)

func emit(a, b = null, c = null, d = null) -> void:
	events.append([a, b, c, d])

func pop_events() -> Array:
	var e := events
	events = []
	return e

func request_shift(r: Racer) -> void:
	if r == null or r.is_bot:
		return
	if phase != "racing" or r.fin_t != null or r.blew:
		return
	if r.shift_t > 0.0:
		return
	var c = r.car
	if r.gear >= c.gears:
		emit("msg", G.T("game.lastGear"), false, 900)
		return
	r.shift_t = r.st.shift
	var near_red: bool = r.rpm > c.redline * 0.94
	var perfect: bool = r.rpm >= c.redline * 0.965 and r.rpm <= c.redline * 1.0
	emit("sfx", "shiftPerfect" if perfect else "shift")
	if r.rpm > c.redline * 0.7:
		r.pop_t = 0.16
		emit("pop", 1.0 if perfect else 0.7)
	if perfect:
		r.perfect_t = 1.0
		emit("msg", G.T("game.perfectShift"), false, 900)
	elif near_red:
		emit("msg", G.T("game.shifted"), false, 600)

func bot_control(r: Racer, dt: float) -> void:
	var c = r.car
	if phase == "staging":
		r.thr = 0.4
		return
	if phase == "tree":
		r.thr = 0.5
		return
	if phase != "racing":
		r.thr = 0.0
		return
	if r.fin_t != null:
		r.thr = 0.0
		r.nitro_on = false
		return
	if not r.launched:
		r.thr = 0.55
		return
	r.thr = 1.0
	if r.gear < c.gears and r.rpm >= c.redline * r.shift_at and r.shift_t <= 0.0:
		r.shift_t = r.st.shift + r.shift_extra
		r.pop_t = 0.14
		emit("popBot")
	r.nitro_on = r.nitro > 0.0 and r.v > 12.0 and r.st.nitroF > 0.0 and diff.key != "easy"

static func rev_to(r: Racer, target: float, dt: float, k: float = 3.0, down_rate: float = 3200.0) -> void:
	var d := target - r.rpm
	var sm := d * minf(1.0, dt * k)
	var up := 4200.0 * dt
	var dn := down_rate * dt
	r.rpm += maxf(-dn, minf(up, sm))

func step_racer(r: Racer, dt: float) -> void:
	var c = r.car
	if r.fin_t != null or r.blew:
		r.thr = 0.0
		r.nitro_on = false
	r.pop_t = maxf(0.0, r.pop_t - dt)
	r.fl += ((1.0 if r.flame != 0 else 0.0) - r.fl) * minf(1.0, dt * (18.0 if r.flame != 0 else 10.0))

	if r.is_bot and phase == "racing" and not r.launched and elapsed - green_t >= r.react:
		r.launched = true
	if (not r.is_bot) and phase == "racing" and not r.launched and in_gas:
		r.launched = true
		if r.rpm >= G.LAUNCH_LIMIT - 250.0 and r.rpm <= G.LAUNCH_LIMIT + 450.0:
			r.perfect_t = 1.2
			emit("msg", G.T("game.perfectLaunch"), false, 1100)
			emit("sfx", "launch")
			shake = 6.0
	if not r.launched:
		var lim: float = (c.redline + 300.0) if phase == "racing" else minf(G.LAUNCH_LIMIT, c.redline * 0.62)
		var target: float = 900.0 + r.thr * (lim - 900.0)
		rev_to(r, target, dt, 3.4)
		r.v = 0.0
		r.dist = maxf(0.0, r.dist)
		r.spinning = false
		r.acc = 0.0
		if r.is_bot and (phase == "staging" or phase == "tree"):
			var t2: float = 900.0 + 0.55 * (minf(G.LAUNCH_LIMIT, c.redline * 0.62) - 900.0) * (1.0 if phase == "tree" else 0.7)
			rev_to(r, t2, dt, 3.4)
		return
	if phase != "racing":
		return

	# بعد از خط پایان: ترمز + دور موتور به سمت آرام
	if r.fin_t != null and not r.blew:
		r.v = maxf(0.0, r.v - G.FINISH_BRAKE * dt)
		r.dist += r.v * dt
		r.braking = r.v > 0.5
		r.spinning = false
		r.acc = -G.FINISH_BRAKE
		rev_to(r, maxf(950.0, Calc.rpm_at(r.v, r.gear, c)), dt, 4.0, 4500.0)
		r.limiter = false
		return

	if (not r.is_bot) and gas_pressed_at < 0.0 and in_gas:
		gas_pressed_at = elapsed

	var P: float = r.st.power
	var tq := maxf(0.35, 1.0 - pow((r.rpm / c.redline - 0.72) / 0.55, 2.0))
	var F: float = P * tq * r.thr / maxf(r.v, 1.2)
	if r.rpm >= c.redline:
		F *= 0.12
	var Fni := 0.0
	if r.nitro_on and r.nitro > 0.0:
		Fni = r.st.nitroF
		r.nitro = maxf(0.0, r.nitro - 25.0 * dt)
		r.flame = 1
	else:
		r.flame = 0
	if r.shift_t > 0.0:
		r.shift_t -= dt
		var tg := Calc.rpm_at(maxf(r.v, 0.5), mini(c.gears, r.gear + 1), c)
		rev_to(r, tg, dt, 7.0, 9000.0)
		if r.shift_t <= 0.0:
			r.gear = mini(c.gears, r.gear + 1)
		F = 0.0
		Fni = 0.0
		r.spinning = false
	var Fmax: float = r.st.mass * 9.81 * r.st.grip * (0.92 if r.v < 5.0 else 1.0)
	var Ftot := F + Fni
	r.spinning = false
	if Ftot > Fmax:
		if r.tc:
			Ftot = Fmax * 0.97
		else:
			r.spinning = true
			Ftot = Fmax * (0.72 + randf() * 0.1)
			if (not r.is_bot) and r.v < 8.0 and randf() < 0.08:
				emit("msg", G.T("game.wheelspin"), true, 700)
	if r.perfect_t > 0.0:
		Ftot *= 1.18
		r.perfect_t -= dt

	var driven := Calc.rpm_at(maxf(r.v, 0.01), r.gear, c)
	if r.spinning or r.shift_t > 0.0:
		pass
	elif driven > r.rpm:
		r.rpm = driven
	elif r.gear == 1 and r.v < 9.0:
		rev_to(r, 900.0 + r.thr * (c.redline + 300.0), dt, 2.6)
	else:
		rev_to(r, driven, dt, 14.0, 9000.0)
	if (not r.spinning) and r.shift_t <= 0.0:
		r.rpm = maxf(r.rpm, driven)
	if r.shift_t <= 0.0 and r.rpm > driven:
		r.rpm = minf(r.rpm, maxf(driven, c.redline * 1.02))
	if r.is_bot and r.rpm > c.redline + 140.0:
		r.rpm = c.redline + 140.0
	r.limiter = (r.rpm >= c.redline * 0.995 and r.thr > 0.5 and r.shift_t <= 0.0)
	if (not r.is_bot) and r.thr > 0.4 and r.rpm >= c.redline * 0.985 and r.gear < c.gears and r.shift_t <= 0.0:
		emit("msg", G.T("game.shiftNow"), true, 300)
	if (not r.is_bot) and r.rpm > c.redline * 1.12 and r.thr > 0.4:
		r.over_t += dt
		if r.over_t > 1.8:
			r.blew = true
			emit("sfx", "blow")
			emit("msg", G.T("game.blown"), true, 2500)
			shake = 14.0
	else:
		r.over_t = maxf(0.0, r.over_t - dt * 2.0)

	var rr: float = r.st.mass * 9.81 * 0.012
	var Fd: float = r.st.drag * r.v * r.v
	var a: float = (Ftot - Fd - rr) / r.st.mass
	r.acc = a
	r.v = maxf(0.0, r.v + a * dt)
	r.dist += r.v * dt

	if r.t60 == null and r.dist >= 18.288:
		r.t60 = (elapsed - green_t) * 1000.0
	if r.dist >= dist and r.fin_t == null:
		r.fin_t = (elapsed - green_t) * 1000.0
		r.thr = 0.0
		r.nitro_on = false
		r.flame = 0
		if not r.is_bot:
			flash = 1.0
			emit("msg", G.T("game.finished"), false, 1500)
			emit("sfx", "finish")

func sim(dt: float) -> void:
	var p := player
	var b := bot
	if phase == "staging":
		pre_t += dt
		p.thr = 1.0 if in_gas else 0.0
		b.thr = 0.0
		step_racer(p, dt)
		step_racer(b, dt)
		if pre_t > 1.4:
			phase = "tree"
			tree_t = -(0.5 + randf() * 1.3)
		return
	if phase == "tree":
		tree_t += dt
		p.thr = 1.0 if in_gas else 0.0
		step_racer(p, dt)
		step_racer(b, dt)
		var times := [0.0, 0.5, 1.0]
		for i in 3:
			if not lights[i] and tree_t >= times[i]:
				lights[i] = true
				emit("sfx", "count")
		if not lights[3] and tree_t >= 1.5:
			lights[3] = true
			phase = "racing"
			green_t = elapsed
			if in_gas and gas_pressed_at < 0.0:
				gas_pressed_at = elapsed
			emit("msg", G.T("game.go"), false, 900)
			emit("sfx", "go")
		return
	if phase != "racing":
		return
	elapsed += dt
	timeout += dt
	flash = maxf(0.0, flash - dt * 2.2)
	p.thr = 1.0 if (in_gas and p.fin_t == null) else 0.0
	var was_n := p.nitro_on
	p.nitro_on = in_nitro and p.nitro > 0.0 and p.launched and p.fin_t == null
	if p.nitro_on and not was_n:
		emit("nitroKick")
	if in_shift and not _shift_prev:
		_shift_prev = true
		request_shift(p)
	elif not in_shift:
		_shift_prev = false
	bot_control(b, dt)
	step_racer(p, dt)
	step_racer(b, dt)
	shake = maxf(0.0, shake - dt * 20.0)
	if gas_pressed_at >= 0.0 and react_p == null:
		react_p = maxf(0.0, gas_pressed_at - green_t)
	if p.fin_t != null and fin_at == null:
		fin_at = elapsed
	if b.fin_t != null and bot_fin_at == null:
		bot_fin_at = elapsed
	var both: bool = p.fin_t != null and b.fin_t != null
	var end := false
	if p.blew:
		end = true
	elif fin_at != null:
		var w: float = elapsed - fin_at
		end = (w >= 1.1) or (both and w >= 0.7)
	elif b.fin_t != null and elapsed - bot_fin_at > 2.6:
		end = true
	if timeout > 60.0:
		end = true
	if end:
		finish()

func update(frame_dt: float) -> void:
	if phase != "staging" and phase != "tree" and phase != "racing":
		return
	_acc += minf(0.05, frame_dt)
	while _acc >= G.STEP and (phase == "staging" or phase == "tree" or phase == "racing"):
		sim(G.STEP)
		_acc -= G.STEP

func proj_time(r: Racer) -> Array:
	if r.fin_t != null:
		return [r.fin_t, false]
	if r.v < 2.0:
		return [null, true]
	return [elapsed * 1000.0 + (dist - r.dist) / r.v * 1000.0 * 1.03, true]

func finish() -> void:
	if result_shown:
		return
	result_shown = true
	phase = "result"
	var p := player
	var b := bot
	var bt := proj_time(b)
	var pt := proj_time(p)
	var win: bool = (not p.blew) and p.fin_t != null and (b.fin_t == null or p.fin_t <= b.fin_t)
	var prize := int(roundf(float(dist_cfg.win) * float(diff.mult))) if win else 60
	var new_best := false
	if p.fin_t != null:
		var key := str(int(dist))
		var prev = G.profile.data.best.get(key)
		if prev == null or p.fin_t < float(prev):
			G.profile.data.best[key] = int(roundf(p.fin_t))
			new_best = true
			prize += 200
	G.profile.add_coins(prize)
	emit("sfx", "win" if win else "lose")
	emit("silence")
	result = {"win": win, "blown": p.blew, "player": pt, "bot": bt, "react": react_p, "t60": p.t60, "new_best": new_best, "prize": prize}
	emit("result", result)

class_name AudioMgr
extends Node
## صدا: موتور نمونه‌محور (کراس‌فید توان-برابر بین لایه‌های دور + گام) + افکت‌ها + موزیک

var eng_vol := 0.7
var sfx_vol := 0.8
var sets := {}
var pv: Voice
var bv: Voice
var sfx_cache := {}
var nl: AudioStreamPlayer = null
var bgm: AudioStreamPlayer = null

class Voice:
	extends RefCounted
	var mgr
	var bus_bot := false
	var def = null
	var on := []
	var off := []
	var running := false
	var thr_s := 0.0

	func _init(m, bot: bool) -> void:
		mgr = m
		bus_bot = bot

	func set_def(d) -> void:
		stop_sources()
		def = d

	func _mk(arr: Array) -> Array:
		var res := []
		for L in arr:
			var p := AudioStreamPlayer.new()
			p.stream = L.stream
			p.volume_db = -80.0
			mgr.add_child(p)
			res.append({"p": p, "base": L.gain * def.gain})
		return res

	func start_sources() -> void:
		if def == null:
			return
		on = _mk(def.on)
		off = _mk(def.off)
		running = true

	func stop_sources() -> void:
		for l in on + off:
			l.p.stop()
			l.p.queue_free()
		on = []
		off = []
		running = false

	func silence() -> void:
		if running:
			stop_sources()

	func apply(layers: Array, defs: Array, rpm: float, mult: float, master: float) -> void:
		var W := AudioMgr.weights(defs, rpm)
		var hit := {}
		for w in W:
			hit[w[0]] = w
		for i in layers.size():
			var l = layers[i]
			var tv := 0.0
			var rate := 1.0
			if hit.has(i):
				tv = hit[i][1] * mult * l.base * master
				rate = hit[i][2]
			var p: AudioStreamPlayer = l.p
			if tv > 0.001:
				p.volume_db = linear_to_db(minf(tv, 1.5))
				p.pitch_scale = rate
				if not p.playing:
					p.play()
			elif p.playing:
				p.stop()

	func update(rpm: float, thr: float, limiter: bool, vol_mul: float) -> void:
		if rpm < 120.0 or def == null:
			silence()
			return
		if not running:
			start_sources()
		var master: float = mgr.eng_vol * float(G.sound_cfg.get("engineGain", 1.0)) * (0.55 if bus_bot else 1.0) * clampf(vol_mul, 0.0, 1.5)
		thr_s += (clampf(thr, 0.0, 1.0) - thr_s) * 0.2
		var w_on := sin(thr_s * PI / 2.0)
		var w_off := cos(thr_s * PI / 2.0)
		var has_off: bool = off.size() > 0
		var duck := 1.0
		if limiter:
			duck = 0.45 if (int(Time.get_ticks_msec() / 31) % 2) == 1 else 1.0
		apply(on, def.on, rpm, (w_on if has_off else (w_on + 0.55 * w_off)) * duck, master)
		if has_off:
			apply(off, def.off, rpm, w_off * duck, master)

static func weights(L: Array, rpm: float) -> Array:
	var n := L.size()
	if n == 0:
		return []
	if rpm <= L[0].rpm:
		return [[0, 1.0, clampf(rpm / L[0].rpm, 0.55, 1.6)]]
	if rpm >= L[n - 1].rpm:
		return [[n - 1, 1.0, clampf(rpm / L[n - 1].rpm, 0.6, 1.5)]]
	var j := 0
	while j < n - 2 and rpm >= L[j + 1].rpm:
		j += 1
	var t: float = (rpm - L[j].rpm) / (L[j + 1].rpm - L[j].rpm)
	return [[j, cos(t * PI / 2.0), clampf(rpm / L[j].rpm, 0.55, 1.6)],
			[j + 1, sin(t * PI / 2.0), clampf(rpm / L[j + 1].rpm, 0.55, 1.6)]]

func _ready() -> void:
	pv = Voice.new(self, false)
	bv = Voice.new(self, true)
	apply_volumes()

func apply_volumes() -> void:
	eng_vol = float(G.profile.prefs.get("eng", 70)) / 100.0
	sfx_vol = float(G.profile.prefs.get("sfx", 80)) / 100.0
	apply_music()

# ---------- تعریف صدای هر ماشین ----------
static func _num_from(name: String) -> int:
	var re := RegEx.new()
	re.compile("(\\d{3,5})")
	var m := re.search(name)
	return int(m.get_string(1)) if m else 0

func _norm(arr: Array, dir_: String) -> Array:
	var out := []
	for e in arr:
		var f := ""
		var rpm := 0
		var gain := 1.0
		if e is String:
			f = e
		elif e is Array:
			f = e[0]
			rpm = int(e[1]) if e.size() > 1 else 0
			gain = float(e[2]) if e.size() > 2 else 1.0
		elif e is Dictionary:
			f = e.get("file", "")
			rpm = int(e.get("rpm", 0))
			gain = float(e.get("gain", 1.0))
		if f == "":
			continue
		if rpm <= 0:
			rpm = _num_from(f.get_file())
		if rpm <= 0:
			continue
		var path: String = f if f.contains("/") else "res://" + str(G.sound_cfg.get("folder", "sounds/engines/")) + dir_ + "/" + f
		if not ResourceLoader.exists(path):
			continue
		var s = load(path)
		if s is AudioStreamOggVorbis:
			s.loop = true
		elif s is AudioStreamWAV:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_end = s.data.size() / 2
		out.append({"rpm": float(rpm), "gain": gain, "stream": s})
	out.sort_custom(func(a, b): return a.rpm < b.rpm)
	return out

func _set_def(name: String):
	var d = G.sound_cfg.get("sets", {}).get(name)
	if d == null:
		return null
	var dir_: String = d.get("dir", name)
	var on := _norm(d.get("on", []), dir_)
	var off := _norm(d.get("off", []), dir_)
	if d.has("idle"):
		on = _norm([[d.idle, d.get("idleRpm", 900)]], dir_) + on
	if d.has("idleOff"):
		off = _norm([[d.idleOff, d.get("idleRpm", 900)]], dir_) + off
	if on.is_empty() and off.is_empty():
		return null
	return {"on": on if not on.is_empty() else off, "off": off if not on.is_empty() else [], "gain": float(d.get("gain", 1.0))}

func _set_for(car: String):
	var cfg = G.sound_cfg
	var name: String = car if cfg.get("sets", {}).has(car) else cfg.get("cars", {}).get(car, "default")
	if not sets.has(name):
		sets[name] = _set_def(name)
	return sets[name]

func set_car(k: String) -> void:
	pv.set_def(_set_for(k))

func set_bot_car(k: String) -> void:
	bv.set_def(_set_for(k))

func engine(rpm: float, thr: float, limiter: bool = false) -> void:
	pv.update(rpm, thr, limiter, 1.0)

func engine_bot(rpm: float, thr: float, limiter: bool, gap: float) -> void:
	bv.update(rpm, thr, limiter, clampf(1.0 / (1.0 + gap * 0.06), 0.35, 1.0))

func silence() -> void:
	pv.silence()
	bv.silence()
	nitro_loop(false)

# ---------- افکت‌ها ----------
func _sfx_stream(name: String):
	if sfx_cache.has(name):
		return sfx_cache[name]
	var s = null
	var files = G.sound_cfg.get("sfx", {}).get("files", {})
	var folder: String = "res://" + str(G.sound_cfg.get("sfx", {}).get("folder", "sounds/sfx/"))
	for cand in [files.get(name, ""), name + ".wav", name + ".ogg", name + ".mp3"]:
		if cand != "" and ResourceLoader.exists(folder + cand):
			s = load(folder + cand)
			break
	sfx_cache[name] = s
	return s

func sfx(name: String, vol: float = 1.0, rate: float = 1.0) -> void:
	var s = _sfx_stream(name)
	if s == null or sfx_vol <= 0.0:
		return
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = linear_to_db(clampf(vol * sfx_vol, 0.0001, 1.0))
	p.pitch_scale = rate
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

func pop(level: float = 0.8) -> void:
	sfx("pop", level, 0.9 + randf() * 0.2)

func pop_bot() -> void:
	if randf() > 0.5:
		sfx("popBot", 0.6)

func nitro_kick() -> void:
	sfx("nitro", 0.9)

func nitro_loop(on: bool, level: float = 1.0) -> void:
	if on and sfx_vol > 0.0:
		if nl == null:
			var s = _sfx_stream("nitro_loop")
			if s == null:
				return
			if s is AudioStreamWAV:
				s.loop_mode = AudioStreamWAV.LOOP_FORWARD
				s.loop_end = s.data.size() / 2
			nl = AudioStreamPlayer.new()
			nl.stream = s
			add_child(nl)
			nl.play()
		nl.volume_db = linear_to_db(clampf(0.5 * sfx_vol, 0.0001, 1.0))
		nl.pitch_scale = 0.9 + 0.2 * level
	elif nl != null:
		nl.stop()
		nl.queue_free()
		nl = null

# ---------- موزیک ----------
func start_music() -> void:
	if bgm == null:
		var path := "res://sounds/bgm.mp3"
		if not ResourceLoader.exists(path):
			return
		var s = load(path)
		if s is AudioStreamMP3:
			s.loop = true
		bgm = AudioStreamPlayer.new()
		bgm.stream = s
		add_child(bgm)
	apply_music()

func apply_music() -> void:
	if bgm == null:
		return
	var v := clampf(float(G.profile.prefs.get("music", 30)) / 100.0, 0.0, 1.0)
	if v <= 0.0:
		bgm.stop()
	else:
		bgm.volume_db = linear_to_db(v)
		if not bgm.playing:
			bgm.play()

func pause_all() -> void:
	silence()
	if bgm:
		bgm.stream_paused = true

func resume() -> void:
	if bgm:
		bgm.stream_paused = false

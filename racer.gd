class_name Racer
extends RefCounted

var key := ""
var is_bot := false
var car = {}
var st := {}
var gear := 1
var rpm := 900.0
var v := 0.0
var dist := 0.0
var thr := 0.0
var nitro := 0.0
var nitro_on := false
var shift_t := 0.0
var spinning := false
var over_t := 0.0
var blew := false
var launched := false
var t60 = null
var fin_t = null
var perfect_t := 0.0
var flame := 0
var fl := 0.0
var pop_t := 0.0
var braking := false
var acc := 0.0
var limiter := false
var pitch := 0.0
var pitch_v := 0.0
var tc := true
var color := "#ffffff"
var bot_name := ""
var react := 0.0
var launch_rpm := 0.0
var shift_at := 0.965
var shift_extra := 0.0
var fx := {}

func _init(k: String, bot: bool, diff, upg: Dictionary) -> void:
	key = k
	is_bot = bot
	car = G.cars[k]
	st = Calc.eff_stats(k, upg)
	nitro = st.nitroCap
	if bot:
		var mine: String = G.profile.color_of(G.profile.sel())
		var pool := []
		for c in G.colors:
			if c != mine:
				pool.append(c)
		color = pool[randi() % pool.size()]
		bot_name = G.T("diff.%s.bot" % diff.key)
		react = diff.react[0] + randf() * (diff.react[1] - diff.react[0])
		launch_rpm = diff.launch + randf() * 300.0
		shift_at = diff.shift_at
		shift_extra = diff.shift_extra
		tc = diff.tc
		st.power *= diff.pw
		st.drag *= diff.pw
	else:
		color = G.profile.color_of(k)
		tc = bool(G.profile.prefs.get("tcs", true))

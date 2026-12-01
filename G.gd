extends Node
## سراسری (Autoload): داده‌ها، متن‌ها، ذخیره‌ساز و صدا

const COLOR_PRICE := 250
const LAUNCH_LIMIT := 3200.0
const WHEEL_R := 0.31
const FINISH_BRAKE := 24.0
const STEP := 1.0 / 120.0
## True = در گاراژ پنل تنظیم جای چرخ/اگزوز نمایش داده می‌شود
const EDIT_MODE := false

var texts := {}
var cars := {}
var car_keys := []
var cmodel := {}
var asset_key := {}
var art_fallback := {}
var upg := {}
var scenes := []
var dists := []
var diffs := []
var colors := []
var free_colors := []
var color_suffix := {}
var sound_cfg := {}
var profile: Profile
var audio: AudioMgr
var font: Font

func _ready() -> void:
	font = load("res://fonts/DejaVuSans.ttf")
	texts = _json("res://data/texts.json")
	var c = _json("res://data/cars.json")
	cars = c.cars
	car_keys = c.keys
	cmodel = c.cmodel
	asset_key = c.asset_key
	art_fallback = c.art_fallback
	for k in cars:
		cars[k].gears = int(cars[k].gears)
	var g = _json("res://data/game.json")
	upg = g.upg
	scenes = g.scenes
	dists = g.dists
	diffs = g.diffs
	colors = g.colors
	free_colors = g.free_colors
	color_suffix = g.color_suffix
	sound_cfg = _json("res://data/sounds.json")
	# نسخه‌ی ویرایش‌شده‌ی جای چرخ/اگزوز (از پنل تنظیم)
	var ov = _json("user://cmodel_override.json")
	if ov is Dictionary:
		for k in ov:
			if cmodel.has(k):
				for f in ov[k]:
					cmodel[k][f] = ov[k][f]
	profile = Profile.new()
	profile.load_all()
	audio = AudioMgr.new()
	add_child(audio)

func _json(path: String):
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	return JSON.parse_string(f.get_as_text())

func T(key: String, v: Dictionary = {}) -> String:
	var s: String = texts.get(key, key)
	for k in v:
		s = s.replace("{%s}" % k, str(v[k]))
	return s

func color_of(h: String) -> Color:
	return Color(h)

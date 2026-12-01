class_name Profile
extends RefCounted
## پیشرفت بازیکن + تنظیمات (ذخیره در user://)

const SAVE_PATH := "user://iran-drag-save-v1.json"
const PREF_PATH := "user://iran-drag-prefs-v1.json"
var data := {}
var prefs := {"sfx": 80, "eng": 70, "music": 30, "tcs": true, "quality": "auto"}

static func default_save() -> Dictionary:
	return {"bank": 6000, "owned": ["pride"], "sel": "pride", "upg": {}, "colors": {}, "scenes": [0], "best": {}, "colorsBought": []}

func load_all() -> void:
	data = default_save()
	var j = _read(SAVE_PATH)
	if j is Dictionary:
		for k in j:
			data[k] = j[k]
	_sanitize()
	var p = _read(PREF_PATH)
	if p is Dictionary:
		for k in p:
			prefs[k] = p[k]
	if not (prefs.quality in ["auto", "normal", "high", "ultra"]):
		prefs.quality = "auto"

func _read(path: String):
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	return JSON.parse_string(f.get_as_text())

func _write(path: String, obj) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(obj))

func save() -> void:
	_write(SAVE_PATH, data)

func save_prefs() -> void:
	_write(PREF_PATH, prefs)

func _sanitize() -> void:
	data.bank = int(clampf(float(data.get("bank", 6000)), 0.0, 99999999.0))
	var own := []
	for k in data.get("owned", []):
		if G.cars.has(k) and not own.has(k):
			own.append(k)
	if not own.has("pride"):
		own.insert(0, "pride")
	data.owned = own
	if not G.cars.has(data.get("sel", "")) or not own.has(data.sel):
		data.sel = own[0]
	var nu := {}
	var up = data.get("upg", {})
	for k in up:
		if not G.cars.has(k):
			continue
		var u := {}
		for key in G.upg:
			u[key] = int(clampf(float(up[k].get(key, 0)), 0.0, float(G.upg[key].max)))
		nu[k] = u
	data.upg = nu
	var nc := {}
	for k in data.get("colors", {}):
		if G.cars.has(k) and G.colors.has(data.colors[k]):
			nc[k] = data.colors[k]
	data.colors = nc
	var sc := []
	for i in data.get("scenes", [0]):
		var ii := int(i)
		if ii >= 0 and ii < G.scenes.size() and not sc.has(ii):
			sc.append(ii)
	if not sc.has(0):
		sc.insert(0, 0)
	data.scenes = sc
	if not (data.get("best") is Dictionary):
		data.best = {}
	var cb := []
	for c in data.get("colorsBought", []):
		if G.colors.has(c):
			cb.append(c)
	data.colorsBought = cb

func reset() -> void:
	data = default_save()
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

func bank() -> int:
	return int(data.bank)

func sel() -> String:
	return data.sel

func car_upg(k: String) -> Dictionary:
	if not data.upg.has(k):
		data.upg[k] = Calc.zero_upg()
	return data.upg[k]

func add_coins(n: int) -> void:
	data.bank = int(data.bank) + n
	save()

func color_of(k: String) -> String:
	return data.colors.get(k, "#ffffff")

func buy_scene(i: int) -> Array:
	var cost := int(G.scenes[i].cost)
	if bank() >= cost:
		data.bank = bank() - cost
		data.scenes.append(i)
		save()
		return [true, G.T("scene.unlocked", {"name": G.T("scene.%d.name" % i)})]
	return [false, G.T("scene.needCoins", {"price": cost})]

func buy_or_select_car(k: String) -> Array:
	var c = G.cars[k]
	if data.owned.has(k):
		data.sel = k
		save()
		return [true, G.T("garage.picked")]
	if bank() >= int(c.price):
		data.bank = bank() - int(c.price)
		data.owned.append(k)
		data.sel = k
		save()
		return [true, G.T("garage.bought", {"name": G.T("car." + k)})]
	return [false, G.T("garage.needCoinsPrice", {"price": int(c.price)})]

func color_unlocked(k: String, col: String) -> bool:
	return G.free_colors.has(col) or data.colorsBought.has(col) or data.colors.get(k, "") == col

func pick_color(k: String, col: String) -> Array:
	if not data.owned.has(k):
		return [false, G.T("garage.buyFirst")]
	if color_unlocked(k, col):
		data.colors[k] = col
		save()
		return [true, ""]
	if bank() >= G.COLOR_PRICE:
		data.bank = bank() - G.COLOR_PRICE
		data.colorsBought.append(col)
		data.colors[k] = col
		save()
		return [true, "coin"]
	return [false, G.T("garage.needCoins")]

func upgrade_cost(k: String, key: String) -> int:
	return int(roundf(float(G.upg[key].base) * (car_upg(k)[key] + 1)))

func buy_upgrade(k: String, key: String) -> Array:
	var u = car_upg(k)
	if u[key] >= G.upg[key].max:
		return [false, G.T("upg.maxToast")]
	var cost := upgrade_cost(k, key)
	if bank() >= cost:
		data.bank = bank() - cost
		u[key] += 1
		save()
		return [true, ""]
	return [false, G.T("upg.needCoins", {"cost": cost})]

func day_key(offset_days: int = 0) -> String:
	var t := Time.get_unix_time_from_system() + offset_days * 86400
	var d := Time.get_date_dict_from_unix_time(int(t))
	return "%d-%d-%d" % [d.year, d.month, d.day]

func claim_daily() -> Array:
	var today := day_key()
	if data.get("dailyLast", "") == today:
		return [false, G.T("daily.already")]
	var streak := 1
	if data.get("dailyLast", "") == day_key(-1):
		streak = mini(int(data.get("dailyStreak", 0)) + 1, 7)
	data.dailyStreak = streak
	var reward := 1000 + (streak - 1) * 250
	data.dailyLast = today
	add_coins(reward)
	return [true, G.T("daily.got", {"coins": reward, "day": streak})]

class_name Art
extends RefCounted
## کش عکس‌ها (ماشین‌ها، چرخ‌ها، بافت‌های ساخته‌شده)

static var _t := {}

static func gen(name: String) -> Texture2D:
	return tex("res://assets/gen/%s.png" % name)

static func tex(path: String) -> Texture2D:
	if not _t.has(path):
		_t[path] = load(path) if ResourceLoader.exists(path) else null
	return _t[path]

static func car_tex(asset: String) -> Texture2D:
	return tex("res://assets/cars/%s.png" % asset)

## کلید عکسی که واقعاً وجود دارد (عکس خود ماشین یا جایگزین موقت)
static func art_of(k: String) -> String:
	if car_tex(G.asset_key[k]) != null:
		return k
	var a: String = G.art_fallback.get(k, "")
	if a != "" and car_tex(G.asset_key[a]) != null:
		return a
	return ""

static func is_placeholder(k: String) -> bool:
	return car_tex(G.asset_key[k]) == null and art_of(k) != ""

## خروجی: {tex, refl, w, h, mod} یا null
static func sprite(k: String, color: String):
	var ak := art_of(k)
	if ak == "":
		return null
	var base: String = G.asset_key[ak]
	var t: Texture2D = null
	var mod := Color.WHITE
	if color == "#ffffff":
		t = car_tex(base)
	else:
		var suf: String = G.color_suffix.get(color, "")
		if suf != "":
			t = car_tex(base + suf)
		if t == null:
			t = car_tex(base)
			mod = Color(color)
	var refl = gen("refl_" + base)
	return {"tex": t, "refl": refl, "w": float(t.get_width()), "h": float(t.get_height()), "mod": mod}

static func wheel(k: String) -> Texture2D:
	var t = tex("res://assets/%s_wheel.png" % G.asset_key[k])
	if t == null:
		var a: String = G.art_fallback.get(k, "")
		if a != "":
			t = tex("res://assets/%s_wheel.png" % G.asset_key[a])
	return t

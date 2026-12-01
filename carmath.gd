class_name CarMath
extends RefCounted
## هندسه‌ی ماشین (جای چرخ‌ها و اگزوز نسبت به عکس). مختصات: x راست، y پایین، مبدأ = (مرکز ماشین، زمین)

static func geometry(cm, px: float, spr_w: float, spr_h: float) -> Dictionary:
	var f: float = px / (cm.length * cm.scale)
	var sr: float = cm.scale / 1.6
	var half: float = cm.wheelbase / 2.0
	var sw := px
	var sh := sw * (spr_h / spr_w)
	var wR: float = cm.wheelSize * sr * f
	var rx: float = (-half * sr + cm.wheelRearX * sr) * f
	var fx: float = (half * sr + cm.wheelFrontX * sr) * f
	var wcy: float = (10.0 - cm.wheelSize * sr + cm.wheelY * sr) * f
	var ground: float = (10.0 + cm.wheelY * sr) * f
	var ex: float = -sw / 2.0 + cm.exhaustX * sw
	var ey: float = (10.0 * f - sh) + cm.exhaustY * sh
	var g := {
		"px": px, "sw": sw, "sh": sh, "wR": wR, "f": f,
		"rwx": rx, "fwx": fx, "wcy": wcy - ground,
		"exh": Vector2(ex, ey - ground),
		"rw": Vector2(rx, wcy - ground + wR),
		"top": 10.0 * f - sh - ground,
		"below": 10.0 * f - ground,
		"left": -sw / 2.0, "img_top": 10.0 * f - sh - ground,
	}
	if cm.has("exhaust2X"):
		g["exh2"] = Vector2(-sw / 2.0 + cm.exhaust2X * sw, (10.0 * f - sh) + cm.get("exhaust2Y", cm.exhaustY) * sh - ground)
	g["tail"] = Vector2(-sw / 2.0 + (cm.exhaustX + 0.004) * sw, g.exh.y - sh * 0.17)
	return g

static func rot2(p: Vector2, pitch: float) -> Vector2:
	return p.rotated(pitch)

## بدون عکس: یک بدنه‌ی ساده
static func fallback_geometry(L: float) -> Dictionary:
	var wr := L * 0.135
	return {"px": L, "sw": L, "sh": L * 0.34, "wR": wr, "rwx": -0.31 * L, "fwx": 0.31 * L, "wcy": -wr,
		"exh": Vector2(-L * 0.5, -L * 0.075), "rw": Vector2(-0.31 * L, 0.0), "top": -L * 0.34, "below": L * 0.04,
		"left": -L / 2.0, "img_top": -L * 0.34 - L * 0.04, "tail": Vector2(-L * 0.495, -L * 0.19)}

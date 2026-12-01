class_name AppScreen
extends Control
## پایه‌ی همه‌ی صفحه‌ها: پس‌زمینه‌ی تیره + refresh()

var app

func _init(a = null) -> void:
	app = a
	UI.full(self)
	var bg := ColorRect.new()
	bg.color = Color("#0d1320")
	UI.full(bg)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

func refresh() -> void:
	pass

func on_show() -> void:
	refresh()

func on_hide() -> void:
	pass

## ستون اصلی با حاشیه
func column(m: int = 14, sep: int = 8) -> VBoxContainer:
	var v := UI.vbox(sep)
	var mc := UI.margin(v, m)
	UI.full(mc)
	add_child(mc)
	return v

func back_button(to: String = "menu") -> Button:
	var b := UI.button(G.T("back") if G.texts.has("back") else "◀", "dark", 14)
	b.pressed.connect(func(): app.go(to))
	return b

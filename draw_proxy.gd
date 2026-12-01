class_name DrawProxy
extends Node2D
## گره‌ی کمکی: نقاشی را به تابع دیگری می‌سپارد (برای لایه‌های افزایشی/بالایی)
var fn: Callable

func _draw() -> void:
	if fn.is_valid():
		fn.call(self)

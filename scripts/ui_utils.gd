extends Node

class_name UIUtils

## Utility functions for UI operations

static func create_health_bar(width: float = 200.0, height: float = 20.0, color: Color = Color.GREEN) -> ColorRect:
	var bar = ColorRect.new()
	bar.custom_minimum_size = Vector2(width, height)
	bar.color = color
	return bar

static func create_label(text: String = "", font_size: int = 14) -> Label:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	return label

static func create_button(text: String = "Button", width: float = 80.0, height: float = 40.0) -> Button:
	var button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(width, height)
	return button

static func get_health_bar_width(current: int, max_val: int, base_width: float = 200.0) -> float:
	if max_val <= 0:
		return 0.0
	return (float(current) / float(max_val)) * base_width

static func get_health_percentage(current: int, max_val: int) -> float:
	if max_val <= 0:
		return 0.0
	return float(current) / float(max_val)

static func get_color_for_health_percentage(percentage: float, critical_threshold: float = 0.25) -> Color:
	if percentage <= critical_threshold:
		return Color.RED
	elif percentage <= 0.5:
		return Color.ORANGE
	else:
		return Color.GREEN

static func animate_health_bar_fill(bar: ColorRect, target_width: float, duration: float = 0.3) -> Tween:
	var tween = bar.create_tween()
	tween.tween_property(bar, "custom_minimum_size:x", target_width, duration)
	return tween

static func pulse_on_damage(node: Node, duration: float = 0.2) -> Tween:
	var tween = node.create_tween()
	tween.tween_property(node, "modulate", Color.RED, duration * 0.5)
	tween.tween_property(node, "modulate", Color.WHITE, duration * 0.5)
	return tween

static func scale_up_animation(node: Node, target_scale: float = 1.2, duration: float = 0.1) -> Tween:
	var original_scale = node.scale
	var tween = node.create_tween()
	tween.tween_property(node, "scale", Vector2(target_scale, target_scale), duration)
	tween.tween_property(node, "scale", original_scale, duration)
	return tween

static func format_time_remaining(seconds: float) -> String:
	if seconds <= 0:
		return ""
	elif seconds < 1.0:
		return "%.1f" % seconds
	else:
		return "%.0f" % seconds

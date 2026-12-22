class_name CombatLogUI
extends PanelContainer

static var _glass_panel_shader: Shader = null

var _log_label: RichTextLabel
var _scroll_container: ScrollContainer
var _pending_logs: Array[String] = []

static func _get_glass_shader() -> Shader:
	if _glass_panel_shader == null:
		_glass_panel_shader = Shader.new()
		_glass_panel_shader.code = """
shader_type canvas_item;

void fragment() {
    vec2 uv = UV;
    float t = TIME * 0.45;

    // Translucent frosted dark-crystal glass tint
    vec3 base_top = vec3(0.11, 0.17, 0.26);
    vec3 base_bot = vec3(0.05, 0.08, 0.14);
    vec3 col = mix(base_top, base_bot, uv.y);

    // Subtle diagonal glass specular reflection bands
    float diag = uv.x * 0.72 + uv.y * 0.65;
    float band1 = smoothstep(0.14, 0.0, abs(diag - 0.36)) * 0.14;
    float band2 = smoothstep(0.06, 0.0, abs(diag - 0.50)) * 0.10;
    float sweep = smoothstep(0.10, 0.0, abs(diag - fract(t * 0.18) * 1.6)) * 0.08;

    // Crisp inner glass edge highlight (top & left specular rim)
    float top_edge = smoothstep(0.045, 0.0, uv.y) * 0.32;
    float left_edge = smoothstep(0.018, 0.0, uv.x) * 0.18;
    float bot_edge = smoothstep(0.04, 0.0, 1.0 - uv.y) * 0.12;
    float right_edge = smoothstep(0.018, 0.0, 1.0 - uv.x) * 0.12;

    col += vec3(0.75, 0.90, 1.0) * (band1 + band2 + sweep + top_edge + left_edge + bot_edge + right_edge);

    // Frosted subtle micro-shimmer
    float frost = sin(uv.x * 160.0) * cos(uv.y * 120.0) * 0.012;
    col += vec3(frost);

    COLOR = vec4(col, 0.62);
}
"""
	return _glass_panel_shader

func _ready() -> void:
	custom_minimum_size = Vector2(300, 140)
	clip_contents = true

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.10, 0.16, 0.35)
	style.border_color = Color(0.72, 0.90, 1.0, 0.65)
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.shadow_color = Color(0.0, 0.05, 0.12, 0.45)
	style.shadow_size = 6
	style.content_margin_left = 2
	style.content_margin_right = 2
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	add_theme_stylebox_override("panel", style)

	var glass_bg = ColorRect.new()
	glass_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	glass_bg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	glass_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat = ShaderMaterial.new()
	mat.shader = _get_glass_shader()
	glass_bg.material = mat
	add_child(glass_bg)

	var margin = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.mouse_filter = Control.MOUSE_FILTER_PASS
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 7)
	margin.add_theme_constant_override("margin_bottom", 7)
	add_child(margin)

	var vbox = VBoxContainer.new()
	margin.add_child(vbox)

	var header = Label.new()
	header.text = "📜 Combat Log"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if GameFonts.get_body_font() != null:
		header.add_theme_font_override("font", GameFonts.get_body_font())
	header.add_theme_font_size_override("font_size", 16)
	header.add_theme_color_override("font_color", Color(0.88, 0.95, 1.0))
	header.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	header.add_theme_constant_override("shadow_offset_x", 1)
	header.add_theme_constant_override("shadow_offset_y", 1)
	vbox.add_child(header)

	var sep = HSeparator.new()
	sep.modulate = Color(0.75, 0.92, 1.0, 0.45)
	vbox.add_child(sep)

	_scroll_container = ScrollContainer.new()
	_scroll_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll_container.follow_focus = true
	vbox.add_child(_scroll_container)

	_log_label = RichTextLabel.new()
	_log_label.bbcode_enabled = true
	_log_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_label.scroll_active = false
	_log_label.fit_content = true
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if GameFonts.get_body_font() != null:
		_log_label.add_theme_font_override("normal_font", GameFonts.get_body_font())
		_log_label.add_theme_font_override("bold_font", GameFonts.get_body_font())
	_log_label.add_theme_font_size_override("normal_font_size", 14)
	_scroll_container.add_child(_log_label)

	for log_msg in _pending_logs:
		_append_log_formatted(log_msg)
	_pending_logs.clear()

func add_log(message: String) -> void:
	if _log_label == null:
		_pending_logs.append(message)
		return
	_append_log_formatted(message)

func _append_log_formatted(message: String) -> void:
	var color_tag = "#f2f7ff"
	if message.contains("attacked") or message.contains("damage") or message.contains("burned") or message.contains("seared") or message.contains("bled") or message.contains("scorched"):
		color_tag = "#ff8a80"
	elif message.contains("Heal") or message.contains("healed") or message.contains("Health") or message.contains("restored") or message.contains("Armor"):
		color_tag = "#b9f6ca"
	elif message.contains("Round Spells dealt"):
		color_tag = "#ffd54f"
	elif message.contains("cast") or message.contains("Spell") or message.contains("Protego") or message.contains("Crucio") or message.contains("Expelliarmus") or message.contains("Avada") or message.contains("conjured") or message.contains("shone") or message.contains("unleashed"):
		color_tag = "#80d8ff"
	elif message.contains("dodged") or message.contains("dodge"):
		color_tag = "#ffd180"
	elif message.contains("Synergy") or message.contains("Cast Potential"):
		color_tag = "#ea80fc"
	elif message.contains("Round") or message.contains("duel has begun"):
		color_tag = "#ffff8d"
	elif message.contains("won") or message.contains("Victory") or message.contains("Defeat") or message.contains("Draw"):
		color_tag = "#ffeb3b"

	_log_label.append_text("[color=%s]%s[/color]\n" % [color_tag, message])
	call_deferred("_scroll_to_bottom")

func _scroll_to_bottom() -> void:
	if is_instance_valid(_scroll_container):
		_scroll_container.scroll_vertical = int(_scroll_container.get_v_scroll_bar().max_value)

func clear_log() -> void:
	if _log_label != null:
		_log_label.text = ""

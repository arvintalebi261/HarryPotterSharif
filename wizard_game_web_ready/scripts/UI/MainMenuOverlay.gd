class_name MainMenuOverlay
extends Control

signal match_ready_to_start(starting_player_index: int)

static var _soft_particle_tex: GradientTexture2D = null
static var _shaders: Dictionary = {}

var _menu_bg_rect: TextureRect
var _vignette_rect: ColorRect
var _main_menu_layer: Control
var _rules_layer: Control
var _loading_layer: Control
var _fade_black_rect: ColorRect

var _showcase_aura_rect: ColorRect
var _showcase_aura_mat: ShaderMaterial
var _showcase_card_frame: PanelContainer
var _showcase_card_border: StyleBoxFlat
var _showcase_portrait: TextureRect
var _card_morph_mat: ShaderMaterial
var _showcase_white_flash: ColorRect
var _showcase_info_content: VBoxContainer
var _showcase_name_label: Label
var _showcase_house_type_label: Label
var _showcase_stats_label: Label
var _showcase_timer: Timer

var _loading_shader_rect: ColorRect
var _loading_shader_mat: ShaderMaterial
var _loading_title_label: Label
var _loading_sub_label: Label
var _match_vs_label: Label
var _loading_particles: CPUParticles2D

var _shuffled_cards: Array = []
var _showcase_index: int = 0
var _is_transitioning_to_match: bool = false

static func _get_shader(key: String) -> Shader:
	if _shaders.has(key):
		return _shaders[key]
	var sh = Shader.new()
	match key:
		"vignette":
			sh.code = """
shader_type canvas_item;
uniform float has_bg_texture = 1.0;

void fragment() {
    vec2 uv = UV;
    float d = length((uv - 0.5) * vec2(1.15, 1.0));
    if (has_bg_texture > 0.5) {
        // Gentle dark cinematic vignette & left-side readability shadow
        float vig = smoothstep(0.32, 0.98, d) * 0.55;
        float left_shade = smoothstep(0.55, 0.0, uv.x) * 0.30;
        COLOR = vec4(0.02, 0.025, 0.05, clamp(vig + left_shade, 0.0, 0.72));
    } else {
        float t = TIME * 0.4;
        vec3 col = mix(vec3(0.06, 0.05, 0.14), vec3(0.02, 0.02, 0.05), smoothstep(0.0, 0.9, d));
        col += vec3(0.12, 0.08, 0.22) * (0.5 + 0.5 * sin(uv.x * 5.0 + t)) * 0.35;
        COLOR = vec4(col, 1.0);
    }
}
"""
		"match_aura":
			sh.code = """
shader_type canvas_item;
uniform vec4 primary_color : source_color = vec4(1.0, 0.80, 0.28, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.58, 0.30, 1.0, 1.0);
uniform float intensity : hint_range(0.0, 1.5) = 1.0;

void fragment() {
    vec2 uv = UV;
    vec2 c = (uv - 0.5) * 2.0;
    float t = TIME * 1.7;

    // Guaranteed zero-alpha boundary falloff so the aura NEVER clips at the rect edge
    float edge_x = smoothstep(0.0, 0.24, uv.x) * smoothstep(1.0, 0.76, uv.x);
    float edge_y = smoothstep(0.0, 0.26, uv.y) * smoothstep(1.0, 0.74, uv.y);
    float bounds_fade = edge_x * edge_y;

    // Smooth rounded-rectangle SDF sized inside the padded canvas
    vec2 q = abs(c) - vec2(0.54, 0.36);
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.08;

    float angle = atan(c.y, c.x);
    float wisp1 = 0.5 + 0.5 * sin(angle * 3.0 - t * 1.3 + d * 6.0);
    float wisp2 = 0.5 + 0.5 * cos(angle * 5.0 + t * 1.8 - d * 4.0);
    float shimmer = 0.5 + 0.5 * sin(angle * 8.0 - t * 2.2);

    float soft_glow = exp(-max(0.0, d) * 6.8) * (0.55 + 0.45 * wisp1);
    float outer_wisp = exp(-max(0.0, d - 0.05) * 10.5) * wisp2 * 0.65;
    float energy_rim = smoothstep(0.08, 0.0, abs(d - 0.015 * sin(angle * 4.0 + t))) * (0.55 + 0.45 * shimmer);

    vec3 col = mix(primary_color.rgb, secondary_color.rgb, wisp1 * 0.75);
    col = mix(col, vec3(1.0, 0.97, 0.85), energy_rim * 0.55);

    float alpha = clamp((soft_glow * 0.58 + outer_wisp * 0.45 + energy_rim * 0.65) * intensity * bounds_fade, 0.0, 0.92);
    COLOR = vec4(col, alpha);
}
"""
		"btn_frame":
			sh.code = """
shader_type canvas_item;
uniform vec4 accent_color : source_color = vec4(1.0, 0.82, 0.32, 1.0);
uniform float magic_strength : hint_range(0.0, 1.5) = 1.0;

void fragment() {
    vec2 uv = UV;
    float t = TIME * 1.6;

    vec3 top_col = vec3(0.11, 0.08, 0.22);
    vec3 bot_col = vec3(0.04, 0.04, 0.10);
    vec3 col = mix(top_col, bot_col, uv.y);

    // Breathing inner arcane glow
    float center = exp(-length((uv - 0.5) * vec2(1.4, 2.0)) * 2.2);
    col += accent_color.rgb * center * 0.28 * magic_strength * (0.7 + 0.3 * sin(t * 1.5));

    // Moving diagonal magical sheen
    float diag = uv.x * 0.7 + uv.y * 0.5;
    float sheen = smoothstep(0.16, 0.0, abs(diag - fract(t * 0.22) * 1.7)) * 0.24 * magic_strength;
    col += mix(accent_color.rgb, vec3(1.0), 0.5) * sheen;

    // Inner glowing rim
    float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
    float rim = exp(-edge * 22.0) * 0.45 * magic_strength;
    col += accent_color.rgb * rim;

    COLOR = vec4(col, 0.94);
}
"""
		"showcase_aura":
			sh.code = """
shader_type canvas_item;
uniform vec4 house_color : source_color = vec4(0.95, 0.28, 0.22, 1.0);
uniform float white_surge : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec2 uv = UV;
    vec2 c = (uv - 0.5) * 2.0;
    float t = TIME * 1.6;

    // Guaranteed zero-alpha boundary falloff so the card aura NEVER clips
    float edge_x = smoothstep(0.0, 0.22, uv.x) * smoothstep(1.0, 0.78, uv.x);
    float edge_y = smoothstep(0.0, 0.20, uv.y) * smoothstep(1.0, 0.80, uv.y);
    float bounds_fade = edge_x * edge_y;

    // Smooth rounded-rectangle SDF matched to the inner 330x440 card
    vec2 q = abs(c) - vec2(0.58, 0.64);
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.06;

    float angle = atan(c.y, c.x);
    float w1 = 0.5 + 0.5 * sin(angle * 4.0 - t * 1.4 + d * 7.0);
    float w2 = 0.5 + 0.5 * cos(angle * 6.0 + t * 1.9 - d * 5.0);
    float shimmer = 0.5 + 0.5 * sin(angle * 9.0 + t * 2.4);

    float soft_halo = exp(-max(0.0, d) * 6.5) * (0.55 + 0.45 * w1);
    float flowing_wisp = exp(-max(0.0, d - 0.04) * 11.0) * w2 * 0.65;
    float rim_light = smoothstep(0.075, 0.0, abs(d - 0.015 * sin(angle * 5.0 - t))) * (0.55 + 0.45 * shimmer);

    vec3 base_col = mix(house_color.rgb, vec3(1.0, 0.98, 0.92), clamp(white_surge * 0.95 + rim_light * 0.35, 0.0, 1.0));
    float surge_boost = 1.0 + white_surge * 0.85;
    float alpha = clamp((soft_halo * 0.62 + flowing_wisp * 0.45 + rim_light * 0.60) * surge_boost * bounds_fade, 0.0, 0.96);

    COLOR = vec4(base_col, alpha);
}
"""
		"card_morph":
			sh.code = """
shader_type canvas_item;
uniform float white_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    // Smooth radiant bloom into pure unrecognizable white light
    float glow = smoothstep(0.0, 1.0, white_amount);
    vec3 col = mix(tex.rgb, vec3(1.0, 1.0, 1.0), glow);
    COLOR = vec4(col, tex.a);
}
"""
		"glass":
			sh.code = """
shader_type canvas_item;
uniform float bg_opacity : hint_range(0.2, 0.95) = 0.68;

void fragment() {
    vec2 uv = UV;
    float t = TIME * 0.4;

    vec3 top_c = vec3(0.10, 0.16, 0.26);
    vec3 bot_c = vec3(0.04, 0.07, 0.14);
    vec3 col = mix(top_c, bot_c, uv.y);

    float diag = uv.x * 0.72 + uv.y * 0.60;
    float band1 = smoothstep(0.14, 0.0, abs(diag - 0.34)) * 0.13;
    float band2 = smoothstep(0.06, 0.0, abs(diag - 0.48)) * 0.09;
    float sweep = smoothstep(0.10, 0.0, abs(diag - fract(t * 0.16) * 1.6)) * 0.07;

    float top_rim = smoothstep(0.035, 0.0, uv.y) * 0.30;
    float left_rim = smoothstep(0.015, 0.0, uv.x) * 0.18;
    float bot_rim = smoothstep(0.03, 0.0, 1.0 - uv.y) * 0.12;
    float right_rim = smoothstep(0.015, 0.0, 1.0 - uv.x) * 0.12;

    col += vec3(0.75, 0.90, 1.0) * (band1 + band2 + sweep + top_rim + left_rim + bot_rim + right_rim);
    COLOR = vec4(col, bg_opacity);
}
"""
		"loading":
			sh.code = """
shader_type canvas_item;
uniform vec4 sigil_color : source_color = vec4(0.35, 0.78, 1.0, 1.0);
uniform float spin_speed = 1.0;
uniform float pulse_boost = 0.0;

float sdEquilateralTriangle(vec2 p, float r) {
    const float k = 1.7320508;
    p.x = abs(p.x) - r;
    p.y = p.y + r / k;
    if (p.x + k * p.y > 0.0) p = vec2(p.x - k * p.y, -k * p.x - p.y) / 2.0;
    p.x -= clamp(p.x, -2.0 * r, 0.0);
    return -length(p) * sign(p.y);
}

vec2 rot(vec2 p, float a) {
    float c = cos(a), s = sin(a);
    return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

void fragment() {
    vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
    float aspect = res.x / max(res.y, 1.0);
    vec2 p = vec2((UV.x - 0.5) * aspect, UV.y - 0.5);
    float t = TIME * spin_speed;
    float r = length(p);

    // Deep dark arcane obsidian background
    vec3 col = mix(vec3(0.04, 0.05, 0.10), vec3(0.012, 0.014, 0.028), smoothstep(0.0, 0.85, r));

    // Rotating Outer Magic Circle + Runic Tick Ring
    float c1 = abs(r - 0.34);
    float c2 = abs(r - 0.29);
    float c3 = abs(r - 0.17);
    float a = atan(p.y, p.x);
    float ticks = smoothstep(0.55, 0.90, sin(a * 24.0 + t * 1.4)) * smoothstep(0.028, 0.0, abs(r - 0.315));

    // Counter-rotating Magical Triangles (Star of Arcane Sigils)
    float tri1 = abs(sdEquilateralTriangle(rot(p, t * 0.75), 0.25));
    float tri2 = abs(sdEquilateralTriangle(rot(p, -t * 0.75 + 3.14159), 0.25));
    float tri3 = abs(sdEquilateralTriangle(rot(p, t * 1.35 + 0.52), 0.14));
    float tri4 = abs(sdEquilateralTriangle(rot(p, -t * 1.35 - 0.52), 0.14));

    float line_w = 0.0045;
    float l_tri = smoothstep(line_w, 0.0008, tri1)
                + smoothstep(line_w, 0.0008, tri2)
                + smoothstep(line_w * 0.9, 0.0008, tri3) * 0.85
                + smoothstep(line_w * 0.9, 0.0008, tri4) * 0.85;
    float l_circ = smoothstep(0.004, 0.0008, c1)
                 + smoothstep(0.003, 0.0008, c2) * 0.75
                 + smoothstep(0.003, 0.0008, c3) * 0.75;

    // Soft bloom around the triangles & rings
    float bloom = exp(-min(tri1, tri2) * 32.0) * 0.45
                + exp(-min(tri3, tri4) * 38.0) * 0.35
                + exp(-c1 * 28.0) * 0.40
                + exp(-r * 5.0) * (0.28 + 0.25 * pulse_boost);

    // Subtle secondary geometric background triangles drifting
    vec2 bg_p = rot(p, t * 0.12);
    float bg_tri = abs(sdEquilateralTriangle(bg_p, 0.58));
    float bg_glow = smoothstep(0.005, 0.001, bg_tri) * 0.22;

    // Color shifting golden-arcane tint blended with sigil_color
    vec3 gold = vec3(1.0, 0.84, 0.38);
    vec3 main_tint = mix(sigil_color.rgb, gold, 0.28 + 0.20 * sin(t * 1.2));

    col += main_tint * (l_tri + l_circ + ticks * 0.85 + bg_glow);
    col += sigil_color.rgb * bloom * (0.85 + pulse_boost * 0.75);
    col += vec3(1.0, 0.98, 0.90) * clamp((l_tri + l_circ) * 0.35, 0.0, 0.6);

    COLOR = vec4(col, 1.0);
}
"""
	_shaders[key] = sh
	return sh

static func _get_soft_particle_texture() -> Texture2D:
	if _soft_particle_tex != null:
		return _soft_particle_tex
	var grad = Gradient.new()
	grad.set_offset(0, 0.0)
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.add_point(0.4, Color(1, 1, 1, 0.65))
	grad.set_offset(grad.get_point_count() - 1, 1.0)
	grad.set_color(grad.get_point_count() - 1, Color(1, 1, 1, 0.0))

	_soft_particle_tex = GradientTexture2D.new()
	_soft_particle_tex.gradient = grad
	_soft_particle_tex.width = 24
	_soft_particle_tex.height = 24
	_soft_particle_tex.fill = GradientTexture2D.FILL_RADIAL
	_soft_particle_tex.fill_from = Vector2(0.5, 0.5)
	_soft_particle_tex.fill_to = Vector2(0.5, 0.0)
	return _soft_particle_tex

func _ready() -> void:
	anchor_right = 1.0
	anchor_bottom = 1.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 100

	_prepare_shuffled_showcase()
	_build_menu_scene()
	if AudioManager.instance != null:
		AudioManager.instance.play_menu_music()
	_play_fade_in_from_black()

func _prepare_shuffled_showcase() -> void:
	_shuffled_cards = CardCatalog.get_all_card_templates()
	_shuffled_cards.shuffle()
	_showcase_index = 0

func _load_menu_bg_texture() -> Texture2D:
	for path in [
		"res://assets/images/menu_bg.jpg",
		"res://assets/images/menu_bg.png",
		"res://assets/images/menu_bg.jpeg"
	]:
		if ResourceLoader.exists(path):
			var tex = load(path) as Texture2D
			if tex != null:
				return tex
	return null

func _get_house_color(house: int) -> Color:
	match house:
		GameEnums.House.GRYFFINDOR: return Color(0.98, 0.28, 0.18)
		GameEnums.House.SLYTHERIN: return Color(0.18, 0.92, 0.42)
		GameEnums.House.RAVENCLAW: return Color(0.22, 0.72, 1.0)
		GameEnums.House.HUFFLEPUFF: return Color(1.0, 0.85, 0.22)
		_: return Color.WHITE

func _style_game_like_button(btn: Button, accent_border: Color, use_spell_font: bool, font_size: int) -> void:
	var font = GameFonts.get_spell_font() if use_spell_font else GameFonts.get_body_font()
	if font != null:
		btn.add_theme_font_override("font", font)
	btn.add_theme_font_size_override("font_size", font_size)

	var normal = StyleBoxFlat.new()
	normal.bg_color = Color(0.09, 0.10, 0.18, 0.88)
	normal.border_color = Color(accent_border.r, accent_border.g, accent_border.b, 0.78)
	normal.border_width_left = 2
	normal.border_width_right = 2
	normal.border_width_top = 2
	normal.border_width_bottom = 2
	normal.corner_radius_top_left = 8
	normal.corner_radius_top_right = 8
	normal.corner_radius_bottom_left = 8
	normal.corner_radius_bottom_right = 8
	normal.content_margin_left = 16
	normal.content_margin_right = 16
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8

	var hover = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.16, 0.18, 0.30, 0.96)
	hover.border_color = Color(accent_border.r, accent_border.g, accent_border.b, 1.0)

	var pressed = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.06, 0.07, 0.13, 0.98)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)

func _build_menu_scene() -> void:
	var bg_tex = _load_menu_bg_texture()
	_menu_bg_rect = TextureRect.new()
	_menu_bg_rect.anchor_right = 1.0
	_menu_bg_rect.anchor_bottom = 1.0
	_menu_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_menu_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_menu_bg_rect.texture = bg_tex
	_menu_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu_bg_rect)

	_vignette_rect = ColorRect.new()
	_vignette_rect.anchor_right = 1.0
	_vignette_rect.anchor_bottom = 1.0
	_vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vig_mat = ShaderMaterial.new()
	vig_mat.shader = _get_shader("vignette")
	vig_mat.set_shader_parameter("has_bg_texture", 1.0 if bg_tex != null else 0.0)
	_vignette_rect.material = vig_mat
	add_child(_vignette_rect)

	_build_main_menu_layer()
	_build_rules_layer()
	_build_loading_and_matchmaking_layer()

	_fade_black_rect = ColorRect.new()
	_fade_black_rect.anchor_right = 1.0
	_fade_black_rect.anchor_bottom = 1.0
	_fade_black_rect.color = Color(0, 0, 0, 1)
	_fade_black_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_black_rect)

func _build_main_menu_layer() -> void:
	_main_menu_layer = Control.new()
	_main_menu_layer.anchor_right = 1.0
	_main_menu_layer.anchor_bottom = 1.0
	_main_menu_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_main_menu_layer)

	var ambient_dust = CPUParticles2D.new()
	ambient_dust.texture = _get_soft_particle_texture()
	ambient_dust.position = Vector2(640, 380)
	ambient_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	ambient_dust.emission_rect_extents = Vector2(640, 380)
	ambient_dust.amount = 28
	ambient_dust.lifetime = 4.5
	ambient_dust.direction = Vector2.UP
	ambient_dust.spread = 60.0
	ambient_dust.gravity = Vector2(0, -8)
	ambient_dust.initial_velocity_min = 6.0
	ambient_dust.initial_velocity_max = 18.0
	ambient_dust.scale_amount_min = 0.12
	ambient_dust.scale_amount_max = 0.35
	ambient_dust.color = Color(1.0, 0.88, 0.55, 0.35)
	_main_menu_layer.add_child(ambient_dust)

	var exit_btn = Button.new()
	exit_btn.text = "🚪 Exit Game"
	exit_btn.anchor_left = 1.0
	exit_btn.anchor_right = 1.0
	exit_btn.anchor_top = 0.0
	exit_btn.anchor_bottom = 0.0
	exit_btn.offset_left = -168
	exit_btn.offset_right = -24
	exit_btn.offset_top = 22
	exit_btn.offset_bottom = 64
	_style_game_like_button(exit_btn, Color(0.92, 0.35, 0.32), false, 16)
	exit_btn.pressed.connect(func(): get_tree().quit())
	_main_menu_layer.add_child(exit_btn)

	var margin = MarginContainer.new()
	margin.anchor_right = 1.0
	margin.anchor_bottom = 1.0
	margin.mouse_filter = Control.MOUSE_FILTER_PASS
	margin.add_theme_constant_override("margin_left", 72)
	margin.add_theme_constant_override("margin_right", 72)
	margin.add_theme_constant_override("margin_top", 56)
	margin.add_theme_constant_override("margin_bottom", 48)
	_main_menu_layer.add_child(margin)

	var split_row = HBoxContainer.new()
	split_row.alignment = BoxContainer.ALIGNMENT_CENTER
	split_row.mouse_filter = Control.MOUSE_FILTER_PASS
	split_row.add_theme_constant_override("separation", 40)
	margin.add_child(split_row)

	# LEFT COLUMN
	var left_col = VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.alignment = BoxContainer.ALIGNMENT_CENTER
	left_col.mouse_filter = Control.MOUSE_FILTER_PASS
	left_col.add_theme_constant_override("separation", 24)
	split_row.add_child(left_col)

	var title_label = Label.new()
	title_label.text = "WIZARDING DUEL"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if GameFonts.get_card_name_font() != null:
		title_label.add_theme_font_override("font", GameFonts.get_card_name_font())
	title_label.add_theme_font_size_override("font_size", 54)
	title_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48))
	title_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.88))
	title_label.add_theme_constant_override("shadow_offset_x", 3)
	title_label.add_theme_constant_override("shadow_offset_y", 4)
	left_col.add_child(title_label)

	var subtitle_label = Label.new()
	subtitle_label.text = "House Synergies • Arcane Spells • Tactical Wizardry"
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if GameFonts.get_spell_font() != null:
		subtitle_label.add_theme_font_override("font", GameFonts.get_spell_font())
	subtitle_label.add_theme_font_size_override("font_size", 20)
	subtitle_label.add_theme_color_override("font_color", Color(0.84, 0.92, 1.0, 0.92))
	subtitle_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	subtitle_label.add_theme_constant_override("shadow_offset_x", 1)
	subtitle_label.add_theme_constant_override("shadow_offset_y", 2)
	left_col.add_child(subtitle_label)

	var spacer = Control.new()
	spacer.custom_minimum_size = Vector2(0, 12)
	left_col.add_child(spacer)

	# RULES Button
	var rules_wrapper = Control.new()
	rules_wrapper.custom_minimum_size = Vector2(260, 68)
	rules_wrapper.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left_col.add_child(rules_wrapper)

	var rules_aura = ColorRect.new()
	rules_aura.position = Vector2(-56, -42)
	rules_aura.size = Vector2(372, 146)
	rules_aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rules_aura_mat = ShaderMaterial.new()
	rules_aura_mat.shader = _get_shader("match_aura")
	rules_aura_mat.set_shader_parameter("primary_color", Color(0.45, 0.80, 1.0, 1.0))
	rules_aura_mat.set_shader_parameter("secondary_color", Color(0.55, 0.45, 0.92, 1.0))
	rules_aura_mat.set_shader_parameter("intensity", 0.42)
	rules_aura.material = rules_aura_mat
	rules_wrapper.add_child(rules_aura)

	var rules_frame = PanelContainer.new()
	rules_frame.position = Vector2.ZERO
	rules_frame.size = Vector2(260, 62)
	rules_frame.clip_contents = true
	var rules_style = StyleBoxFlat.new()
	rules_style.bg_color = Color(0.06, 0.08, 0.16, 0.92)
	rules_style.border_color = Color(0.55, 0.82, 1.0, 0.82)
	rules_style.border_width_left = 2
	rules_style.border_width_right = 2
	rules_style.border_width_top = 2
	rules_style.border_width_bottom = 2
	rules_style.corner_radius_top_left = 10
	rules_style.corner_radius_top_right = 10
	rules_style.corner_radius_bottom_left = 10
	rules_style.corner_radius_bottom_right = 10
	rules_style.content_margin_left = 2
	rules_style.content_margin_right = 2
	rules_style.content_margin_top = 2
	rules_style.content_margin_bottom = 2
	rules_frame.add_theme_stylebox_override("panel", rules_style)
	rules_wrapper.add_child(rules_frame)

	var rules_bg = ColorRect.new()
	rules_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rules_bg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rules_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rules_bg_mat = ShaderMaterial.new()
	rules_bg_mat.shader = _get_shader("btn_frame")
	rules_bg_mat.set_shader_parameter("accent_color", Color(0.48, 0.82, 1.0))
	rules_bg_mat.set_shader_parameter("magic_strength", 0.55)
	rules_bg.material = rules_bg_mat
	rules_frame.add_child(rules_bg)

	var rules_btn = Button.new()
	rules_btn.text = "📖  RULES"
	rules_btn.flat = true
	rules_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rules_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if GameFonts.get_spell_font() != null:
		rules_btn.add_theme_font_override("font", GameFonts.get_spell_font())
	rules_btn.add_theme_font_size_override("font_size", 24)
	rules_btn.add_theme_color_override("font_color", Color(0.86, 0.95, 1.0))
	rules_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	rules_btn.pressed.connect(_show_rules_screen)
	rules_frame.add_child(rules_btn)

	# MATCH Button
	var match_wrapper = Control.new()
	match_wrapper.custom_minimum_size = Vector2(340, 102)
	match_wrapper.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left_col.add_child(match_wrapper)

	var match_aura = ColorRect.new()
	match_aura.position = Vector2(-78, -56)
	match_aura.size = Vector2(496, 204)
	match_aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var match_aura_mat = ShaderMaterial.new()
	match_aura_mat.shader = _get_shader("match_aura")
	match_aura_mat.set_shader_parameter("primary_color", Color(1.0, 0.80, 0.25, 1.0))
	match_aura_mat.set_shader_parameter("secondary_color", Color(0.62, 0.28, 1.0, 1.0))
	match_aura_mat.set_shader_parameter("intensity", 1.15)
	match_aura.material = match_aura_mat
	match_wrapper.add_child(match_aura)

	var match_sparkles = CPUParticles2D.new()
	match_sparkles.texture = _get_soft_particle_texture()
	match_sparkles.position = Vector2(170, 52)
	match_sparkles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	match_sparkles.emission_rect_extents = Vector2(165, 42)
	match_sparkles.amount = 26
	match_sparkles.lifetime = 1.4
	match_sparkles.direction = Vector2.UP
	match_sparkles.spread = 70.0
	match_sparkles.gravity = Vector2(0, -24)
	match_sparkles.initial_velocity_min = 12.0
	match_sparkles.initial_velocity_max = 38.0
	match_sparkles.scale_amount_min = 0.14
	match_sparkles.scale_amount_max = 0.36
	match_sparkles.color = Color(1.0, 0.88, 0.42, 0.80)
	match_wrapper.add_child(match_sparkles)

	var match_frame = PanelContainer.new()
	match_frame.position = Vector2.ZERO
	match_frame.size = Vector2(340, 92)
	match_frame.clip_contents = true
	var match_style = StyleBoxFlat.new()
	match_style.bg_color = Color(0.08, 0.06, 0.18, 0.96)
	match_style.border_color = Color(1.0, 0.82, 0.32, 0.96)
	match_style.border_width_left = 3
	match_style.border_width_right = 3
	match_style.border_width_top = 3
	match_style.border_width_bottom = 3
	match_style.corner_radius_top_left = 14
	match_style.corner_radius_top_right = 14
	match_style.corner_radius_bottom_left = 14
	match_style.corner_radius_bottom_right = 14
	match_style.shadow_color = Color(0.55, 0.28, 1.0, 0.55)
	match_style.shadow_size = 14
	match_style.content_margin_left = 3
	match_style.content_margin_right = 3
	match_style.content_margin_top = 3
	match_style.content_margin_bottom = 3
	match_frame.add_theme_stylebox_override("panel", match_style)
	match_wrapper.add_child(match_frame)

	var match_bg = ColorRect.new()
	match_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	match_bg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	match_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var match_bg_mat = ShaderMaterial.new()
	match_bg_mat.shader = _get_shader("btn_frame")
	match_bg_mat.set_shader_parameter("accent_color", Color(1.0, 0.82, 0.30))
	match_bg_mat.set_shader_parameter("magic_strength", 1.25)
	match_bg.material = match_bg_mat
	match_frame.add_child(match_bg)

	var match_btn = Button.new()
	match_btn.text = "⚔️  MATCH  ✨"
	match_btn.flat = true
	match_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	match_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if GameFonts.get_card_name_font() != null:
		match_btn.add_theme_font_override("font", GameFonts.get_card_name_font())
	match_btn.add_theme_font_size_override("font_size", 36)
	match_btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.65))
	match_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	match_btn.pressed.connect(_on_match_button_pressed)
	match_frame.add_child(match_btn)

	# RIGHT COLUMN: Card Showcase + Glass Info Box
	var right_col = VBoxContainer.new()
	right_col.custom_minimum_size = Vector2(440, 0)
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.alignment = BoxContainer.ALIGNMENT_CENTER
	right_col.mouse_filter = Control.MOUSE_FILTER_PASS
	right_col.add_theme_constant_override("separation", 14)
	split_row.add_child(right_col)

	var card_stage = Control.new()
	card_stage.custom_minimum_size = Vector2(390, 480)
	card_stage.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_col.add_child(card_stage)

	_showcase_aura_rect = ColorRect.new()
	_showcase_aura_rect.position = Vector2(-60, -50)
	_showcase_aura_rect.size = Vector2(510, 580)
	_showcase_aura_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_showcase_aura_mat = ShaderMaterial.new()
	_showcase_aura_mat.shader = _get_shader("showcase_aura")
	_showcase_aura_rect.material = _showcase_aura_mat
	card_stage.add_child(_showcase_aura_rect)

	var showcase_particles = CPUParticles2D.new()
	showcase_particles.texture = _get_soft_particle_texture()
	showcase_particles.position = Vector2(195, 240)
	showcase_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	showcase_particles.emission_rect_extents = Vector2(175, 230)
	showcase_particles.amount = 26
	showcase_particles.lifetime = 1.6
	showcase_particles.direction = Vector2.UP
	showcase_particles.spread = 180.0
	showcase_particles.gravity = Vector2(0, -18)
	showcase_particles.initial_velocity_min = 8.0
	showcase_particles.initial_velocity_max = 24.0
	showcase_particles.scale_amount_min = 0.14
	showcase_particles.scale_amount_max = 0.36
	showcase_particles.color = Color(1.0, 0.96, 0.82, 0.65)
	card_stage.add_child(showcase_particles)

	_showcase_card_frame = PanelContainer.new()
	_showcase_card_frame.position = Vector2(30, 20)
	_showcase_card_frame.size = Vector2(330, 440)
	_showcase_card_frame.clip_contents = true
	_showcase_card_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_showcase_card_border = StyleBoxFlat.new()
	_showcase_card_border.bg_color = Color(0.06, 0.07, 0.11, 1.0)
	_showcase_card_border.border_color = Color(0.95, 0.78, 0.35, 0.95)
	_showcase_card_border.border_width_left = 4
	_showcase_card_border.border_width_right = 4
	_showcase_card_border.border_width_top = 4
	_showcase_card_border.border_width_bottom = 4
	_showcase_card_border.corner_radius_top_left = 14
	_showcase_card_border.corner_radius_top_right = 14
	_showcase_card_border.corner_radius_bottom_left = 14
	_showcase_card_border.corner_radius_bottom_right = 14
	_showcase_card_border.shadow_color = Color(0, 0, 0, 0.70)
	_showcase_card_border.shadow_size = 14
	_showcase_card_border.content_margin_left = 4
	_showcase_card_border.content_margin_right = 4
	_showcase_card_border.content_margin_top = 4
	_showcase_card_border.content_margin_bottom = 4
	_showcase_card_frame.add_theme_stylebox_override("panel", _showcase_card_border)
	card_stage.add_child(_showcase_card_frame)

	_showcase_portrait = TextureRect.new()
	_showcase_portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_showcase_portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_showcase_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_showcase_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_showcase_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_morph_mat = ShaderMaterial.new()
	_card_morph_mat.shader = _get_shader("card_morph")
	_card_morph_mat.set_shader_parameter("white_amount", 0.0)
	_showcase_portrait.material = _card_morph_mat
	_showcase_card_frame.add_child(_showcase_portrait)

	_showcase_white_flash = ColorRect.new()
	_showcase_white_flash.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_showcase_white_flash.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_showcase_white_flash.color = Color(1, 1, 1, 0)
	_showcase_white_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_showcase_card_frame.add_child(_showcase_white_flash)

	# Glass Info Box
	var info_glass_panel = PanelContainer.new()
	info_glass_panel.custom_minimum_size = Vector2(370, 122)
	info_glass_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	info_glass_panel.clip_contents = true
	var info_glass_style = StyleBoxFlat.new()
	info_glass_style.bg_color = Color(0.06, 0.10, 0.16, 0.35)
	info_glass_style.border_color = Color(0.76, 0.92, 1.0, 0.68)
	info_glass_style.border_width_left = 2
	info_glass_style.border_width_right = 2
	info_glass_style.border_width_top = 2
	info_glass_style.border_width_bottom = 2
	info_glass_style.corner_radius_top_left = 12
	info_glass_style.corner_radius_top_right = 12
	info_glass_style.corner_radius_bottom_left = 12
	info_glass_style.corner_radius_bottom_right = 12
	info_glass_style.shadow_color = Color(0, 0.05, 0.14, 0.50)
	info_glass_style.shadow_size = 10
	info_glass_style.content_margin_left = 2
	info_glass_style.content_margin_right = 2
	info_glass_style.content_margin_top = 2
	info_glass_style.content_margin_bottom = 2
	info_glass_panel.add_theme_stylebox_override("panel", info_glass_style)
	right_col.add_child(info_glass_panel)

	var info_glass_bg = ColorRect.new()
	info_glass_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_glass_bg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_glass_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var info_glass_mat = ShaderMaterial.new()
	info_glass_mat.shader = _get_shader("glass")
	info_glass_mat.set_shader_parameter("bg_opacity", 0.64)
	info_glass_bg.material = info_glass_mat
	info_glass_panel.add_child(info_glass_bg)

	var info_margin = MarginContainer.new()
	info_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_margin.add_theme_constant_override("margin_left", 16)
	info_margin.add_theme_constant_override("margin_right", 16)
	info_margin.add_theme_constant_override("margin_top", 10)
	info_margin.add_theme_constant_override("margin_bottom", 10)
	info_glass_panel.add_child(info_margin)

	_showcase_info_content = VBoxContainer.new()
	_showcase_info_content.alignment = BoxContainer.ALIGNMENT_CENTER
	_showcase_info_content.add_theme_constant_override("separation", 5)
	info_margin.add_child(_showcase_info_content)

	_showcase_name_label = Label.new()
	_showcase_name_label.text = "Wizard Name"
	_showcase_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if GameFonts.get_card_name_font() != null:
		_showcase_name_label.add_theme_font_override("font", GameFonts.get_card_name_font())
	_showcase_name_label.add_theme_font_size_override("font_size", 28)
	_showcase_name_label.add_theme_color_override("font_color", Color(1.0, 0.93, 0.62))
	_showcase_name_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	_showcase_name_label.add_theme_constant_override("shadow_offset_x", 2)
	_showcase_name_label.add_theme_constant_override("shadow_offset_y", 2)
	_showcase_info_content.add_child(_showcase_name_label)

	_showcase_house_type_label = Label.new()
	_showcase_house_type_label.text = "House • Role"
	_showcase_house_type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if GameFonts.get_body_font() != null:
		_showcase_house_type_label.add_theme_font_override("font", GameFonts.get_body_font())
	_showcase_house_type_label.add_theme_font_size_override("font_size", 18)
	_showcase_house_type_label.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	_showcase_info_content.add_child(_showcase_house_type_label)

	_showcase_stats_label = Label.new()
	_showcase_stats_label.text = "HP: 100  |  ATK: 10  |  DEF: 1.0  |  SKL: 15%"
	_showcase_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_showcase_stats_label.add_theme_font_override("font", ThemeDB.fallback_font)
	_showcase_stats_label.add_theme_font_size_override("font_size", 15)
	_showcase_stats_label.add_theme_color_override("font_color", Color(0.80, 0.90, 1.0, 0.95))
	_showcase_info_content.add_child(_showcase_stats_label)

	if _shuffled_cards.size() > 0:
		_apply_showcase_card(_shuffled_cards[0])

	_showcase_timer = Timer.new()
	_showcase_timer.wait_time = 7.0
	_showcase_timer.one_shot = false
	_showcase_timer.autostart = true
	_showcase_timer.timeout.connect(_transition_to_next_showcase_card)
	add_child(_showcase_timer)

func _apply_showcase_card(card: CardInstance) -> void:
	var h_col = _get_house_color(card.house)
	_showcase_aura_mat.set_shader_parameter("house_color", h_col)
	_showcase_card_border.border_color = h_col

	if card.image_path != "" and ResourceLoader.exists(card.image_path):
		_showcase_portrait.texture = load(card.image_path)

	var house_text = ""
	match card.house:
		GameEnums.House.GRYFFINDOR: house_text = "🦁 Gryffindor"
		GameEnums.House.SLYTHERIN: house_text = "🐍 Slytherin"
		GameEnums.House.RAVENCLAW: house_text = "🦅 Ravenclaw"
		GameEnums.House.HUFFLEPUFF: house_text = "🦡 Hufflepuff"

	var type_text = ""
	match card.type:
		GameEnums.CardType.SUPREME_WIZARD: type_text = "⭐ Supreme Wizard"
		GameEnums.CardType.HEALER: type_text = "💚 Healer"
		GameEnums.CardType.DUELIST: type_text = "🗡️ Duelist"
		GameEnums.CardType.DAMAGE_DEALER: type_text = "💥 Damage Dealer"

	_showcase_name_label.text = card.name
	_showcase_house_type_label.text = "%s  •  %s" % [house_text, type_text]
	_showcase_stats_label.text = "HP: %d   ATK: %d   DEF: %.2f   DODGE: %d%%" % [
		card.stats.max_hp, card.stats.base_damage, card.stats.defense, int(round(card.stats.dodge_chance * 100.0))
	]

func _transition_to_next_showcase_card() -> void:
	if not _main_menu_layer.visible or _is_transitioning_to_match or _shuffled_cards.size() <= 1:
		return

	_showcase_index = (_showcase_index + 1) % _shuffled_cards.size()
	if _showcase_index == 0:
		_prepare_shuffled_showcase()
	var next_card: CardInstance = _shuffled_cards[_showcase_index]

	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_method(func(v: float):
		_card_morph_mat.set_shader_parameter("white_amount", v)
		_showcase_aura_mat.set_shader_parameter("white_surge", v)
		_showcase_white_flash.color = Color(1, 1, 1, v * 0.92)
	, 0.0, 1.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(_showcase_info_content, "modulate:a", 0.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	tween.chain().tween_callback(func(): _apply_showcase_card(next_card))
	tween.tween_interval(0.12)

	tween.set_parallel(true)
	tween.tween_method(func(v: float):
		_card_morph_mat.set_shader_parameter("white_amount", v)
		_showcase_aura_mat.set_shader_parameter("white_surge", v)
		_showcase_white_flash.color = Color(1, 1, 1, v * 0.92)
	, 1.0, 0.0, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_showcase_info_content, "modulate:a", 1.0, 0.70).set_delay(0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _build_rules_layer() -> void:
	_rules_layer = Control.new()
	_rules_layer.anchor_right = 1.0
	_rules_layer.anchor_bottom = 1.0
	_rules_layer.visible = false
	_rules_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_rules_layer)

	var outer_margin = MarginContainer.new()
	outer_margin.anchor_right = 1.0
	outer_margin.anchor_bottom = 1.0
	outer_margin.add_theme_constant_override("margin_left", 44)
	outer_margin.add_theme_constant_override("margin_right", 44)
	outer_margin.add_theme_constant_override("margin_top", 30)
	outer_margin.add_theme_constant_override("margin_bottom", 30)
	_rules_layer.add_child(outer_margin)

	var full_glass = PanelContainer.new()
	full_glass.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	full_glass.size_flags_vertical = Control.SIZE_EXPAND_FILL
	full_glass.clip_contents = true
	var glass_style = StyleBoxFlat.new()
	glass_style.bg_color = Color(0.05, 0.08, 0.14, 0.45)
	glass_style.border_color = Color(0.75, 0.90, 1.0, 0.72)
	glass_style.border_width_left = 2
	glass_style.border_width_right = 2
	glass_style.border_width_top = 2
	glass_style.border_width_bottom = 2
	glass_style.corner_radius_top_left = 16
	glass_style.corner_radius_top_right = 16
	glass_style.corner_radius_bottom_left = 16
	glass_style.corner_radius_bottom_right = 16
	glass_style.shadow_color = Color(0, 0.04, 0.12, 0.65)
	glass_style.shadow_size = 14
	glass_style.content_margin_left = 2
	glass_style.content_margin_right = 2
	glass_style.content_margin_top = 2
	glass_style.content_margin_bottom = 2
	full_glass.add_theme_stylebox_override("panel", glass_style)
	outer_margin.add_child(full_glass)

	var glass_bg = ColorRect.new()
	glass_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	glass_bg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	glass_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glass_mat = ShaderMaterial.new()
	glass_mat.shader = _get_shader("glass")
	glass_mat.set_shader_parameter("bg_opacity", 0.78)
	glass_bg.material = glass_mat
	full_glass.add_child(glass_bg)

	var content_margin = MarginContainer.new()
	content_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_margin.add_theme_constant_override("margin_left", 28)
	content_margin.add_theme_constant_override("margin_right", 28)
	content_margin.add_theme_constant_override("margin_top", 20)
	content_margin.add_theme_constant_override("margin_bottom", 20)
	full_glass.add_child(content_margin)

	var root_vbox = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 12)
	content_margin.add_child(root_vbox)

	var header_row = HBoxContainer.new()
	root_vbox.add_child(header_row)

	var rules_title = Label.new()
	rules_title.text = "📖  GRIMOIRE OF DUELING RULES"
	rules_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if GameFonts.get_card_name_font() != null:
		rules_title.add_theme_font_override("font", GameFonts.get_card_name_font())
	rules_title.add_theme_font_size_override("font_size", 36)
	rules_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.50))
	rules_title.add_theme_color_override("font_shadow_color", Color.BLACK)
	rules_title.add_theme_constant_override("shadow_offset_x", 2)
	rules_title.add_theme_constant_override("shadow_offset_y", 2)
	header_row.add_child(rules_title)

	var back_btn = Button.new()
	back_btn.text = "⬅️  Back to Menu"
	_style_game_like_button(back_btn, Color(1.0, 0.82, 0.32), true, 20)
	back_btn.pressed.connect(_hide_rules_screen)
	header_row.add_child(back_btn)

	var top_sep = HSeparator.new()
	top_sep.modulate = Color(0.85, 0.78, 0.45, 0.65)
	root_vbox.add_child(top_sep)

	var scroll = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(scroll)

	var sections_vbox = VBoxContainer.new()
	sections_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sections_vbox.add_theme_constant_override("separation", 18)
	scroll.add_child(sections_vbox)

	_add_rule_section(sections_vbox, "⚔️ 1. CORE DUELING RULES", Color(1.0, 0.88, 0.45), [
		"• Each player draws 5 random wizards from the 40-wizard Hogwarts roster at the start of every match.",
		"• On your turn, each ready wizard may perform 1 action: Attack, cast a Main Spell, or cast your Round Spell.",
		"• Basic Attacks deal Base Damage (modified by House Synergies & active curses) and generate Cast Potential.",
		"• Generic Health Pool: At the start of every round, each player gains Generic Health Points equal to their number of living wizards. Spend 1 point to heal any living ally for +15 HP (scaled by Defense).",
		"• Victory: Eliminate all 5 of your opponent's wizards to win the duel!"
	])

	_add_rule_section(sections_vbox, "🏰 2. THE FOUR HOUSES & SYNERGIES", Color(0.68, 0.88, 1.0), [
		"🦁 Gryffindor — Bravery & Reflexes: Grants +10% Dodge Chance per living Gryffindor wizard (e.g., 2x = +20%, 3x = +30%).",
		"🐍 Slytherin — Ruthless Cunning: With 2+ living Slytherins, every extra Slytherin adds +50% Attack Damage (2x = 1.5x, 3x = 2.0x).",
		"🦅 Ravenclaw — Arcane Mastery: With 2+ living Ravenclaws, whenever one attacks, ALL fellow living Ravenclaws also gain Cast Potential.",
		"🦡 Hufflepuff — Unbreakable Loyalty: With 2+ living Hufflepuffs, using Generic Heal on one automatically heals ALL living Hufflepuff allies."
	])

	_add_rule_section(sections_vbox, "🧙 3. WIZARD ROLES", Color(0.85, 0.72, 1.0), [
		"⭐ Supreme Wizard — Legendary house leaders with superior stats, high HP, or double Cast Potential generation.",
		"🗡️ Duelist — Balanced fighters with high Dodge Chance and reliable spell-charging consistency.",
		"💥 Damage Dealer — High Base Damage strikers built to burst down priority targets quickly.",
		"💚 Healer — High Defense and Heal Potency, maximizing every Generic Heal point."
	])

	var prot = SpellCatalog.get_main_spell(GameEnums.SpellType.PROTEGO)
	var expe = SpellCatalog.get_main_spell(GameEnums.SpellType.EXPELLIARMUS)
	var cruc = SpellCatalog.get_main_spell(GameEnums.SpellType.CRUCIO)
	var avad = SpellCatalog.get_main_spell(GameEnums.SpellType.AVADA_KEDAVRA)
	_add_rule_section(sections_vbox, "✨ 4. THE 4 MAIN SPELLS (CAST POTENTIAL)", Color(0.45, 0.92, 1.0), [
		"🛡️ %s (Req: %d | Cost: %d) — %s. Persists through the opponent's full next turn." % [prot["name"], prot["required_potential"], prot["cost"], prot["description"]],
		"⚡ %s (Req: %d | Cost: %d) — %s." % [expe["name"], expe["required_potential"], expe["cost"], expe["description"]],
		"🔥 %s (Req: %d | Cost: %d) — %s." % [cruc["name"], cruc["required_potential"], cruc["cost"], cruc["description"]],
		"💀 %s (Req: %d | Cost: %d) — %s" % [avad["name"], avad["required_potential"], avad["cost"], avad["description"]]
	])

	var round_lines: Array[String] = [
		"📜 Every round, each player is dealt 1 random Round Spell. It costs ZERO Cast Potential and may be cast once per round by any ready wizard!"
	]
	for def in SpellCatalog.get_all_round_spells():
		var tag = ""
		match def["target_type"]:
			GameEnums.RoundSpellTargetType.SINGLE_ENEMY: tag = "[Single Enemy]"
			GameEnums.RoundSpellTargetType.SINGLE_ALLY: tag = "[Single Ally]"
			GameEnums.RoundSpellTargetType.ALL_ENEMIES: tag = "[All Enemies]"
			GameEnums.RoundSpellTargetType.ALL_ALLIES: tag = "[All Allies]"
		round_lines.append("%s %s %s — %s" % [def["icon"], def["name"], tag, def["description"]])

	_add_rule_section(sections_vbox, "📜 5. THE 17 RANDOM ROUND SPELLS", Color(1.0, 0.78, 0.42), round_lines)

func _add_rule_section(parent: VBoxContainer, heading: String, heading_color: Color, lines: Array) -> void:
	var box = PanelContainer.new()
	box.clip_contents = true
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.08, 0.15, 0.58)
	style.border_color = Color(heading_color.r, heading_color.g, heading_color.b, 0.45)
	style.border_width_left = 3
	style.border_width_right = 1
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	box.add_theme_stylebox_override("panel", style)
	parent.add_child(box)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 7)
	box.add_child(vbox)

	var title_lbl = Label.new()
	title_lbl.text = heading
	if GameFonts.get_spell_font() != null:
		title_lbl.add_theme_font_override("font", GameFonts.get_spell_font())
	title_lbl.add_theme_font_size_override("font_size", 24)
	title_lbl.add_theme_color_override("font_color", heading_color)
	title_lbl.add_theme_color_override("font_shadow_color", Color.BLACK)
	title_lbl.add_theme_constant_override("shadow_offset_x", 1)
	title_lbl.add_theme_constant_override("shadow_offset_y", 1)
	vbox.add_child(title_lbl)

	var sep = HSeparator.new()
	sep.modulate = Color(heading_color.r, heading_color.g, heading_color.b, 0.40)
	vbox.add_child(sep)

	for line in lines:
		var lbl = Label.new()
		lbl.text = line
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if GameFonts.get_spell_font() != null:
			lbl.add_theme_font_override("font", GameFonts.get_spell_font())
		lbl.add_theme_font_size_override("font_size", 19)
		lbl.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0, 0.96))
		vbox.add_child(lbl)

func _show_rules_screen() -> void:
	_main_menu_layer.visible = false
	_rules_layer.visible = true
	_rules_layer.modulate = Color(1, 1, 1, 0)
	var tween = create_tween()
	tween.tween_property(_rules_layer, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _hide_rules_screen() -> void:
	var tween = create_tween()
	tween.tween_property(_rules_layer, "modulate:a", 0.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_callback(func():
		_rules_layer.visible = false
		_main_menu_layer.visible = true
		_main_menu_layer.modulate = Color(1, 1, 1, 0)
		var back_tween = create_tween()
		back_tween.tween_property(_main_menu_layer, "modulate:a", 1.0, 0.30)
	)

func _build_loading_and_matchmaking_layer() -> void:
	_loading_layer = Control.new()
	_loading_layer.anchor_right = 1.0
	_loading_layer.anchor_bottom = 1.0
	_loading_layer.visible = false
	_loading_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_loading_layer)

	_loading_shader_rect = ColorRect.new()
	_loading_shader_rect.anchor_right = 1.0
	_loading_shader_rect.anchor_bottom = 1.0
	_loading_shader_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading_shader_mat = ShaderMaterial.new()
	_loading_shader_mat.shader = _get_shader("loading")
	_loading_shader_rect.material = _loading_shader_mat
	_loading_layer.add_child(_loading_shader_rect)

	_loading_particles = CPUParticles2D.new()
	_loading_particles.texture = _get_soft_particle_texture()
	_loading_particles.position = Vector2(640, 360)
	_loading_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_loading_particles.emission_sphere_radius = 210.0
	_loading_particles.amount = 42
	_loading_particles.lifetime = 1.8
	_loading_particles.spread = 180.0
	_loading_particles.gravity = Vector2(0, -16)
	_loading_particles.initial_velocity_min = 15.0
	_loading_particles.initial_velocity_max = 55.0
	_loading_particles.scale_amount_min = 0.16
	_loading_particles.scale_amount_max = 0.45
	_loading_particles.color = Color(0.55, 0.85, 1.0, 0.80)
	_loading_particles.emitting = false
	_loading_layer.add_child(_loading_particles)

	var center = CenterContainer.new()
	center.anchor_right = 1.0
	center.anchor_bottom = 1.0
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading_layer.add_child(center)

	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	center.add_child(vbox)

	_match_vs_label = Label.new()
	_match_vs_label.text = "PLAYER 1   ⚡   AI WIZARD"
	_match_vs_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_match_vs_label.visible = false
	if GameFonts.get_spell_font() != null:
		_match_vs_label.add_theme_font_override("font", GameFonts.get_spell_font())
	_match_vs_label.add_theme_font_size_override("font_size", 26)
	_match_vs_label.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	vbox.add_child(_match_vs_label)

	_loading_title_label = Label.new()
	_loading_title_label.text = "SUMMONING DUEL ARENA..."
	_loading_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if GameFonts.get_spell_font() != null:
		_loading_title_label.add_theme_font_override("font", GameFonts.get_spell_font())
	_loading_title_label.add_theme_font_size_override("font_size", 36)
	_loading_title_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.58))
	_loading_title_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	_loading_title_label.add_theme_constant_override("shadow_offset_x", 2)
	_loading_title_label.add_theme_constant_override("shadow_offset_y", 3)
	vbox.add_child(_loading_title_label)

	_loading_sub_label = Label.new()
	_loading_sub_label.text = "Weaving Arcane Enchantments & Shuffling Wizards"
	_loading_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if GameFonts.get_body_font() != null:
		_loading_sub_label.add_theme_font_override("font", GameFonts.get_body_font())
	_loading_sub_label.add_theme_font_size_override("font_size", 18)
	_loading_sub_label.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0, 0.90))
	vbox.add_child(_loading_sub_label)

func _play_fade_in_from_black() -> void:
	_fade_black_rect.visible = true
	_fade_black_rect.color = Color(0, 0, 0, 1)

	var tween = create_tween()
	tween.tween_interval(0.20)
	tween.tween_property(_fade_black_rect, "color:a", 0.0, 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func(): _fade_black_rect.visible = false)

func _on_match_button_pressed() -> void:
	if _is_transitioning_to_match:
		return
	_is_transitioning_to_match = true
	_showcase_timer.stop()
	if AudioManager.instance != null:
		AudioManager.instance.fade_out_menu_music(0.5)

	_fade_black_rect.visible = true
	_fade_black_rect.color = Color(0, 0, 0, 0)
	var to_black = create_tween()
	to_black.tween_property(_fade_black_rect, "color:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await to_black.finished
	if not is_instance_valid(self):
		return

	_main_menu_layer.visible = false
	_rules_layer.visible = false
	_menu_bg_rect.visible = false
	_vignette_rect.visible = false

	_loading_layer.visible = true
	_loading_layer.modulate = Color.WHITE
	_loading_particles.position = get_viewport_rect().size / 2.0
	_loading_particles.emitting = true

	_loading_shader_mat.set_shader_parameter("sigil_color", Color(0.35, 0.78, 1.0, 1.0))
	_loading_shader_mat.set_shader_parameter("spin_speed", 1.0)
	_loading_shader_mat.set_shader_parameter("pulse_boost", 0.0)
	_match_vs_label.visible = false
	_loading_title_label.text = "SUMMONING DUEL ARENA..."
	_loading_sub_label.text = "Weaving Arcane Enchantments & Shuffling Wizards"

	var from_black = create_tween()
	from_black.tween_property(_fade_black_rect, "color:a", 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await from_black.finished
	if not is_instance_valid(self):
		return
	_fade_black_rect.visible = false

	await get_tree().create_timer(3.4).timeout
	if not is_instance_valid(self):
		return

	if AudioManager.instance != null:
		AudioManager.instance.play_sfx("matchmaking")
	var starting_player = randi() % 2
	_match_vs_label.visible = true
	_loading_sub_label.text = "Casting Fate Sigil to Choose First Striker..."
	_loading_shader_mat.set_shader_parameter("spin_speed", 2.8)
	_loading_shader_mat.set_shader_parameter("pulse_boost", 0.65)

	for i in range(10):
		var show_p1 = (i % 2 == 0)
		var flicker_col = Color(0.28, 0.72, 1.0, 1.0) if show_p1 else Color(1.0, 0.28, 0.28, 1.0)
		_loading_shader_mat.set_shader_parameter("sigil_color", flicker_col)
		_loading_particles.color = flicker_col
		_loading_title_label.text = "🔵  PLAYER 1" if show_p1 else "🔴  AI WIZARD"
		_loading_title_label.add_theme_color_override("font_color", flicker_col)
		var step_time = 0.08 + float(i) * 0.014
		await get_tree().create_timer(step_time).timeout
		if not is_instance_valid(self):
			return

	var winner_col = Color(0.32, 0.82, 1.0, 1.0) if starting_player == 0 else Color(1.0, 0.35, 0.32, 1.0)
	_loading_shader_mat.set_shader_parameter("sigil_color", winner_col)
	_loading_shader_mat.set_shader_parameter("spin_speed", 1.2)
	_loading_shader_mat.set_shader_parameter("pulse_boost", 1.2)
	_loading_particles.color = winner_col

	if GameFonts.get_card_name_font() != null:
		_loading_title_label.add_theme_font_override("font", GameFonts.get_card_name_font())
	_loading_title_label.add_theme_font_size_override("font_size", 46)
	_loading_title_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.58))
	_loading_title_label.text = "⚡ PLAYER 1 STRIKES FIRST! ⚡" if starting_player == 0 else "⚡ AI WIZARD STRIKES FIRST! ⚡"
	_loading_sub_label.text = "Entering the Dueling Chamber..."

	await get_tree().create_timer(1.65).timeout
	if not is_instance_valid(self):
		return

	_fade_black_rect.visible = true
	_fade_black_rect.color = Color(0, 0, 0, 0)
	var fade_out_match = create_tween()
	fade_out_match.tween_property(_fade_black_rect, "color:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await fade_out_match.finished
	if not is_instance_valid(self):
		return

	_loading_particles.emitting = false
	_loading_layer.visible = false
	match_ready_to_start.emit(starting_player)

	await get_tree().create_timer(0.15).timeout
	if not is_instance_valid(self):
		return

	var fade_into_game = create_tween()
	fade_into_game.tween_property(_fade_black_rect, "color:a", 0.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await fade_into_game.finished

	if is_instance_valid(self):
		visible = false
		queue_free()

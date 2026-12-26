class_name GameController
extends Control

enum InputMode {
	IDLE,
	CARD_SELECTED,
	TARGETING_ATTACK,
	TARGETING_SPELL,
	TARGETING_PROTEGO,
	TARGETING_ROUND_SPELL_ENEMY,
	TARGETING_ROUND_SPELL_ALLY
}

static var _shaders: Dictionary = {}

var _engine: BattleEngine
var _ai: AiController
var _vfx_overlay: SpellVfxOverlay

var _header_round_label: Label
var _header_turn_label: Label
var _p1_generic_hp_count_label: Label
var _p2_generic_hp_count_label: Label
var _p1_round_spell_label: Label
var _p2_round_spell_label: Label
var _p1_synergy_label: Label
var _p2_synergy_label: Label
var _end_turn_btn: Button
var _new_match_btn: Button
var _ai_mode_toggle: CheckButton

var _opp_info_bar: HBoxContainer
var _player_info_bar: HBoxContainer
var _mid_section: HBoxContainer
var _opponent_cards_container: HBoxContainer
var _player_cards_container: HBoxContainer
var _combat_log: CombatLogUI

var _action_panel: PanelContainer
var _action_reveal_sweep: ColorRect
var _action_reveal_sweep_mat: ShaderMaterial
var _action_prompt_label: Label
var _attack_btn: Button
var _heal_btn: Button
var _round_spell_btn: Button
var _protego_btn: Button
var _expelliarmus_btn: Button
var _crucio_btn: Button
var _avada_btn: Button
var _cancel_action_btn: Button

var _game_over_modal: PanelContainer
var _game_over_label: Label
var _play_again_btn: Button

var _ai_step_timer: Timer
var _is_intro_playing: bool = false

# Turn flow settings
const AUTO_END_TURN := true
const AUTO_END_DELAY := 1.2
const TURN_TIME_LIMIT := 0.0  # seconds per human turn, 0 = timer mode off

var _auto_end_timer: Timer
var _turn_timer: Timer
var _turn_timer_label: Label
var _turn_key: String = ""

var _current_input_mode: int = InputMode.IDLE
var _selected_card_ui: CardUI = null
var _has_pending_spell: bool = false
var _pending_spell_type: int = GameEnums.SpellType.PROTEGO

var _p1_card_uis: Array[CardUI] = []
var _p2_card_uis: Array[CardUI] = []

static func _get_shader(key: String) -> Shader:
	if _shaders.has(key):
		return _shaders[key]
	var sh = Shader.new()
	match key:
		"bg":
			sh.code = """
shader_type canvas_item;

vec2 hash22(vec2 p) {
    p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
    return fract(sin(p) * 43758.5453);
}

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
        mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
        f.y
    );
}

float fbm(vec2 p) {
    float v = 0.0;
    float amp = 0.5;
    for (int i = 0; i < 4; i++) {
        v += amp * noise(p);
        p *= 2.02;
        amp *= 0.5;
    }
    return v;
}

float distToSegment(vec2 p, vec2 a, vec2 b) {
    vec2 pa = p - a, ba = b - a;
    float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
    return length(pa - ba * h);
}

vec2 getCellPoint(vec2 id, float t) {
    vec2 n = hash22(id);
    return vec2(sin(t * (0.45 + n.x * 0.4) + n.x * 6.2831), cos(t * (0.40 + n.y * 0.4) + n.y * 6.2831)) * 0.36 + 0.5;
}

void fragment() {
    vec2 uv = UV;
    float t = TIME * 0.65;

    // Aspect-corrected coordinates for crisp geometric triangles
    vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
    float aspect = res.x / max(res.y, 1.0);
    vec2 p = vec2((uv.x - 0.5) * aspect, uv.y - 0.5);

    // 1. Dominant dark obsidian-midnight base with subtle radial depth
    float radial = length(p);
    vec3 col = mix(vec3(0.055, 0.065, 0.105), vec3(0.022, 0.026, 0.048), smoothstep(0.0, 0.95, radial));

    // 2. Dynamic drifting arcane mist (two softly shifting nebula layers)
    float mist1 = fbm(p * 2.6 + vec2(t * 0.12, -t * 0.08));
    float mist2 = fbm(p * 4.2 + vec2(-t * 0.09, t * 0.11) + mist1 * 0.8);
    float mist_mask = smoothstep(0.28, 0.82, mist1 * 0.6 + mist2 * 0.4);

    vec3 mist_col_a = vec3(0.09, 0.06, 0.18); // Deep arcane violet
    vec3 mist_col_b = vec3(0.04, 0.12, 0.17); // Mystic midnight teal
    vec3 mist_col_c = vec3(0.14, 0.10, 0.06); // Faint warm amber mist
    float hue_shift = sin(t * 0.35 + p.x * 1.4) * 0.5 + 0.5;
    vec3 mist_tint = mix(mix(mist_col_a, mist_col_b, hue_shift), mist_col_c, sin(t * 0.22 + p.y * 2.0) * 0.25 + 0.25);
    col += mist_tint * mist_mask * 0.72;

    // 3. Dynamic thin geometric / triangular constellation mesh
    vec2 gp = p * 7.2 + vec2(t * 0.10, -t * 0.06);
    vec2 gid = floor(gp);
    vec2 gfrac = fract(gp);

    vec2 pts[9];
    int idx = 0;
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            vec2 offset = vec2(float(x), float(y));
            pts[idx] = offset + getCellPoint(gid + offset, t);
            idx++;
        }
    }

    float line_acc = 0.0;
    float node_acc = 0.0;
    vec2 center_pt = pts[4];

    // Connect center cell node to all 8 neighbors + diagonal triangle edges
    for (int i = 0; i < 9; i++) {
        float dn = length(gfrac - pts[i]);
        node_acc += smoothstep(0.055, 0.008, dn) * 0.65;

        if (i != 4) {
            float d_edge = distToSegment(gfrac, center_pt, pts[i]);
            float len = length(center_pt - pts[i]);
            float fade = smoothstep(1.55, 0.75, len);
            line_acc += smoothstep(0.015, 0.002, d_edge) * fade * 0.55;
        }
    }
    // Cross-edges to form crisp shifting triangles
    float d_tri1 = distToSegment(gfrac, pts[1], pts[3]);
    float d_tri2 = distToSegment(gfrac, pts[1], pts[5]);
    float d_tri3 = distToSegment(gfrac, pts[7], pts[3]);
    float d_tri4 = distToSegment(gfrac, pts[7], pts[5]);
    line_acc += smoothstep(0.014, 0.002, min(min(d_tri1, d_tri2), min(d_tri3, d_tri4))) * 0.42;

    // Color-shifting thin magical lines (subtle cyan -> violet -> warm gold)
    float color_phase = t * 0.55 + p.x * 1.8 - p.y * 1.4;
    vec3 line_col = 0.5 + 0.5 * cos(color_phase + vec3(0.0, 1.8, 3.6));
    line_col = mix(vec3(0.28, 0.62, 0.95), line_col, 0.55);

    // Gently modulate visibility by atmospheric mist so it breathes naturally
    float mesh_vis = 0.24 + 0.22 * mist_mask;
    col += line_col * clamp(line_acc, 0.0, 1.2) * mesh_vis;
    col += mix(line_col, vec3(1.0, 0.95, 0.80), 0.5) * clamp(node_acc, 0.0, 1.0) * (mesh_vis + 0.12);

    // Subtle dark vignette around screen edges
    col *= smoothstep(1.35, 0.35, radial);

    COLOR = vec4(col, 1.0);
}
"""
		"top_wood":
			sh.code = """
shader_type canvas_item;

void fragment() {
    vec2 uv = UV;
    float plank = fract(uv.y * 2.0);
    float seam = smoothstep(0.0, 0.07, plank) * smoothstep(1.0, 0.93, plank);

    float grain = sin(uv.x * 55.0 + sin(uv.y * 12.0) * 2.2) * 0.5 + 0.5;
    float fine = sin(uv.x * 140.0 + uv.y * 18.0) * 0.5 + 0.5;
    float wood_mix = grain * 0.65 + fine * 0.35;

    vec3 dark_wood = vec3(0.20, 0.11, 0.05);
    vec3 light_wood = vec3(0.39, 0.23, 0.11);
    vec3 col = mix(dark_wood, light_wood, wood_mix);

    col *= (0.80 + 0.20 * seam);
    col += vec3(0.07, 0.04, 0.02) * smoothstep(0.28, 0.0, uv.y);
    col *= mix(0.84, 1.0, smoothstep(1.0, 0.72, uv.y));

    COLOR = vec4(col, 0.96);
}
"""
		"action_panel":
			sh.code = """
shader_type canvas_item;

void fragment() {
    vec2 uv = UV;
    float t = TIME;

    // Deep enchanted indigo-obsidian gradient
    vec3 top_col = vec3(0.075, 0.065, 0.145);
    vec3 bot_col = vec3(0.035, 0.042, 0.090);
    vec3 col = mix(top_col, bot_col, uv.y);

    // Subtle breathing arcane glow from center
    float center_glow = exp(-length((uv - vec2(0.5, 0.5)) * vec2(1.4, 2.2)) * 2.4);
    col += vec3(0.16, 0.10, 0.28) * center_glow * (0.65 + 0.35 * sin(t * 1.4));

    // Subtle moving diagonal magical shimmer
    float sheen = smoothstep(0.16, 0.0, abs((uv.x * 0.65 + uv.y * 0.45) - fract(t * 0.12) * 1.5)) * 0.09;
    col += vec3(0.85, 0.72, 1.0) * sheen;

    // Double ornate inner border
    float ex = min(uv.x, 1.0 - uv.x);
    float ey = min(uv.y, 1.0 - uv.y);
    float inner_line = max(
        smoothstep(0.004, 0.001, abs(ex - 0.012)) * step(0.035, ey),
        smoothstep(0.012, 0.003, abs(ey - 0.045)) * step(0.010, ex)
    );

    // Glowing corner runes / diamond accents
    vec2 corner_d = vec2(ex, ey * 0.32);
    float corner_glow = exp(-length(corner_d) * 18.0) * (0.65 + 0.35 * sin(t * 2.2));
    float border_pulse = 0.70 + 0.30 * sin(t * 1.8 + uv.x * 8.0);

    vec3 gold_col = vec3(0.95, 0.78, 0.35);
    vec3 arcane_col = vec3(0.55, 0.40, 1.0);
    col += mix(gold_col, arcane_col, 0.32) * inner_line * 0.55 * border_pulse;
    col += gold_col * corner_glow * 0.48;

    COLOR = vec4(col, 0.94);
}
"""
		"sweep":
			sh.code = """
shader_type canvas_item;
uniform float sweep_pos : hint_range(-0.4, 1.4) = -0.4;
uniform float alpha_mult : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    float diag = UV.x * 0.85 + UV.y * 0.25;
    float band = smoothstep(0.24, 0.0, abs(diag - sweep_pos));
    vec3 col = mix(vec3(0.55, 0.78, 1.0), vec3(1.0, 0.92, 0.55), band);
    COLOR = vec4(col, band * 0.65 * alpha_mult);
}
"""
	_shaders[key] = sh
	return sh

func _ready() -> void:
	randomize()

	var audio_manager = AudioManager.new()
	add_child(audio_manager)

	_build_interface()

	_engine = BattleEngine.new(true)
	_ai = AiController.new(_engine)

	_engine.log_emitted.connect(_on_log_emitted)
	_engine.state_changed.connect(_refresh_all_ui)
	_engine.game_over.connect(_on_game_over)
	_engine.attack_executed.connect(_handle_attack_visuals)
	_engine.spell_executed.connect(_handle_spell_visuals)
	_engine.round_spell_executed.connect(_handle_round_spell_visuals)
	_engine.heal_executed.connect(_handle_heal_visuals)
	_engine.synergy_triggered.connect(_handle_synergy_visuals)
	_engine.card_defeated_by_dot.connect(func(_c):
		if AudioManager.instance != null:
			AudioManager.instance.play_sfx("card_death")
	)

	_prepare_intro_hidden_ui()

	var main_menu = MainMenuOverlay.new()
	main_menu.match_ready_to_start.connect(_begin_match_from_menu)
	add_child(main_menu)

func _begin_match_from_menu(starting_player_index: int) -> void:
	_game_over_modal.visible = false
	_ai_step_timer.stop()
	_reset_selection()
	_combat_log.clear_log()
	_prepare_intro_hidden_ui()
	_engine.start_new_match(starting_player_index)
	_refresh_all_ui()
	call_deferred("_trigger_shuffle_animation")

func _style_enchanted_button(btn: Button, accent_border: Color, is_spell_button: bool) -> void:
	var font = GameFonts.get_spell_font() if is_spell_button else GameFonts.get_body_font()
	if font != null:
		btn.add_theme_font_override("font", font)
	btn.add_theme_font_size_override("font_size", 16 if is_spell_button else 15)

	var normal = StyleBoxFlat.new()
	normal.bg_color = Color(0.10, 0.11, 0.19, 0.88)
	normal.border_color = Color(accent_border.r, accent_border.g, accent_border.b, 0.72)
	normal.border_width_left = 1
	normal.border_width_right = 1
	normal.border_width_top = 1
	normal.border_width_bottom = 2
	normal.corner_radius_top_left = 6
	normal.corner_radius_top_right = 6
	normal.corner_radius_bottom_left = 6
	normal.corner_radius_bottom_right = 6
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 4
	normal.content_margin_bottom = 4

	var hover = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.16, 0.18, 0.30, 0.96)
	hover.border_color = Color(accent_border.r, accent_border.g, accent_border.b, 1.0)

	var pressed = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.07, 0.08, 0.14, 0.98)

	var disabled = normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.06, 0.07, 0.10, 0.50)
	disabled.border_color = Color(0.30, 0.32, 0.40, 0.35)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)

func _build_interface() -> void:
	anchor_right = 1.0
	anchor_bottom = 1.0

	if GameFonts.get_body_font() != null:
		var body_f = GameFonts.get_body_font()
		var t = Theme.new()
		t.default_font = body_f
		t.set_font("font", "Label", body_f)
		t.set_font("font", "Button", body_f)
		t.set_font("font", "CheckButton", body_f)
		t.set_font("normal_font", "RichTextLabel", body_f)
		t.set_font("bold_font", "RichTextLabel", body_f)
		theme = t

	# 0. Dynamic Dark Magical Shader Background
	var bg = ColorRect.new()
	bg.anchor_right = 1.0
	bg.anchor_bottom = 1.0
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg_mat = ShaderMaterial.new()
	bg_mat.shader = _get_shader("bg")
	bg.material = bg_mat
	add_child(bg)

	var main_layout = VBoxContainer.new()
	main_layout.anchor_right = 1.0
	main_layout.anchor_bottom = 1.0
	main_layout.offset_left = 16
	main_layout.offset_right = -16
	main_layout.offset_top = 10
	main_layout.offset_bottom = -10
	main_layout.add_theme_constant_override("separation", 8)
	add_child(main_layout)

	# 1. Top Header Bar inside Wooden Deck Bar
	var top_bar_panel = PanelContainer.new()
	top_bar_panel.clip_contents = true
	top_bar_panel.custom_minimum_size = Vector2(0, 44)
	var top_wood_style = StyleBoxFlat.new()
	top_wood_style.bg_color = Color(0.22, 0.13, 0.06, 0.96)
	top_wood_style.border_color = Color(0.62, 0.42, 0.18, 0.95)
	top_wood_style.border_width_left = 2
	top_wood_style.border_width_right = 2
	top_wood_style.border_width_top = 2
	top_wood_style.border_width_bottom = 2
	top_wood_style.corner_radius_top_left = 8
	top_wood_style.corner_radius_top_right = 8
	top_wood_style.corner_radius_bottom_left = 8
	top_wood_style.corner_radius_bottom_right = 8
	top_wood_style.shadow_color = Color(0, 0, 0, 0.55)
	top_wood_style.shadow_size = 6
	top_wood_style.content_margin_left = 2
	top_wood_style.content_margin_right = 2
	top_wood_style.content_margin_top = 2
	top_wood_style.content_margin_bottom = 2
	top_bar_panel.add_theme_stylebox_override("panel", top_wood_style)
	main_layout.add_child(top_bar_panel)

	var top_wood_bg = ColorRect.new()
	top_wood_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_wood_bg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_wood_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw_mat = ShaderMaterial.new()
	tw_mat.shader = _get_shader("top_wood")
	top_wood_bg.material = tw_mat
	top_bar_panel.add_child(top_wood_bg)

	var top_margin = MarginContainer.new()
	top_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_margin.mouse_filter = Control.MOUSE_FILTER_PASS
	top_margin.add_theme_constant_override("margin_left", 14)
	top_margin.add_theme_constant_override("margin_right", 14)
	top_margin.add_theme_constant_override("margin_top", 5)
	top_margin.add_theme_constant_override("margin_bottom", 5)
	top_bar_panel.add_child(top_margin)

	var top_bar = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	top_margin.add_child(top_bar)

	_header_round_label = Label.new()
	_header_round_label.text = "Round: 1"
	_header_round_label.add_theme_font_size_override("font_size", 19)
	_header_round_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
	_header_round_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	_header_round_label.add_theme_constant_override("shadow_offset_x", 1)
	_header_round_label.add_theme_constant_override("shadow_offset_y", 1)
	top_bar.add_child(_header_round_label)

	top_bar.add_child(VSeparator.new())

	_header_turn_label = Label.new()
	_header_turn_label.text = "Turn: Player 1"
	_header_turn_label.add_theme_font_size_override("font_size", 19)
	_header_turn_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	_header_turn_label.add_theme_constant_override("shadow_offset_x", 1)
	_header_turn_label.add_theme_constant_override("shadow_offset_y", 1)
	top_bar.add_child(_header_turn_label)

	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(spacer)

	_turn_timer_label = Label.new()
	_turn_timer_label.visible = false
	_turn_timer_label.add_theme_font_size_override("font_size", 19)
	_turn_timer_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
	top_bar.add_child(_turn_timer_label)

	_ai_mode_toggle = CheckButton.new()
	_ai_mode_toggle.text = "AI Opponent"
	_ai_mode_toggle.button_pressed = true
	_ai_mode_toggle.toggled.connect(_on_ai_toggle_changed)
	top_bar.add_child(_ai_mode_toggle)

	_end_turn_btn = Button.new()
	_end_turn_btn.text = "⏩ End Turn"
	_style_enchanted_button(_end_turn_btn, Color(0.92, 0.72, 0.30), false)
	_end_turn_btn.pressed.connect(_on_end_turn_pressed)
	top_bar.add_child(_end_turn_btn)

	_new_match_btn = Button.new()
	_new_match_btn.text = "🔄 New Match"
	_style_enchanted_button(_new_match_btn, Color(0.65, 0.55, 0.95), false)
	_new_match_btn.pressed.connect(_on_new_match_pressed)
	top_bar.add_child(_new_match_btn)

	# 2. Opponent Info Bar
	_opp_info_bar = HBoxContainer.new()
	_opp_info_bar.add_theme_constant_override("separation", 10)
	main_layout.add_child(_opp_info_bar)

	var opp_title = Label.new()
	opp_title.text = "🔴 Opponent:"
	opp_title.add_theme_font_size_override("font_size", 14)
	_opp_info_bar.add_child(opp_title)

	var opp_pool = _create_pool_badge()
	_p2_generic_hp_count_label = opp_pool["label"]
	_opp_info_bar.add_child(opp_pool["panel"])

	var opp_spell = _create_round_spell_badge()
	_p2_round_spell_label = opp_spell["label"]
	_opp_info_bar.add_child(opp_spell["panel"])

	var opp_spacer = Control.new()
	opp_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_opp_info_bar.add_child(opp_spacer)

	_p2_synergy_label = Label.new()
	_p2_synergy_label.text = "Active Synergies: None"
	_p2_synergy_label.add_theme_font_size_override("font_size", 14)
	_p2_synergy_label.add_theme_color_override("font_color", Color(0.9, 0.7, 1.0))
	_opp_info_bar.add_child(_p2_synergy_label)

	# 3. Opponent Hand Row
	_opponent_cards_container = HBoxContainer.new()
	_opponent_cards_container.alignment = BoxContainer.ALIGNMENT_CENTER
	_opponent_cards_container.custom_minimum_size = Vector2(0, 260)
	_opponent_cards_container.add_theme_constant_override("separation", 10)
	main_layout.add_child(_opponent_cards_container)

	# 4. Middle Section (Action Panel + Combat Log)
	_mid_section = HBoxContainer.new()
	_mid_section.custom_minimum_size = Vector2(0, 140)
	_mid_section.add_theme_constant_override("separation", 12)
	main_layout.add_child(_mid_section)

	_action_panel = PanelContainer.new()
	_action_panel.custom_minimum_size = Vector2(580, 140)
	_action_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action_panel.clip_contents = true
	var action_style = StyleBoxFlat.new()
	action_style.bg_color = Color(0.05, 0.05, 0.11, 0.94)
	action_style.border_color = Color(0.86, 0.68, 0.30, 0.90)
	action_style.border_width_left = 2
	action_style.border_width_right = 2
	action_style.border_width_top = 2
	action_style.border_width_bottom = 2
	action_style.corner_radius_top_left = 10
	action_style.corner_radius_top_right = 10
	action_style.corner_radius_bottom_left = 10
	action_style.corner_radius_bottom_right = 10
	action_style.shadow_color = Color(0.28, 0.14, 0.55, 0.45)
	action_style.shadow_size = 8
	action_style.content_margin_left = 2
	action_style.content_margin_right = 2
	action_style.content_margin_top = 2
	action_style.content_margin_bottom = 2
	_action_panel.add_theme_stylebox_override("panel", action_style)
	_mid_section.add_child(_action_panel)

	var action_bg = ColorRect.new()
	action_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_bg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	action_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var act_mat = ShaderMaterial.new()
	act_mat.shader = _get_shader("action_panel")
	action_bg.material = act_mat
	_action_panel.add_child(action_bg)

	var action_margin = MarginContainer.new()
	action_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	action_margin.mouse_filter = Control.MOUSE_FILTER_PASS
	action_margin.add_theme_constant_override("margin_left", 14)
	action_margin.add_theme_constant_override("margin_right", 14)
	action_margin.add_theme_constant_override("margin_top", 8)
	action_margin.add_theme_constant_override("margin_bottom", 8)
	_action_panel.add_child(action_margin)

	var action_vbox = VBoxContainer.new()
	action_vbox.add_theme_constant_override("separation", 6)
	action_margin.add_child(action_vbox)

	_action_prompt_label = Label.new()
	_action_prompt_label.text = "✨ Select one of your ready wizards to take action."
	_action_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_action_prompt_label.add_theme_font_size_override("font_size", 16)
	_action_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.58))
	action_vbox.add_child(_action_prompt_label)

	var action_sep = HSeparator.new()
	action_sep.modulate = Color(0.88, 0.72, 0.35, 0.55)
	action_vbox.add_child(action_sep)

	var row1 = HBoxContainer.new()
	row1.alignment = BoxContainer.ALIGNMENT_CENTER
	row1.add_theme_constant_override("separation", 8)
	action_vbox.add_child(row1)

	_attack_btn = Button.new()
	_attack_btn.text = "⚔️ Attack"
	_style_enchanted_button(_attack_btn, Color(0.95, 0.38, 0.30), false)
	_attack_btn.pressed.connect(_on_attack_clicked)
	row1.add_child(_attack_btn)

	_heal_btn = Button.new()
	_heal_btn.text = "💚 Generic Heal"
	_style_enchanted_button(_heal_btn, Color(0.28, 0.88, 0.48), false)
	_heal_btn.pressed.connect(_on_heal_clicked)
	row1.add_child(_heal_btn)

	_round_spell_btn = Button.new()
	_round_spell_btn.text = "📜 Round Spell"
	_style_enchanted_button(_round_spell_btn, Color(1.0, 0.82, 0.30), true)
	_round_spell_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52))
	_round_spell_btn.pressed.connect(_on_round_spell_clicked)
	row1.add_child(_round_spell_btn)

	_cancel_action_btn = Button.new()
	_cancel_action_btn.text = "❌ Cancel"
	_style_enchanted_button(_cancel_action_btn, Color(0.65, 0.68, 0.78), false)
	_cancel_action_btn.pressed.connect(_on_cancel_clicked)
	row1.add_child(_cancel_action_btn)

	var row2 = HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 8)
	action_vbox.add_child(row2)

	_protego_btn = Button.new()
	_protego_btn.text = "🛡️ Protego (2)"
	_protego_btn.tooltip_text = "Protego Shield Charm: Immune to all enemy spells for 1 round"
	_style_enchanted_button(_protego_btn, Color(0.35, 0.85, 1.0), true)
	_protego_btn.pressed.connect(func(): _on_spell_clicked(GameEnums.SpellType.PROTEGO))
	row2.add_child(_protego_btn)

	_expelliarmus_btn = Button.new()
	_expelliarmus_btn.text = "⚡ Expelliarmus (4)"
	_expelliarmus_btn.tooltip_text = "Disarms enemy card for 1 round (cannot attack or cast)"
	_style_enchanted_button(_expelliarmus_btn, Color(1.0, 0.25, 0.68), true)
	_expelliarmus_btn.pressed.connect(func(): _on_spell_clicked(GameEnums.SpellType.EXPELLIARMUS))
	row2.add_child(_expelliarmus_btn)

	_crucio_btn = Button.new()
	_crucio_btn.text = "🔥 Crucio (6)"
	_crucio_btn.tooltip_text = "Permanent Dark Curse: Deals 8 damage each round until defeated"
	_style_enchanted_button(_crucio_btn, Color(0.75, 0.28, 1.0), true)
	_crucio_btn.pressed.connect(func(): _on_spell_clicked(GameEnums.SpellType.CRUCIO))
	row2.add_child(_crucio_btn)

	_avada_btn = Button.new()
	_avada_btn.text = "💀 Avada Kedavra (8)"
	_avada_btn.tooltip_text = "The Killing Curse: Instantly eliminates enemy card!"
	_style_enchanted_button(_avada_btn, Color(0.15, 0.98, 0.42), true)
	_avada_btn.pressed.connect(func(): _on_spell_clicked(GameEnums.SpellType.AVADA_KEDAVRA))
	row2.add_child(_avada_btn)

	_action_reveal_sweep = ColorRect.new()
	_action_reveal_sweep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action_reveal_sweep.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_action_reveal_sweep.visible = false
	_action_reveal_sweep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_action_reveal_sweep_mat = ShaderMaterial.new()
	_action_reveal_sweep_mat.shader = _get_shader("sweep")
	_action_reveal_sweep.material = _action_reveal_sweep_mat
	_action_panel.add_child(_action_reveal_sweep)

	_combat_log = CombatLogUI.new()
	_combat_log.custom_minimum_size = Vector2(400, 140)
	_combat_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mid_section.add_child(_combat_log)

	# 5. Player Info Bar
	_player_info_bar = HBoxContainer.new()
	_player_info_bar.add_theme_constant_override("separation", 10)
	main_layout.add_child(_player_info_bar)

	var player_title = Label.new()
	player_title.text = "🔵 Your Wizards (Player):"
	player_title.add_theme_font_size_override("font_size", 14)
	_player_info_bar.add_child(player_title)

	var p1_pool = _create_pool_badge()
	_p1_generic_hp_count_label = p1_pool["label"]
	_player_info_bar.add_child(p1_pool["panel"])

	var p1_spell = _create_round_spell_badge()
	_p1_round_spell_label = p1_spell["label"]
	_player_info_bar.add_child(p1_spell["panel"])

	var p1_spacer = Control.new()
	p1_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_player_info_bar.add_child(p1_spacer)

	_p1_synergy_label = Label.new()
	_p1_synergy_label.text = "Active Synergies: None"
	_p1_synergy_label.add_theme_font_size_override("font_size", 14)
	_p1_synergy_label.add_theme_color_override("font_color", Color(0.9, 0.7, 1.0))
	_player_info_bar.add_child(_p1_synergy_label)

	# 6. Player Hand Row
	_player_cards_container = HBoxContainer.new()
	_player_cards_container.alignment = BoxContainer.ALIGNMENT_CENTER
	_player_cards_container.custom_minimum_size = Vector2(0, 260)
	_player_cards_container.add_theme_constant_override("separation", 10)
	main_layout.add_child(_player_cards_container)

	# 7. Spell VFX Overlay
	_vfx_overlay = SpellVfxOverlay.new()
	add_child(_vfx_overlay)

	# 8. Game Over Modal
	_game_over_modal = PanelContainer.new()
	_game_over_modal.visible = false
	_game_over_modal.anchor_right = 1.0
	_game_over_modal.anchor_bottom = 1.0
	var modal_style = StyleBoxFlat.new()
	modal_style.bg_color = Color(0, 0, 0, 0.88)
	_game_over_modal.add_theme_stylebox_override("panel", modal_style)
	add_child(_game_over_modal)

	var modal_center = CenterContainer.new()
	modal_center.anchor_right = 1.0
	modal_center.anchor_bottom = 1.0
	_game_over_modal.add_child(modal_center)

	var modal_box = VBoxContainer.new()
	modal_box.add_theme_constant_override("separation", 16)
	modal_center.add_child(modal_box)

	_game_over_label = Label.new()
	_game_over_label.text = "🏆 VICTORY! Player 1 Won!"
	_game_over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if GameFonts.get_card_name_font() != null:
		_game_over_label.add_theme_font_override("font", GameFonts.get_card_name_font())
	_game_over_label.add_theme_font_size_override("font_size", 36)
	_game_over_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	modal_box.add_child(_game_over_label)

	_play_again_btn = Button.new()
	_play_again_btn.text = "🔄 Play Again (New Duel)"
	_play_again_btn.custom_minimum_size = Vector2(220, 44)
	_style_enchanted_button(_play_again_btn, Color(1.0, 0.82, 0.30), false)
	_play_again_btn.pressed.connect(_on_new_match_pressed)
	modal_box.add_child(_play_again_btn)

	_ai_step_timer = Timer.new()
	_ai_step_timer.wait_time = 0.9
	_ai_step_timer.one_shot = true
	_ai_step_timer.timeout.connect(_on_ai_step)
	add_child(_ai_step_timer)

	_auto_end_timer = Timer.new()
	_auto_end_timer.one_shot = true
	_auto_end_timer.timeout.connect(_on_auto_end_timeout)
	add_child(_auto_end_timer)

	_turn_timer = Timer.new()
	_turn_timer.one_shot = true
	_turn_timer.timeout.connect(_on_turn_time_up)
	add_child(_turn_timer)

func _create_pool_badge() -> Dictionary:
	var badge = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.12, 0.18, 0.85)
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.corner_radius_bottom_left = 14
	style.corner_radius_bottom_right = 14
	style.border_width_left = 1
	style.border_width_right = 1
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.35, 0.45, 0.65, 0.75)
	style.content_margin_left = 8
	style.content_margin_right = 10
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	badge.add_theme_stylebox_override("panel", style)

	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	badge.add_child(row)

	var heart_img = TextureRect.new()
	heart_img.custom_minimum_size = Vector2(20, 20)
	heart_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	heart_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists("res://assets/images/heart.png"):
		heart_img.texture = load("res://assets/images/heart.png")
	elif ResourceLoader.exists("res://assets/images/heart.jpg"):
		heart_img.texture = load("res://assets/images/heart.jpg")
	row.add_child(heart_img)

	var count_label = Label.new()
	count_label.text = "0"
	count_label.add_theme_font_size_override("font_size", 13)
	count_label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.5))
	row.add_child(count_label)

	return {"panel": badge, "label": count_label}

func _create_round_spell_badge() -> Dictionary:
	var badge = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.11, 0.22, 0.88)
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.corner_radius_bottom_left = 14
	style.corner_radius_bottom_right = 14
	style.border_width_left = 1
	style.border_width_right = 1
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.82, 0.66, 0.28, 0.85)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	badge.add_theme_stylebox_override("panel", style)

	var spell_label = Label.new()
	spell_label.text = "📜 Round Spell: -"
	if GameFonts.get_spell_font() != null:
		spell_label.add_theme_font_override("font", GameFonts.get_spell_font())
	spell_label.add_theme_font_size_override("font_size", 14)
	spell_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.55))
	badge.add_child(spell_label)

	return {"panel": badge, "label": spell_label}

func _format_round_spell_badge(player: PlayerState) -> String:
	if not player.has_round_spell:
		return "📜 Round Spell: None"
	var def = SpellCatalog.get_round_spell(player.current_round_spell)
	if player.has_used_round_spell_this_round:
		return "📜 %s (Used)" % def["name"]
	return "📜 %s %s" % [def["icon"], def["name"]]

func _prepare_intro_hidden_ui() -> void:
	_is_intro_playing = true
	_turn_key = ""
	_auto_end_timer.stop()
	_turn_timer.stop()
	_mid_section.modulate = Color(1, 1, 1, 0)
	_opp_info_bar.modulate = Color(1, 1, 1, 0)
	_player_info_bar.modulate = Color(1, 1, 1, 0)

func _reveal_middle_ui_with_magic() -> void:
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(_mid_section, "modulate:a", 1.0, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_opp_info_bar, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_player_info_bar, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	_action_reveal_sweep.visible = true
	_action_reveal_sweep_mat.set_shader_parameter("alpha_mult", 1.0)
	_action_reveal_sweep_mat.set_shader_parameter("sweep_pos", -0.35)

	var sweep_tween = create_tween()
	sweep_tween.tween_method(func(v: float): _action_reveal_sweep_mat.set_shader_parameter("sweep_pos", v), -0.35, 1.35, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sweep_tween.tween_callback(func():
		_action_reveal_sweep.visible = false
		_action_reveal_sweep_mat.set_shader_parameter("alpha_mult", 0.0)
	)

	var action_center = _action_panel.global_position + _action_panel.size / 2.0
	var log_center = _combat_log.global_position + _combat_log.size / 2.0
	_vfx_overlay.spawn_magical_sparkles(action_center, Color(1.0, 0.86, 0.42, 0.9), 24)
	_vfx_overlay.spawn_magical_sparkles(log_center, Color(0.60, 0.88, 1.0, 0.85), 20)

func _rebuild_card_uis() -> void:
	for child in _opponent_cards_container.get_children():
		child.queue_free()
	for child in _player_cards_container.get_children():
		child.queue_free()
	_p1_card_uis.clear()
	_p2_card_uis.clear()

	for card in _engine.player2.cards:
		var card_ui = CardUI.new()
		card_ui.bind_card(card)
		card_ui.card_clicked.connect(_on_card_clicked)
		_opponent_cards_container.add_child(card_ui)
		_p2_card_uis.append(card_ui)

	for card in _engine.player1.cards:
		var card_ui = CardUI.new()
		card_ui.bind_card(card)
		card_ui.card_clicked.connect(_on_card_clicked)
		_player_cards_container.add_child(card_ui)
		_p1_card_uis.append(card_ui)

func _trigger_shuffle_animation() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(self) or not is_instance_valid(_vfx_overlay):
		return

	var deal_order: Array = []
	var max_count = maxi(_p1_card_uis.size(), _p2_card_uis.size())
	for i in range(max_count):
		if i < _p1_card_uis.size():
			deal_order.append(_p1_card_uis[i])
		if i < _p2_card_uis.size():
			deal_order.append(_p2_card_uis[i])

	if AudioManager.instance != null:
		AudioManager.instance.play_sfx("card_shuffle")
	_vfx_overlay.play_deck_deal_sequence(deal_order, func():
		_is_intro_playing = false
		_reveal_middle_ui_with_magic()
		_refresh_all_ui()
	)

func _refresh_all_ui() -> void:
	if _p1_card_uis.size() != _engine.player1.cards.size() or _p2_card_uis.size() != _engine.player2.cards.size():
		_rebuild_card_uis()
	else:
		for i in range(_engine.player1.cards.size()):
			_p1_card_uis[i].bind_card(_engine.player1.cards[i])
		for i in range(_engine.player2.cards.size()):
			_p2_card_uis[i].bind_card(_engine.player2.cards[i])

	_header_round_label.text = "Round: %d" % _engine.current_round
	_header_turn_label.text = "Turn: %s" % _engine.active_player().name
	_header_turn_label.add_theme_color_override("font_color", Color(0.55, 0.82, 1.0) if _engine.active_player_index == 0 else Color(1.0, 0.50, 0.48))

	_p1_generic_hp_count_label.text = str(_engine.player1.generic_health_points)
	_p2_generic_hp_count_label.text = str(_engine.player2.generic_health_points)

	_p1_round_spell_label.text = _format_round_spell_badge(_engine.player1)
	_p2_round_spell_label.text = _format_round_spell_badge(_engine.player2)

	if _engine.player1.has_round_spell:
		_p1_round_spell_label.tooltip_text = SpellCatalog.get_round_spell(_engine.player1.current_round_spell)["description"]
	if _engine.player2.has_round_spell:
		_p2_round_spell_label.tooltip_text = SpellCatalog.get_round_spell(_engine.player2.current_round_spell)["description"]

	_p1_synergy_label.text = _format_synergy_text(_engine.player1)
	_p2_synergy_label.text = _format_synergy_text(_engine.player2)

	_update_action_panel_state()
	_update_targeting_highlights()

	if not _is_intro_playing and not _engine.is_game_over and _engine.active_player_index == 1 and _engine.player2.is_ai:
		_action_prompt_label.text = "🤖 AI Opponent is contemplating its action..."
		if _ai_step_timer.is_stopped():
			_ai_step_timer.start(0.85)

	_update_turn_flow()

func _is_human_turn() -> bool:
	if _is_intro_playing or _engine.is_game_over:
		return false
	return _engine.active_player_index == 0 or not _engine.player2.is_ai

func _has_ready_card() -> bool:
	for card in _engine.active_player().cards:
		if card.can_act():
			return true
	return false

# Handles automatic turn passing and the optional turn timer
func _update_turn_flow() -> void:
	var key := "%d-%d" % [_engine.current_round, _engine.active_player_index]
	if key != _turn_key:
		_turn_key = key
		_auto_end_timer.stop()
		_turn_timer.stop()

	if not _is_human_turn():
		_auto_end_timer.stop()
		_turn_timer.stop()
		return

	if AUTO_END_TURN and not _has_ready_card():
		_action_prompt_label.text = "⏳ No wizard can act. Passing the turn..."
		if _auto_end_timer.is_stopped():
			_auto_end_timer.start(AUTO_END_DELAY)

	if TURN_TIME_LIMIT > 0.0 and _turn_timer.is_stopped():
		_turn_timer.start(TURN_TIME_LIMIT)

func _on_auto_end_timeout() -> void:
	if _is_human_turn() and not _has_ready_card():
		_on_end_turn_pressed()

func _on_turn_time_up() -> void:
	if _is_human_turn():
		_combat_log.add_log("⏰ Time is up for %s!" % _engine.active_player().name)
		_on_end_turn_pressed()

func _process(_delta: float) -> void:
	if _turn_timer == null:
		return
	_turn_timer_label.visible = not _turn_timer.is_stopped()
	if _turn_timer_label.visible:
		_turn_timer_label.text = "⏱ %d" % int(ceil(_turn_timer.time_left))

func _format_synergy_text(player: PlayerState) -> String:
	var synergies = player.get_synergies()
	if synergies.size() == 0:
		return "Active Synergies: None"
	var parts: Array[String] = []
	for s in synergies:
		parts.append(s["description"])
	return "Synergies: " + " | ".join(parts)

func _update_round_spell_button_text() -> void:
	var player = _engine.active_player()
	if player.has_round_spell:
		var def = SpellCatalog.get_round_spell(player.current_round_spell)
		if player.has_used_round_spell_this_round:
			_round_spell_btn.text = "📜 %s (Used)" % def["name"]
		else:
			_round_spell_btn.text = "%s %s (Free)" % [def["icon"], def["name"]]
		_round_spell_btn.tooltip_text = "[Round Spell - 1x per round] %s" % def["description"]
	else:
		_round_spell_btn.text = "📜 Round Spell"
		_round_spell_btn.tooltip_text = ""

func _update_action_panel_state() -> void:
	var is_human_turn = not _is_intro_playing and ((_engine.active_player_index == 0) or (not _engine.player2.is_ai and _engine.active_player_index == 1))
	_end_turn_btn.disabled = not is_human_turn or _engine.is_game_over
	_update_round_spell_button_text()
	_heal_btn.text = "💚 Generic Heal"

	if not is_human_turn or _engine.is_game_over:
		_set_action_buttons_enabled(false)
		return

	match _current_input_mode:
		InputMode.IDLE:
			_action_prompt_label.text = "✨ Select one of your ready wizards to take action."
			_set_action_buttons_enabled(false)
		InputMode.CARD_SELECTED:
			if _selected_card_ui == null or _selected_card_ui.card_data == null or not _is_selectable(_selected_card_ui.card_data):
				_current_input_mode = InputMode.IDLE
				_update_action_panel_state()
				return
			var card = _selected_card_ui.card_data
			_action_prompt_label.text = "🧙 %s selected. Choose an action:" % card.name
			var ready: bool = card.can_act()
			_heal_btn.text = "💚 Generic Heal (+%d HP)" % _engine.active_player().heal_amount(card)
			_attack_btn.disabled = not ready
			_cancel_action_btn.disabled = false
			_heal_btn.disabled = not card.can_receive_heal()
			_round_spell_btn.disabled = not ready or not _engine.active_player().can_use_round_spell()

			_protego_btn.disabled = not ready or card.cast_potential < SpellCatalog.get_main_spell(GameEnums.SpellType.PROTEGO)["required_potential"]
			_expelliarmus_btn.disabled = not ready or card.cast_potential < SpellCatalog.get_main_spell(GameEnums.SpellType.EXPELLIARMUS)["required_potential"]
			_crucio_btn.disabled = not ready or card.cast_potential < SpellCatalog.get_main_spell(GameEnums.SpellType.CRUCIO)["required_potential"]
			_avada_btn.disabled = not ready or card.cast_potential < SpellCatalog.get_main_spell(GameEnums.SpellType.AVADA_KEDAVRA)["required_potential"]
		InputMode.TARGETING_ATTACK:
			_action_prompt_label.text = "🎯 Select an enemy wizard to attack (click the highlighted card):"
			_set_action_buttons_enabled(false)
			_cancel_action_btn.disabled = false
		InputMode.TARGETING_SPELL:
			var sname: String = SpellCatalog.get_main_spell(_pending_spell_type)["name"]
			_action_prompt_label.text = "🔮 Select an enemy target for spell %s:" % sname
			_set_action_buttons_enabled(false)
			_cancel_action_btn.disabled = false
		InputMode.TARGETING_PROTEGO:
			_action_prompt_label.text = "🛡️ Select a friendly wizard to shield with Protego:"
			_set_action_buttons_enabled(false)
			_cancel_action_btn.disabled = false
		InputMode.TARGETING_ROUND_SPELL_ENEMY:
			var def = SpellCatalog.get_round_spell(_engine.active_player().current_round_spell)
			_action_prompt_label.text = "%s Select an enemy wizard for %s:" % [def["icon"], def["name"]]
			_set_action_buttons_enabled(false)
			_cancel_action_btn.disabled = false
		InputMode.TARGETING_ROUND_SPELL_ALLY:
			var def = SpellCatalog.get_round_spell(_engine.active_player().current_round_spell)
			_action_prompt_label.text = "%s Select a friendly wizard for %s:" % [def["icon"], def["name"]]
			_set_action_buttons_enabled(false)
			_cancel_action_btn.disabled = false

# A card can be picked to act, or just to be healed
func _is_selectable(card: CardInstance) -> bool:
	return card.can_act() or card.can_receive_heal()

func _set_action_buttons_enabled(enabled: bool) -> void:
	_attack_btn.disabled = not enabled
	_heal_btn.disabled = not enabled
	_round_spell_btn.disabled = not enabled
	_protego_btn.disabled = not enabled
	_expelliarmus_btn.disabled = not enabled
	_crucio_btn.disabled = not enabled
	_avada_btn.disabled = not enabled
	_cancel_action_btn.disabled = not enabled

func _update_targeting_highlights() -> void:
	var active_hand = _p1_card_uis if _engine.active_player_index == 0 else _p2_card_uis
	var opp_hand = _p2_card_uis if _engine.active_player_index == 0 else _p1_card_uis

	for c in _p1_card_uis:
		c.set_selected(false)
		c.set_targetable(false)
	for c in _p2_card_uis:
		c.set_selected(false)
		c.set_targetable(false)

	if _selected_card_ui != null:
		_selected_card_ui.set_selected(true)

	if _current_input_mode in [InputMode.TARGETING_ATTACK, InputMode.TARGETING_SPELL, InputMode.TARGETING_ROUND_SPELL_ENEMY]:
		for enemy in opp_hand:
			if enemy.card_data != null and enemy.card_data.is_alive():
				enemy.set_targetable(true)
	elif _current_input_mode in [InputMode.TARGETING_PROTEGO, InputMode.TARGETING_ROUND_SPELL_ALLY]:
		for ally in active_hand:
			if ally.card_data != null and ally.card_data.is_alive():
				ally.set_targetable(true)

func _on_card_clicked(clicked_ui: CardUI) -> void:
	if _is_intro_playing or _engine.is_game_over:
		return
	var card = clicked_ui.card_data
	if card == null:
		return

	var is_own = card.owner_player_index == _engine.active_player_index

	match _current_input_mode:
		InputMode.IDLE:
			if is_own and _is_selectable(card):
				if AudioManager.instance != null:
					AudioManager.instance.play_sfx("card_select")
				_selected_card_ui = clicked_ui
				_current_input_mode = InputMode.CARD_SELECTED
				_update_action_panel_state()
				_update_targeting_highlights()
		InputMode.CARD_SELECTED:
			if is_own and _is_selectable(card):
				if AudioManager.instance != null:
					AudioManager.instance.play_sfx("card_select")
				_selected_card_ui = clicked_ui
				_update_action_panel_state()
				_update_targeting_highlights()
		InputMode.TARGETING_ATTACK:
			if not is_own and card.is_alive() and _selected_card_ui != null and _selected_card_ui.card_data != null:
				_engine.execute_attack(_selected_card_ui.card_data, card)
				_reset_selection()
		InputMode.TARGETING_SPELL:
			if not is_own and card.is_alive() and _selected_card_ui != null and _selected_card_ui.card_data != null and _has_pending_spell:
				_engine.execute_spell(_selected_card_ui.card_data, _pending_spell_type, card)
				_reset_selection()
		InputMode.TARGETING_PROTEGO:
			if is_own and card.is_alive() and _selected_card_ui != null and _selected_card_ui.card_data != null:
				_engine.execute_spell(_selected_card_ui.card_data, GameEnums.SpellType.PROTEGO, card)
				_reset_selection()
		InputMode.TARGETING_ROUND_SPELL_ENEMY:
			if not is_own and card.is_alive() and _selected_card_ui != null and _selected_card_ui.card_data != null:
				_engine.execute_round_spell(_selected_card_ui.card_data, card)
				_reset_selection()
		InputMode.TARGETING_ROUND_SPELL_ALLY:
			if is_own and card.is_alive() and _selected_card_ui != null and _selected_card_ui.card_data != null:
				_engine.execute_round_spell(_selected_card_ui.card_data, card)
				_reset_selection()

func _on_attack_clicked() -> void:
	if _selected_card_ui == null or _selected_card_ui.card_data == null or not _selected_card_ui.card_data.can_act():
		return
	_current_input_mode = InputMode.TARGETING_ATTACK
	_update_action_panel_state()
	_update_targeting_highlights()

func _on_heal_clicked() -> void:
	if _selected_card_ui == null or _selected_card_ui.card_data == null or not _selected_card_ui.card_data.is_alive():
		return
	_engine.execute_generic_heal(_selected_card_ui.card_data)
	_update_action_panel_state()
	_update_targeting_highlights()

func _on_round_spell_clicked() -> void:
	if _selected_card_ui == null or _selected_card_ui.card_data == null or not _selected_card_ui.card_data.can_act():
		return
	if not _engine.active_player().can_use_round_spell():
		return

	var def = SpellCatalog.get_round_spell(_engine.active_player().current_round_spell)
	var tt: int = def["target_type"]
	if tt == GameEnums.RoundSpellTargetType.ALL_ENEMIES or tt == GameEnums.RoundSpellTargetType.ALL_ALLIES:
		_engine.execute_round_spell(_selected_card_ui.card_data, null)
		_reset_selection()
		return

	_current_input_mode = InputMode.TARGETING_ROUND_SPELL_ENEMY if tt == GameEnums.RoundSpellTargetType.SINGLE_ENEMY else InputMode.TARGETING_ROUND_SPELL_ALLY
	_update_action_panel_state()
	_update_targeting_highlights()

func _on_spell_clicked(spell_type: int) -> void:
	if _selected_card_ui == null or _selected_card_ui.card_data == null or not _selected_card_ui.card_data.can_act():
		return
	_pending_spell_type = spell_type
	_has_pending_spell = true
	_current_input_mode = InputMode.TARGETING_PROTEGO if spell_type == GameEnums.SpellType.PROTEGO else InputMode.TARGETING_SPELL
	_update_action_panel_state()
	_update_targeting_highlights()

func _on_cancel_clicked() -> void:
	_reset_selection()

func _reset_selection() -> void:
	_current_input_mode = InputMode.IDLE
	_selected_card_ui = null
	_has_pending_spell = false
	_update_action_panel_state()
	_update_targeting_highlights()

func _on_end_turn_pressed() -> void:
	if _is_intro_playing:
		return
	_reset_selection()
	_engine.end_turn()

func _on_new_match_pressed() -> void:
	_game_over_modal.visible = false
	_ai_step_timer.stop()
	_reset_selection()
	_combat_log.clear_log()
	_prepare_intro_hidden_ui()
	_engine.start_new_match(0)
	_refresh_all_ui()
	call_deferred("_trigger_shuffle_animation")

func _on_ai_toggle_changed(toggled: bool) -> void:
	_engine.player2.is_ai = toggled
	_engine.player2.name = "AI Wizard" if toggled else "Player 2"
	_refresh_all_ui()

func _on_ai_step() -> void:
	if _is_intro_playing or _engine.is_game_over or _engine.active_player_index != 1 or not _engine.player2.is_ai:
		return
	var acted = _ai.execute_ai_turn()
	if acted and _engine.active_player_index == 1 and not _engine.is_game_over:
		_ai_step_timer.start(1.0)

func _find_card_ui(card: CardInstance) -> CardUI:
	for u in _p1_card_uis:
		if u.card_data != null and u.card_data.id == card.id:
			return u
	for u in _p2_card_uis:
		if u.card_data != null and u.card_data.id == card.id:
			return u
	return null

func _get_house_color(house: int) -> Color:
	match house:
		GameEnums.House.GRYFFINDOR: return Color(1.0, 0.25, 0.12)
		GameEnums.House.SLYTHERIN: return Color(0.12, 0.95, 0.35)
		GameEnums.House.RAVENCLAW: return Color(0.15, 0.75, 1.0)
		GameEnums.House.HUFFLEPUFF: return Color(1.0, 0.85, 0.15)
		_: return Color.WHITE

func _get_round_spell_color(spell_type: int) -> Color:
	match spell_type:
		GameEnums.RoundSpellType.IMPERIO: return Color(0.65, 0.25, 1.0)
		GameEnums.RoundSpellType.STUPEFY: return Color(1.0, 0.20, 0.20)
		GameEnums.RoundSpellType.LOCOMOTOR_MORTIS: return Color(0.45, 0.85, 1.0)
		GameEnums.RoundSpellType.PETRIFICUS_TOTALUS: return Color(0.75, 0.80, 0.90)
		GameEnums.RoundSpellType.INCENDIO: return Color(1.0, 0.45, 0.05)
		GameEnums.RoundSpellType.PARTIS_TEMPORUS: return Color(1.0, 0.55, 0.10)
		GameEnums.RoundSpellType.LEGILIMENS: return Color(0.85, 0.45, 1.0)
		GameEnums.RoundSpellType.PROTEGO_MAXIMA: return Color(0.35, 0.85, 1.0)
		GameEnums.RoundSpellType.SALVIO_HEXIA: return Color(0.35, 0.95, 0.55)
		GameEnums.RoundSpellType.AGUAMENTI: return Color(0.15, 0.70, 1.0)
		GameEnums.RoundSpellType.ACCIO: return Color(1.0, 0.85, 0.25)
		GameEnums.RoundSpellType.MORSMORDRE: return Color(0.20, 0.95, 0.30)
		GameEnums.RoundSpellType.SECTUMSEMPRA: return Color(0.95, 0.10, 0.20)
		GameEnums.RoundSpellType.PIERTOTUM_LOCOMOTOR: return Color(0.72, 0.68, 0.60)
		GameEnums.RoundSpellType.LUMOS: return Color(1.0, 0.98, 0.70)
		GameEnums.RoundSpellType.LUMOS_MAXIMA: return Color(1.0, 1.0, 0.85)
		GameEnums.RoundSpellType.NOX: return Color(0.35, 0.25, 0.55)
		_: return Color.WHITE

func _get_round_spell_shape(spell_type: int) -> int:
	match spell_type:
		GameEnums.RoundSpellType.IMPERIO: return SpellVfxOverlay.SpellVisualShape.MIND_SPIRAL
		GameEnums.RoundSpellType.STUPEFY: return SpellVfxOverlay.SpellVisualShape.LIGHTNING_BOLT
		GameEnums.RoundSpellType.LOCOMOTOR_MORTIS: return SpellVfxOverlay.SpellVisualShape.CHAIN
		GameEnums.RoundSpellType.PETRIFICUS_TOTALUS: return SpellVfxOverlay.SpellVisualShape.CHAIN
		GameEnums.RoundSpellType.INCENDIO: return SpellVfxOverlay.SpellVisualShape.FIREBALL
		GameEnums.RoundSpellType.PARTIS_TEMPORUS: return SpellVfxOverlay.SpellVisualShape.FIREBALL
		GameEnums.RoundSpellType.LEGILIMENS: return SpellVfxOverlay.SpellVisualShape.MIND_SPIRAL
		GameEnums.RoundSpellType.PROTEGO_MAXIMA: return SpellVfxOverlay.SpellVisualShape.SHIELD_WAVE
		GameEnums.RoundSpellType.SALVIO_HEXIA: return SpellVfxOverlay.SpellVisualShape.SHIELD_WAVE
		GameEnums.RoundSpellType.AGUAMENTI: return SpellVfxOverlay.SpellVisualShape.WATER_WAVE
		GameEnums.RoundSpellType.ACCIO: return SpellVfxOverlay.SpellVisualShape.MIND_SPIRAL
		GameEnums.RoundSpellType.MORSMORDRE: return SpellVfxOverlay.SpellVisualShape.DARK_SKULL
		GameEnums.RoundSpellType.SECTUMSEMPRA: return SpellVfxOverlay.SpellVisualShape.CRESCENT_SLASH
		GameEnums.RoundSpellType.PIERTOTUM_LOCOMOTOR: return SpellVfxOverlay.SpellVisualShape.STONE_SHARD
		GameEnums.RoundSpellType.LUMOS: return SpellVfxOverlay.SpellVisualShape.SUNBURST
		GameEnums.RoundSpellType.LUMOS_MAXIMA: return SpellVfxOverlay.SpellVisualShape.SUNBURST
		GameEnums.RoundSpellType.NOX: return SpellVfxOverlay.SpellVisualShape.SHADOW_WISP
		_: return SpellVfxOverlay.SpellVisualShape.ORB

func _handle_attack_visuals(attacker: CardInstance, defender: CardInstance, result: Dictionary) -> void:
	var attacker_ui = _find_card_ui(attacker)
	var defender_ui = _find_card_ui(defender)
	if attacker_ui == null or defender_ui == null:
		return

	var start_pos = attacker_ui.global_position + attacker_ui.size / 2.0
	var target_pos = defender_ui.global_position + defender_ui.size / 2.0
	var house_color = _get_house_color(attacker.house)
	var is_dodged: bool = (result["outcome"] == GameEnums.ActionOutcome.DODGED)

	if AudioManager.instance != null:
		AudioManager.instance.play_sfx("attack")

	_vfx_overlay.launch_spell(start_pos, target_pos, house_color, is_dodged, false, func():
		if not is_dodged:
			defender_ui.trigger_shake(9.0, 0.35)
			_vfx_overlay.spawn_floating_text(target_pos, "-%d" % result["damage_dealt"], Color.RED, 1.2, false)
			if result["target_defeated"] and AudioManager.instance != null:
				AudioManager.instance.play_sfx("card_death")
		defender_ui.update_visuals()
		attacker_ui.update_visuals()
	)

func _handle_spell_visuals(caster: CardInstance, spell_type: int, target: CardInstance, result: Dictionary) -> void:
	var caster_ui = _find_card_ui(caster)
	var target_ui = _find_card_ui(target)
	if caster_ui == null or target_ui == null:
		return

	var start_pos = caster_ui.global_position + caster_ui.size / 2.0
	var target_pos = target_ui.global_position + target_ui.size / 2.0
	var is_dodged: bool = (result["outcome"] == GameEnums.ActionOutcome.DODGED)
	var is_blocked: bool = (result["outcome"] == GameEnums.ActionOutcome.BLOCKED_BY_PROTEGO)

	match spell_type:
		GameEnums.SpellType.PROTEGO:
			if AudioManager.instance != null: AudioManager.instance.play_sfx("protego")
			_vfx_overlay.launch_spell(start_pos, target_pos, Color(0.35, 0.85, 1.0), false, false, func():
				target_ui.update_visuals()
				_vfx_overlay.spawn_floating_text(target_pos, "🛡️ PROTEGO!", Color(0.85, 0.95, 1.0), 1.25, true)
			, SpellVfxOverlay.SpellVisualShape.SHIELD_WAVE)
		GameEnums.SpellType.EXPELLIARMUS:
			if AudioManager.instance != null: AudioManager.instance.play_sfx("spell_cast")
			var pink = Color(1.0, 0.15, 0.65)
			_vfx_overlay.launch_spell(start_pos, target_pos, pink, is_dodged, false, func():
				if is_blocked:
					_vfx_overlay.spawn_floating_text(target_pos, "🛡️ BLOCKED!", Color(0.5, 0.9, 1.0), 1.2, true)
				elif not is_dodged:
					target_ui.trigger_shake(8.0, 0.35)
					_vfx_overlay.spawn_floating_text(target_pos, "⚡ EXPELLIARMUS!", pink, 1.25, true)
				target_ui.update_visuals()
			, SpellVfxOverlay.SpellVisualShape.LIGHTNING_BOLT)
		GameEnums.SpellType.CRUCIO:
			if AudioManager.instance != null: AudioManager.instance.play_sfx("crucio")
			var purple = Color(0.75, 0.15, 0.95)
			var caster_hcol = _get_house_color(caster.house)
			_vfx_overlay.launch_spell(start_pos, target_pos, purple, is_dodged, false, func():
				if is_blocked:
					_vfx_overlay.spawn_floating_text(target_pos, "🛡️ BLOCKED!", Color(0.5, 0.9, 1.0), 1.2, true)
				elif not is_dodged:
					target_ui.trigger_shake(10.0, 0.40)
					target_ui.play_crucio_circle_effect(caster_hcol)
					_vfx_overlay.spawn_floating_text(target_pos, "🔥 CRUCIO!", purple, 1.25, true)
				target_ui.update_visuals()
			, SpellVfxOverlay.SpellVisualShape.DARK_SKULL)
		GameEnums.SpellType.AVADA_KEDAVRA:
			if AudioManager.instance != null: AudioManager.instance.play_sfx("avada_kedavra")
			var avada_col = Color(0.0, 1.0, 0.35)
			_vfx_overlay.launch_spell(start_pos, target_pos, avada_col, is_dodged, true, func():
				if is_blocked:
					_vfx_overlay.spawn_floating_text(target_pos, "🛡️ BLOCKED!", Color(0.5, 0.9, 1.0), 1.3, true)
				elif not is_dodged:
					target_ui.trigger_heavy_shake(24.0, 0.75)
					_vfx_overlay.spawn_floating_text(target_pos, "💀 AVADA KEDAVRA!", avada_col, 1.5, true)
					if result["target_defeated"] and AudioManager.instance != null:
						AudioManager.instance.play_sfx("card_death")
				target_ui.update_visuals()
			, SpellVfxOverlay.SpellVisualShape.LIGHTNING_BOLT)

func _handle_round_spell_visuals(caster: CardInstance, spell_type: int, target: CardInstance, result: Dictionary) -> void:
	var caster_ui = _find_card_ui(caster)
	if caster_ui == null:
		return

	var round_sfx = "spell_cast"
	match spell_type:
		GameEnums.RoundSpellType.INCENDIO, GameEnums.RoundSpellType.PARTIS_TEMPORUS:
			round_sfx = "spell_fire"
		GameEnums.RoundSpellType.LOCOMOTOR_MORTIS:
			round_sfx = "spell_ice"
		GameEnums.RoundSpellType.PETRIFICUS_TOTALUS:
			round_sfx = "spell_chain"
		GameEnums.RoundSpellType.AGUAMENTI:
			round_sfx = "heal"
	if AudioManager.instance != null:
		AudioManager.instance.play_sfx(round_sfx)

	var def = SpellCatalog.get_round_spell(spell_type)
	var spell_color = _get_round_spell_color(spell_type)
	var spell_shape = _get_round_spell_shape(spell_type)
	var start_pos = caster_ui.global_position + caster_ui.size / 2.0

	var tt: int = def["target_type"]
	if tt == GameEnums.RoundSpellTargetType.ALL_ENEMIES or tt == GameEnums.RoundSpellTargetType.ALL_ALLIES:
		var group_uis: Array[CardUI]
		if tt == GameEnums.RoundSpellTargetType.ALL_ALLIES:
			group_uis = _p1_card_uis if caster.owner_player_index == 0 else _p2_card_uis
		else:
			group_uis = _p2_card_uis if caster.owner_player_index == 0 else _p1_card_uis

		for ui in group_uis:
			if ui.card_data == null:
				continue
			var t_pos = ui.global_position + ui.size / 2.0
			_vfx_overlay.launch_spell(start_pos, t_pos, spell_color, false, false, func():
				if def["is_offensive"]:
					ui.trigger_shake(7.0, 0.30)
				_vfx_overlay.spawn_floating_text(t_pos, "%s %s!" % [def["icon"], def["name"]], spell_color, 1.15, true)
				ui.update_visuals()
			, spell_shape)
		return

	if target == null:
		return
	var target_ui = _find_card_ui(target)
	if target_ui == null:
		return

	var target_pos = target_ui.global_position + target_ui.size / 2.0
	var is_dodged: bool = (result["outcome"] == GameEnums.ActionOutcome.DODGED)
	var is_blocked: bool = (result["outcome"] == GameEnums.ActionOutcome.BLOCKED_BY_PROTEGO)

	_vfx_overlay.launch_spell(start_pos, target_pos, spell_color, is_dodged, false, func():
		if is_blocked:
			_vfx_overlay.spawn_floating_text(target_pos, "🛡️ BLOCKED!", Color(0.5, 0.9, 1.0), 1.2, true)
		elif not is_dodged:
			if def["is_offensive"]:
				target_ui.trigger_shake(9.0, 0.35)
			elif spell_type == GameEnums.RoundSpellType.AGUAMENTI:
				target_ui.play_heal_effect()

			var popup = "%s %s!" % [def["icon"], def["name"]]
			if result["damage_dealt"] > 0:
				popup = "%s -%d" % [def["icon"], result["damage_dealt"]]
			elif result["healing_done"] > 0:
				popup = "%s +%d HP" % [def["icon"], result["healing_done"]]

			_vfx_overlay.spawn_floating_text(target_pos, popup, spell_color, 1.25, true)
			if result["target_defeated"] and AudioManager.instance != null:
				AudioManager.instance.play_sfx("card_death")
		target_ui.update_visuals()
		caster_ui.update_visuals()
	, spell_shape)

func _handle_heal_visuals(target: CardInstance, result: Dictionary) -> void:
	var target_ui = _find_card_ui(target)
	if target_ui == null:
		return
	if AudioManager.instance != null:
		AudioManager.instance.play_sfx("heal")
	target_ui.play_heal_effect()
	_vfx_overlay.spawn_floating_text(target_ui.global_position + target_ui.size / 2.0, "+%d HP" % result["healing_done"], Color(0.3, 1.0, 0.5), 1.25, false)

func _handle_synergy_visuals(house: int, trigger_card: CardInstance) -> void:
	var aura_color = _get_house_color(house)
	var active_hand = _p1_card_uis if trigger_card.owner_player_index == 0 else _p2_card_uis
	for card_ui in active_hand:
		if card_ui.card_data != null and card_ui.card_data.is_alive() and card_ui.card_data.house == house:
			card_ui.trigger_synergy_aura(aura_color)

func _on_log_emitted(message: String) -> void:
	_combat_log.add_log(message)

func _on_game_over(winner_index: int) -> void:
	_game_over_modal.visible = true
	if winner_index == -1:
		_game_over_label.text = "⚖️ Duel Ended in a Draw!"
		_game_over_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	elif winner_index == 0:
		_game_over_label.text = "🏆 VICTORY! Player 1 Won!"
		_game_over_label.add_theme_color_override("font_color", Color(0.3, 1.0, 0.4))
	else:
		_game_over_label.text = "🏆 DEFEAT! %s Won!" % _engine.player2.name
		_game_over_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
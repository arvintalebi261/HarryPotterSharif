class_name MainMenuOverlay
extends Control

signal match_ready_to_start(starting_player_index: int)

class GoldenVinesOverlay extends Control:
	var growth: float = 0.0:
		set(value):
			growth = clampf(value, 0.0, 1.0)
			queue_redraw()
	var target_rect: Rect2 = Rect2(72, 340, 340, 92)

	func _cubic_bezier(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
		var u = 1.0 - t
		return u * u * u * p0 + 3.0 * u * u * t * p1 + 3.0 * u * t * t * p2 + t * t * t * p3

	func _cubic_bezier_tangent(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
		var u = 1.0 - t
		return 3.0 * u * u * (p1 - p0) + 6.0 * u * t * (p2 - p1) + 3.0 * t * t * (p3 - p2)

	func _draw() -> void:
		if growth <= 0.001:
			return
		var r = target_rect
		var x0 = r.position.x
		var y0 = r.position.y
		var w = r.size.x
		var h = r.size.y

		var curves = [
			[
				Vector2(x0 - 22, y0 + h + 14),
				Vector2(x0 + w * 0.05, y0 + h * 0.15),
				Vector2(x0 + w * 0.35, y0 - 26),
				Vector2(x0 + w * 0.68, y0 + 6)
			],
			[
				Vector2(x0 + w + 22, y0 - 12),
				Vector2(x0 + w * 0.94, y0 + h * 0.85),
				Vector2(x0 + w * 0.62, y0 + h + 28),
				Vector2(x0 + w * 0.28, y0 + h - 4)
			],
			[
				Vector2(x0 - 14, y0 + h * 0.35),
				Vector2(x0 + w * 0.12, y0 + h + 22),
				Vector2(x0 + w * 0.38, y0 + h * 0.92),
				Vector2(x0 + w * 0.52, y0 + h + 14)
			],
			[
				Vector2(x0 + w + 14, y0 + h * 0.65),
				Vector2(x0 + w * 0.86, y0 - 22),
				Vector2(x0 + w * 0.60, y0 - 14),
				Vector2(x0 + w * 0.44, y0 - 18)
			]
		]

		var gold_glow = Color(1.0, 0.84, 0.22, 0.26 * minf(growth * 1.5, 1.0))
		var gold_dark = Color(0.76, 0.54, 0.08, 0.96)
		var gold_main = Color(1.0, 0.84, 0.26, 0.98)
		var gold_bright = Color(1.0, 0.97, 0.68, 0.98)

		for c_idx in range(curves.size()):
			var c: Array = curves[c_idx]
			var p0: Vector2 = c[0]
			var p1: Vector2 = c[1]
			var p2: Vector2 = c[2]
			var p3: Vector2 = c[3]

			var steps = 42
			var max_step = int(floor(growth * float(steps)))
			var frac = growth * float(steps) - float(max_step)

			var pts: PackedVector2Array = PackedVector2Array()
			for s in range(max_step + 1):
				var t = float(s) / float(steps)
				pts.append(_cubic_bezier(p0, p1, p2, p3, t))
			if max_step < steps and frac > 0.001:
				var t_tip = (float(max_step) + frac) / float(steps)
				pts.append(_cubic_bezier(p0, p1, p2, p3, t_tip))

			if pts.size() >= 2:
				for i in range(pts.size() - 1):
					var prog = float(i) / float(steps)
					var taper = clampf(1.0 - prog * 0.72, 0.25, 1.0)
					draw_line(pts[i], pts[i + 1], gold_glow, 9.5 * taper, true)
					draw_line(pts[i], pts[i + 1], gold_dark, 4.6 * taper, true)
					draw_line(pts[i], pts[i + 1], gold_main, 2.8 * taper, true)
					draw_line(pts[i], pts[i + 1], gold_bright, 1.1 * taper, true)

				var leaf_anchors = [0.22, 0.38, 0.55, 0.72, 0.88]
				for l_idx in range(leaf_anchors.size()):
					var lt: float = leaf_anchors[l_idx]
					if growth > lt:
						var l_grow = clampf((growth - lt) / 0.14, 0.0, 1.0)
						var pos = _cubic_bezier(p0, p1, p2, p3, lt)
						var tang = _cubic_bezier_tangent(p0, p1, p2, p3, lt).normalized()
						var perp = Vector2(-tang.y, tang.x)
						var side = 1.0 if ((l_idx + c_idx) % 2 == 0) else -1.0
						var leaf_dir = (tang * 0.42 + perp * side * 0.90).normalized()
						var leaf_len = (22.0 - float(l_idx) * 2.2) * l_grow
						_draw_botanical_leaf(pos, leaf_dir, leaf_len, gold_dark, gold_main, gold_bright)
						if l_idx % 2 == 1:
							var bud_dir = (tang * 0.65 - perp * side * 0.75).normalized()
							_draw_botanical_leaf(pos, bud_dir, leaf_len * 0.65, gold_dark, gold_main, gold_bright)

				var tip_pos = pts[pts.size() - 1]
				var tip_t = clampf(growth, 0.01, 1.0)
				var tip_dir = _cubic_bezier_tangent(p0, p1, p2, p3, tip_t).normalized()
				_draw_curling_tendril(tip_pos, tip_dir, 10.0 * minf(growth * 1.4, 1.0), 1.0 if (c_idx % 2 == 0) else -1.0, gold_main, gold_bright)

	func _draw_botanical_leaf(origin: Vector2, dir: Vector2, length: float, dark_c: Color, main_c: Color, bright_c: Color) -> void:
		if length < 2.0:
			return
		var d = dir.normalized()
		var p = Vector2(-d.y, d.x)
		var tip = origin + d * length
		var w = length * 0.34
		var left_c1 = origin + d * (length * 0.30) + p * w
		var left_c2 = origin + d * (length * 0.72) + p * (w * 0.72)
		var right_c1 = origin + d * (length * 0.30) - p * w
		var right_c2 = origin + d * (length * 0.72) - p * (w * 0.72)

		var poly = PackedVector2Array()
		var segs = 10
		for i in range(segs + 1):
			var t = float(i) / float(segs)
			poly.append(_cubic_bezier(origin, left_c1, left_c2, tip, t))
		for i in range(segs, -1, -1):
			var t = float(i) / float(segs)
			poly.append(_cubic_bezier(origin, right_c1, right_c2, tip, t))

		draw_colored_polygon(poly, main_c)
		draw_polyline(poly, dark_c, 1.2, true)
		draw_line(origin, origin + d * (length * 0.86), bright_c, 1.3, true)

	func _draw_curling_tendril(origin: Vector2, dir: Vector2, radius: float, side: float, main_c: Color, bright_c: Color) -> void:
		if radius < 1.5:
			return
		var pts = PackedVector2Array()
		var base_angle = dir.angle()
		for i in range(14):
			var t = float(i) / 13.0
			var ang = base_angle + side * t * 4.4
			var rad = radius * (1.0 - t * 0.68)
			pts.append(origin + Vector2(cos(ang), sin(ang)) * rad * t)
		if pts.size() >= 2:
			draw_polyline(pts, main_c, 2.0, true)
			draw_polyline(pts, bright_c, 0.9, true)

static var _soft_particle_tex: GradientTexture2D = null
static var _shaders: Dictionary = {}

var _menu_bg_rect: TextureRect
var _bg_frames: Array[Texture2D] = []
var _bg_frame_index: int = 0
var _bg_frame_dir: int = 1
var _bg_frame_timer: float = 0.0
var _bg_fps: float = 24.0
var _vignette_rect: ColorRect
var _main_menu_layer: Control
var _rules_layer: Control
var _loading_layer: Control
var _fade_black_rect: ColorRect

var _deck_viewport: Control
var _deck_columns: Array = [[], []]
var _deck_card_size: Vector2 = Vector2(228, 382)
var _deck_gap_x: float = 28.0
var _deck_gap_y: float = 34.0
var _deck_scroll_speed: float = 36.0
var _deck_initialized: bool = false
var _next_card_index: int = 0

var _ambient_dust: CPUParticles2D
var _mood_overlay_rect: ColorRect
var _house_fx_rect: ColorRect
var _house_fx_mat: ShaderMaterial
var _house_fx_particles: CPUParticles2D
var _golden_vines: GoldenVinesOverlay
var _house_fx_tween: Tween
var _title_label: Label
var _match_wrapper: Control

var _loading_shader_rect: ColorRect
var _loading_shader_mat: ShaderMaterial
var _loading_title_label: Label
var _loading_sub_label: Label
var _match_vs_label: Label
var _loading_particles: CPUParticles2D

var _shuffled_cards: Array = []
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
		"swirling_mist":
			sh.code = """
shader_type canvas_item;
uniform vec4 mist_color_a : source_color = vec4(0.72, 0.85, 1.0, 1.0);
uniform vec4 mist_color_b : source_color = vec4(0.42, 0.48, 0.88, 1.0);
uniform float density : hint_range(0.0, 2.0) = 0.95;
uniform float speed : hint_range(0.1, 3.0) = 0.65;
uniform float swirl_scale : hint_range(1.0, 8.0) = 3.0;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash(i + vec2(0.0, 0.0)), hash(i + vec2(1.0, 0.0)), u.x),
        mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
        u.y
    );
}

float fbm(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    mat2 m = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
    for (int i = 0; i < 4; i++) {
        v += a * noise(p);
        p = m * p * 2.02;
        a *= 0.5;
    }
    return v;
}

void fragment() {
    vec2 uv = UV;
    float t = TIME * speed;

    vec2 p = (uv - 0.5) * swirl_scale;
    vec2 q = vec2(
        fbm(p + vec2(t * 0.30, -t * 0.22)),
        fbm(p + vec2(-t * 0.24, t * 0.28) + vec2(4.2, 1.7))
    );
    vec2 r = vec2(
        fbm(p + 2.6 * q + vec2(1.7, 9.2) + t * 0.18),
        fbm(p + 2.6 * q + vec2(8.3, 2.8) - t * 0.16)
    );
    float f = fbm(p + 2.4 * r);

    float wisp = smoothstep(0.20, 0.78, f);
    float curl = smoothstep(0.28, 0.82, length(q - 0.5) * 2.1);

    vec2 centered = (uv - 0.5) * 2.0;
    float radial = 1.0 - smoothstep(0.15, 0.98, length(centered));
    float edge_x = smoothstep(0.0, 0.26, uv.x) * smoothstep(1.0, 0.74, uv.x);
    float edge_y = smoothstep(0.0, 0.22, uv.y) * smoothstep(1.0, 0.78, uv.y);
    float soft_mask = radial * edge_x * edge_y;

    vec3 col = mix(mist_color_b.rgb, mist_color_a.rgb, clamp(wisp * 0.75 + curl * 0.38, 0.0, 1.0));
    float alpha = clamp((wisp * 0.78 + curl * 0.32) * density * soft_mask, 0.0, 0.92);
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

    float center = exp(-length((uv - 0.5) * vec2(1.4, 2.0)) * 2.2);
    col += accent_color.rgb * center * 0.28 * magic_strength * (0.7 + 0.3 * sin(t * 1.5));

    float diag = uv.x * 0.7 + uv.y * 0.5;
    float sheen = smoothstep(0.16, 0.0, abs(diag - fract(t * 0.22) * 1.7)) * 0.24 * magic_strength;
    col += mix(accent_color.rgb, vec3(1.0), 0.5) * sheen;

    float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
    float rim = exp(-edge * 22.0) * 0.45 * magic_strength;
    col += accent_color.rgb * rim;

    COLOR = vec4(col, 0.94);
}
"""
		"glass_vase_back":
			sh.code = """
shader_type canvas_item;
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform float hover_amount : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
        mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
        u.y
    );
}

void fragment() {
    vec2 uv = UV;
    float ripple_x = noise(uv * vec2(6.0, 14.0)) - 0.5;
    float ripple_y = noise(uv * vec2(6.0, 14.0) + vec2(5.2, 1.3)) - 0.5;

    float left_wall = smoothstep(0.085, 0.0, uv.x);
    float right_wall = smoothstep(0.085, 0.0, 1.0 - uv.x);
    float bot_wall = smoothstep(0.075, 0.0, 1.0 - uv.y);
    float top_wall = smoothstep(0.035, 0.0, uv.y);
    float wall_thickness = clamp(left_wall + right_wall + bot_wall * 1.15 + top_wall * 0.6, 0.0, 1.0);

    vec2 refract_offset = vec2(ripple_x, ripple_y) * SCREEN_PIXEL_SIZE * (6.0 + wall_thickness * 22.0);
    refract_offset.x += (left_wall - right_wall) * SCREEN_PIXEL_SIZE.x * 16.0;
    refract_offset.y -= bot_wall * SCREEN_PIXEL_SIZE.y * 14.0;

    vec3 bg = texture(SCREEN_TEXTURE, SCREEN_UV + refract_offset).rgb;

    float dark_refract = (smoothstep(0.042, 0.018, uv.x) * smoothstep(0.0, 0.018, uv.x)
                        + smoothstep(0.042, 0.018, 1.0 - uv.x) * smoothstep(0.0, 0.018, 1.0 - uv.x)
                        + smoothstep(0.048, 0.018, 1.0 - uv.y) * smoothstep(0.0, 0.018, 1.0 - uv.y));
    float bright_caustic = (smoothstep(0.016, 0.0, abs(uv.x - 0.052))
                          + smoothstep(0.016, 0.0, abs(1.0 - uv.x - 0.052))
                          + smoothstep(0.018, 0.0, abs(1.0 - uv.y - 0.045))) * (0.45 + 0.55 * noise(uv * 18.0));

    vec3 col = mix(bg, vec3(0.95, 0.98, 1.0), 0.14 + wall_thickness * 0.22 + hover_amount * 0.08);
    col -= vec3(0.22, 0.24, 0.28) * dark_refract * 0.72;
    col += vec3(1.0, 1.0, 1.0) * (bright_caustic * 0.42 + top_wall * 0.35);

    COLOR = vec4(col, 0.92);
}
"""
		"glass_vase_front":
			sh.code = """
shader_type canvas_item;
uniform float hover_amount : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
        mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
        u.y
    );
}

void fragment() {
    vec2 uv = UV;
    float t = TIME * 0.5;
    float n = noise(uv * vec2(7.0, 16.0));

    float left_spec = smoothstep(0.032, 0.0, abs(uv.x - 0.025)) * (0.35 + 0.65 * n);
    float right_spec = smoothstep(0.032, 0.0, abs(1.0 - uv.x - 0.025)) * (0.35 + 0.65 * n);
    float bot_spec = smoothstep(0.035, 0.0, abs(1.0 - uv.y - 0.025)) * (0.4 + 0.6 * n);
    float top_rim = smoothstep(0.018, 0.0, uv.y) * 0.55;

    float diag = uv.x * 0.72 + uv.y * 0.45;
    float ripple_sheen = smoothstep(0.14, 0.0, abs(diag - 0.35 + (n - 0.5) * 0.08)) * 0.11;
    float sweep = smoothstep(0.07, 0.0, abs(diag - fract(t * 0.18) * 1.85)) * (0.08 + hover_amount * 0.16);

    float a = clamp(left_spec * 0.42 + right_spec * 0.42 + bot_spec * 0.48 + top_rim * 0.6 + ripple_sheen + sweep, 0.0, 0.68);
    COLOR = vec4(0.96, 0.99, 1.0, a);
}
"""
		"house_spell_fx":
			sh.code = """
shader_type canvas_item;
uniform vec2 origin_uv = vec2(0.75, 0.5);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float intensity : hint_range(0.0, 1.5) = 0.0;
uniform int house_id = 0;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
        mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
        u.y
    );
}

float fbm(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
    for (int i = 0; i < 5; i++) {
        v += a * noise(p);
        p = rot * p * 2.04;
        a *= 0.5;
    }
    return v;
}

void fragment() {
    if (intensity <= 0.001) {
        COLOR = vec4(0.0);
    } else {
        vec2 uv = UV;
        vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
        float aspect = res.x / max(res.y, 1.0);
        vec2 p_center = vec2((uv.x - 0.5) * aspect, uv.y - 0.5);
        vec2 p_orig = vec2((uv.x - origin_uv.x) * aspect, uv.y - origin_uv.y);
        float t = TIME * 3.8;

        if (house_id == 0) {
            float gather = smoothstep(0.45, 0.96, progress);
            float r = length(p_center);
            float a = atan(p_center.y, p_center.x);

            vec2 rise_uv = vec2(uv.x * 6.0, uv.y * 4.2 + t * 1.4);
            float q1 = fbm(rise_uv);
            float q2 = fbm(rise_uv + vec2(q1 * 1.8, -t * 0.8));
            float full_fire = smoothstep(0.22, 0.78, q2 + (1.0 - uv.y) * 0.35);

            float vortex_a = a + (6.5 / (r + 0.14)) * (0.4 + gather * 1.1) - t * (1.8 + gather * 2.2);
            vec2 swirl_uv = vec2(cos(vortex_a) * r * 6.0, sin(vortex_a) * r * 6.0 + t * 1.5);
            float vortex_n = fbm(swirl_uv + vec2(0.0, -t * 1.1));
            float arms = 0.5 + 0.5 * sin(vortex_a * 4.0 + vortex_n * 4.0);
            float tornado = smoothstep(0.18, 0.82, vortex_n * 0.85 + arms * 0.55) * exp(-r * (1.8 + gather * 5.2));

            float spread_mask = smoothstep(progress * 2.6, progress * 2.6 - 0.5, length(p_orig));
            float f_val = mix(full_fire * spread_mask, tornado * 1.5, gather);
            f_val = clamp(f_val, 0.0, 1.0);

            vec3 col = mix(vec3(0.55, 0.04, 0.01), vec3(0.98, 0.28, 0.02), smoothstep(0.08, 0.42, f_val));
            col = mix(col, vec3(1.0, 0.72, 0.12), smoothstep(0.42, 0.76, f_val));
            col = mix(col, vec3(1.0, 0.98, 0.82), smoothstep(0.76, 0.98, f_val));

            float alpha = clamp((f_val * 0.96 + (1.0 - gather) * 0.22) * intensity, 0.0, 0.95);
            COLOR = vec4(col, alpha);
        } else if (house_id == 1) {
            float r = length(p_orig);
            float a = atan(p_orig.y, p_orig.x);
            float wave_front = smoothstep(progress * 2.3, progress * 2.3 - 0.55, r);

            float cloud_n = fbm(uv * 4.5 + vec2(t * 0.25, -t * 0.18));
            float black_tendrils = smoothstep(0.32, 0.75, fbm(vec2(a * 3.0 + t * 0.6, r * 4.0 - t * 0.8)));

            float bolt_wobble = fbm(vec2(uv.y * 8.0 - t * 1.8, uv.x * 6.0)) - 0.5;
            float bolt_dist = abs((uv.x - origin_uv.x) + bolt_wobble * 0.22);
            float main_bolt = exp(-bolt_dist * 32.0) * smoothstep(0.0, 0.25, progress);

            float water_wave = sin(uv.x * 14.0 + t * 1.5) * cos(uv.y * 10.0 - t * 1.2) * 0.22;
            float snake_spiral = smoothstep(0.55, 0.96, sin(a * 5.0 - r * 14.0 + t * 2.2 + water_wave * 6.0));
            float green_energy = clamp(main_bolt * 1.35 + snake_spiral * 0.85 * wave_front, 0.0, 1.0);

            vec3 dark_col = vec3(0.01, 0.03, 0.02);
            vec3 neon_green = vec3(0.18, 1.0, 0.28);
            vec3 core_green = vec3(0.82, 1.0, 0.76);

            vec3 col = mix(dark_col, neon_green, smoothstep(0.12, 0.65, green_energy));
            col = mix(col, core_green, smoothstep(0.68, 0.96, green_energy));

            float alpha = clamp((black_tendrils * 0.72 * wave_front + cloud_n * 0.35 + green_energy * 0.92) * intensity, 0.0, 0.94);
            COLOR = vec4(col, alpha);
        } else if (house_id == 2) {
            float expand = sin(progress * 3.14159265);
            float total_stars = 0.0;
            for (int i = 0; i < 28; i++) {
                float fi = float(i);
                float ang = hash(vec2(fi, 1.7)) * 6.283185;
                float max_r = 0.18 + hash(vec2(fi, 4.3)) * 1.05;
                float cur_r = max_r * expand;
                vec2 star_pos = vec2(cos(ang), sin(ang)) * cur_r;
                vec2 d = p_orig - star_pos;
                float dist = length(d);
                float twinkle = 0.65 + 0.35 * sin(t * 3.5 + fi * 2.1);
                float core = exp(-dist * 75.0) * 1.4;
                float cross_h = exp(-abs(d.y) * 160.0) * exp(-abs(d.x) * 26.0);
                float cross_v = exp(-abs(d.x) * 160.0) * exp(-abs(d.y) * 26.0);
                total_stars += (core + (cross_h + cross_v) * 0.85) * twinkle;
            }
            float ring = smoothstep(0.08, 0.0, abs(length(p_orig) - expand * 1.15)) * 0.45;
            vec3 col = mix(vec3(0.32, 0.72, 1.0), vec3(0.95, 0.98, 1.0), clamp(total_stars * 0.8, 0.0, 1.0));
            float alpha = clamp((total_stars + ring) * intensity, 0.0, 0.95);
            COLOR = vec4(col, alpha);
        } else {
            float r = length(p_center);
            float a = atan(p_center.y, p_center.x);
            float rays1 = pow(0.5 + 0.5 * sin(a * 12.0 - t * 0.85), 2.2);
            float rays2 = pow(0.5 + 0.5 * sin(a * 7.0 + t * 0.55), 2.5);
            float sun_wave = smoothstep(0.22, 0.0, abs(r - progress * 1.65)) * (1.0 - progress * 0.6);
            float core = exp(-r * 1.6) * 0.55;
            vec3 col = mix(vec3(1.0, 0.78, 0.18), vec3(1.0, 0.97, 0.72), clamp(rays1 * 0.6 + core, 0.0, 1.0));
            float alpha = clamp(((rays1 * 0.42 + rays2 * 0.28) * (1.0 - smoothstep(0.2, 1.25, r)) + sun_wave * 0.65 + core * 0.45) * intensity, 0.0, 0.82);
            COLOR = vec4(col, alpha);
        }
    }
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

    vec3 col = mix(vec3(0.04, 0.05, 0.10), vec3(0.012, 0.014, 0.028), smoothstep(0.0, 0.85, r));

    float c1 = abs(r - 0.34);
    float c2 = abs(r - 0.29);
    float c3 = abs(r - 0.17);
    float a = atan(p.y, p.x);
    float ticks = smoothstep(0.55, 0.90, sin(a * 24.0 + t * 1.4)) * smoothstep(0.028, 0.0, abs(r - 0.315));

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

    float bloom = exp(-min(tri1, tri2) * 32.0) * 0.45
                + exp(-min(tri3, tri4) * 38.0) * 0.35
                + exp(-c1 * 28.0) * 0.40
                + exp(-r * 5.0) * (0.28 + 0.25 * pulse_boost);

    vec2 bg_p = rot(p, t * 0.12);
    float bg_tri = abs(sdEquilateralTriangle(bg_p, 0.58));
    float bg_glow = smoothstep(0.005, 0.001, bg_tri) * 0.22;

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
	var all_cards = CardCatalog.get_all_card_templates()
	var buckets = {
		GameEnums.House.GRYFFINDOR: [],
		GameEnums.House.SLYTHERIN: [],
		GameEnums.House.RAVENCLAW: [],
		GameEnums.House.HUFFLEPUFF: []
	}
	for c in all_cards:
		if buckets.has(c.house):
			buckets[c.house].append(c)

	var house_order = [
		GameEnums.House.GRYFFINDOR,
		GameEnums.House.SLYTHERIN,
		GameEnums.House.RAVENCLAW,
		GameEnums.House.HUFFLEPUFF
	]
	var max_len = 0
	for h in house_order:
		buckets[h].shuffle()
		if buckets[h].size() > max_len:
			max_len = buckets[h].size()

	_shuffled_cards.clear()
	for i in range(max_len):
		for h in house_order:
			if i < buckets[h].size():
				_shuffled_cards.append(buckets[h][i])
	_next_card_index = 0

func _load_menu_bg_frames() -> void:
	_bg_frames.clear()
	_bg_frame_index = 0
	_bg_frame_dir = 1
	_bg_frame_timer = 0.0
	var dir_path = "res://assets/images/menu_bg_frames"
	if not DirAccess.dir_exists_absolute(dir_path):
		return
	var dir = DirAccess.open(dir_path)
	if dir == null:
		return
	var names: Array[String] = []
	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir():
			var clean = file_name
			if clean.ends_with(".import"):
				clean = clean.substr(0, clean.length() - 7)
			elif clean.ends_with(".remap"):
				clean = clean.substr(0, clean.length() - 6)
			var lower = clean.to_lower()
			if (lower.ends_with(".png") or lower.ends_with(".jpg") or lower.ends_with(".jpeg") or lower.ends_with(".webp")) and not names.has(clean):
				names.append(clean)
		file_name = dir.get_next()
	dir.list_dir_end()
	names.sort()
	for n in names:
		var full_path = dir_path + "/" + n
		if ResourceLoader.exists(full_path):
			var tex = load(full_path) as Texture2D
			if tex != null:
				_bg_frames.append(tex)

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
	_load_menu_bg_frames()
	var bg_tex: Texture2D = _bg_frames[0] if _bg_frames.size() > 0 else _load_menu_bg_texture()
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

	_ambient_dust = CPUParticles2D.new()
	_ambient_dust.texture = _get_soft_particle_texture()
	_ambient_dust.position = Vector2(640, 380)
	_ambient_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_ambient_dust.emission_rect_extents = Vector2(640, 380)
	_ambient_dust.amount = 32
	_ambient_dust.lifetime = 4.5
	_ambient_dust.direction = Vector2.UP
	_ambient_dust.spread = 60.0
	_ambient_dust.gravity = Vector2(0, -8)
	_ambient_dust.initial_velocity_min = 6.0
	_ambient_dust.initial_velocity_max = 18.0
	_ambient_dust.scale_amount_min = 0.12
	_ambient_dust.scale_amount_max = 0.35
	_ambient_dust.color = Color(1.0, 0.88, 0.55, 0.38)
	_main_menu_layer.add_child(_ambient_dust)

	var margin = MarginContainer.new()
	margin.anchor_right = 1.0
	margin.anchor_bottom = 1.0
	margin.mouse_filter = Control.MOUSE_FILTER_PASS
	margin.add_theme_constant_override("margin_left", 72)
	margin.add_theme_constant_override("margin_right", 44)
	margin.add_theme_constant_override("margin_top", 0)
	margin.add_theme_constant_override("margin_bottom", 0)
	_main_menu_layer.add_child(margin)

	var split_row = HBoxContainer.new()
	split_row.alignment = BoxContainer.ALIGNMENT_CENTER
	split_row.mouse_filter = Control.MOUSE_FILTER_PASS
	split_row.add_theme_constant_override("separation", 32)
	margin.add_child(split_row)

	var left_col = VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.alignment = BoxContainer.ALIGNMENT_CENTER
	left_col.mouse_filter = Control.MOUSE_FILTER_PASS
	left_col.add_theme_constant_override("separation", 24)
	split_row.add_child(left_col)

	_title_label = Label.new()
	_title_label.text = "WIZARDING DUEL"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_title_label.z_index = 4
	if GameFonts.get_card_name_font() != null:
		_title_label.add_theme_font_override("font", GameFonts.get_card_name_font())
	_title_label.add_theme_font_size_override("font_size", 54)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48))
	_title_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.88))
	_title_label.add_theme_constant_override("shadow_offset_x", 3)
	_title_label.add_theme_constant_override("shadow_offset_y", 4)
	left_col.add_child(_title_label)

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
	spacer.custom_minimum_size = Vector2(0, 20)
	left_col.add_child(spacer)

	_match_wrapper = Control.new()
	_match_wrapper.custom_minimum_size = Vector2(340, 102)
	_match_wrapper.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_match_wrapper.z_index = 4
	left_col.add_child(_match_wrapper)

	var match_mist_back = ColorRect.new()
	match_mist_back.position = Vector2(-160, -120)
	match_mist_back.size = Vector2(660, 332)
	match_mist_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var match_mist_back_mat = ShaderMaterial.new()
	match_mist_back_mat.shader = _get_shader("swirling_mist")
	match_mist_back_mat.set_shader_parameter("mist_color_a", Color(1.0, 0.88, 0.36, 1.0))
	match_mist_back_mat.set_shader_parameter("mist_color_b", Color(0.95, 0.60, 0.14, 1.0))
	match_mist_back_mat.set_shader_parameter("density", 1.35)
	match_mist_back_mat.set_shader_parameter("speed", 0.72)
	match_mist_back_mat.set_shader_parameter("swirl_scale", 3.2)
	match_mist_back.material = match_mist_back_mat
	_match_wrapper.add_child(match_mist_back)

	var match_sparkles = CPUParticles2D.new()
	match_sparkles.texture = _get_soft_particle_texture()
	match_sparkles.position = Vector2(170, 52)
	match_sparkles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	match_sparkles.emission_rect_extents = Vector2(165, 42)
	match_sparkles.amount = 28
	match_sparkles.lifetime = 1.4
	match_sparkles.direction = Vector2.UP
	match_sparkles.spread = 70.0
	match_sparkles.gravity = Vector2(0, -24)
	match_sparkles.initial_velocity_min = 12.0
	match_sparkles.initial_velocity_max = 38.0
	match_sparkles.scale_amount_min = 0.14
	match_sparkles.scale_amount_max = 0.36
	match_sparkles.color = Color(1.0, 0.88, 0.42, 0.85)
	_match_wrapper.add_child(match_sparkles)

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
	match_style.shadow_color = Color(0.95, 0.72, 0.22, 0.55)
	match_style.shadow_size = 16
	match_style.content_margin_left = 3
	match_style.content_margin_right = 3
	match_style.content_margin_top = 3
	match_style.content_margin_bottom = 3
	match_frame.add_theme_stylebox_override("panel", match_style)
	_match_wrapper.add_child(match_frame)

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

	var match_mist_front = ColorRect.new()
	match_mist_front.position = Vector2(-140, -96)
	match_mist_front.size = Vector2(620, 284)
	match_mist_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var match_mist_front_mat = ShaderMaterial.new()
	match_mist_front_mat.shader = _get_shader("swirling_mist")
	match_mist_front_mat.set_shader_parameter("mist_color_a", Color(1.0, 0.94, 0.56, 1.0))
	match_mist_front_mat.set_shader_parameter("mist_color_b", Color(0.95, 0.72, 0.22, 1.0))
	match_mist_front_mat.set_shader_parameter("density", 0.45)
	match_mist_front_mat.set_shader_parameter("speed", 0.95)
	match_mist_front_mat.set_shader_parameter("swirl_scale", 4.0)
	match_mist_front.material = match_mist_front_mat
	_match_wrapper.add_child(match_mist_front)

	var right_col = Control.new()
	right_col.custom_minimum_size = Vector2(560, 0)
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.mouse_filter = Control.MOUSE_FILTER_PASS
	split_row.add_child(right_col)

	var deck_mist_panel = ColorRect.new()
	deck_mist_panel.anchor_left = 0.0
	deck_mist_panel.anchor_right = 1.0
	deck_mist_panel.anchor_top = 0.0
	deck_mist_panel.anchor_bottom = 1.0
	deck_mist_panel.offset_left = -200
	deck_mist_panel.offset_right = 180
	deck_mist_panel.offset_top = -140
	deck_mist_panel.offset_bottom = 140
	deck_mist_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var deck_mist_panel_mat = ShaderMaterial.new()
	deck_mist_panel_mat.shader = _get_shader("swirling_mist")
	deck_mist_panel_mat.set_shader_parameter("mist_color_a", Color(0.76, 0.88, 1.0, 1.0))
	deck_mist_panel_mat.set_shader_parameter("mist_color_b", Color(0.42, 0.48, 0.90, 1.0))
	deck_mist_panel_mat.set_shader_parameter("density", 1.15)
	deck_mist_panel_mat.set_shader_parameter("speed", 0.52)
	deck_mist_panel_mat.set_shader_parameter("swirl_scale", 2.6)
	deck_mist_panel.material = deck_mist_panel_mat
	right_col.add_child(deck_mist_panel)

	_deck_viewport = Control.new()
	_deck_viewport.anchor_left = 0.0
	_deck_viewport.anchor_right = 1.0
	_deck_viewport.anchor_top = 0.0
	_deck_viewport.anchor_bottom = 1.0
	_deck_viewport.clip_contents = true
	_deck_viewport.mouse_filter = Control.MOUSE_FILTER_PASS
	right_col.add_child(_deck_viewport)

	_mood_overlay_rect = ColorRect.new()
	_mood_overlay_rect.anchor_right = 1.0
	_mood_overlay_rect.anchor_bottom = 1.0
	_mood_overlay_rect.color = Color(0, 0, 0, 0)
	_mood_overlay_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mood_overlay_rect.z_index = 2
	_main_menu_layer.add_child(_mood_overlay_rect)

	_house_fx_rect = ColorRect.new()
	_house_fx_rect.anchor_right = 1.0
	_house_fx_rect.anchor_bottom = 1.0
	_house_fx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_house_fx_rect.z_index = 5
	_house_fx_mat = ShaderMaterial.new()
	_house_fx_mat.shader = _get_shader("house_spell_fx")
	_house_fx_mat.set_shader_parameter("intensity", 0.0)
	_house_fx_rect.material = _house_fx_mat
	_main_menu_layer.add_child(_house_fx_rect)

	_golden_vines = GoldenVinesOverlay.new()
	_golden_vines.anchor_right = 1.0
	_golden_vines.anchor_bottom = 1.0
	_golden_vines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_golden_vines.z_index = 6
	_main_menu_layer.add_child(_golden_vines)

	_house_fx_particles = CPUParticles2D.new()
	_house_fx_particles.texture = _get_soft_particle_texture()
	_house_fx_particles.one_shot = true
	_house_fx_particles.explosiveness = 0.72
	_house_fx_particles.amount = 80
	_house_fx_particles.lifetime = 1.6
	_house_fx_particles.spread = 180.0
	_house_fx_particles.initial_velocity_min = 95.0
	_house_fx_particles.initial_velocity_max = 340.0
	_house_fx_particles.scale_amount_min = 0.24
	_house_fx_particles.scale_amount_max = 0.72
	_house_fx_particles.z_index = 7
	_house_fx_particles.emitting = false
	_main_menu_layer.add_child(_house_fx_particles)

	var top_left_bar = HBoxContainer.new()
	top_left_bar.anchor_left = 0.0
	top_left_bar.anchor_top = 0.0
	top_left_bar.offset_left = 24
	top_left_bar.offset_top = 22
	top_left_bar.z_index = 8
	top_left_bar.add_theme_constant_override("separation", 12)
	_main_menu_layer.add_child(top_left_bar)

	var rules_btn = Button.new()
	rules_btn.text = "📖  Rules"
	rules_btn.custom_minimum_size = Vector2(142, 42)
	_style_game_like_button(rules_btn, Color(0.48, 0.82, 1.0), true, 18)
	rules_btn.pressed.connect(_show_rules_screen)
	top_left_bar.add_child(rules_btn)

	var exit_btn = Button.new()
	exit_btn.text = "🚪  Exit Game"
	exit_btn.custom_minimum_size = Vector2(152, 42)
	_style_game_like_button(exit_btn, Color(0.92, 0.35, 0.32), false, 16)
	exit_btn.pressed.connect(func(): get_tree().quit())
	top_left_bar.add_child(exit_btn)

	call_deferred("_init_deck_conveyor")

func _init_deck_conveyor() -> void:
	if _deck_initialized or _shuffled_cards.is_empty():
		return
	_deck_initialized = true
	var pitch = _deck_card_size.y + _deck_gap_y
	var total_w = _deck_card_size.x * 2.0 + _deck_gap_x
	var start_x = floorf(maxf(0.0, (_deck_viewport.size.x - total_w) * 0.5))
	var view_h = maxf(_deck_viewport.size.y, 720.0)
	var slots_per_col = int(ceil(view_h / pitch)) + 3

	for col_idx in range(2):
		_deck_columns[col_idx].clear()
		var col_x = start_x + float(col_idx) * (_deck_card_size.x + _deck_gap_x)
		var base_offset_y = -pitch if col_idx == 0 else (-pitch - pitch * 0.5)
		for row_idx in range(slots_per_col):
			var slot = _create_deck_card_slot()
			slot.position = Vector2(col_x, base_offset_y + float(row_idx) * pitch)
			_deck_viewport.add_child(slot)
			_assign_next_card_to_slot(slot)
			_deck_columns[col_idx].append(slot)

func _create_deck_card_slot() -> Control:
	var root = Control.new()
	root.size = _deck_card_size
	root.custom_minimum_size = _deck_card_size
	root.pivot_offset = _deck_card_size * 0.5
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var card_mist = ColorRect.new()
	card_mist.position = Vector2(-58, -56)
	card_mist.size = _deck_card_size + Vector2(116, 112)
	card_mist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card_mist_mat = ShaderMaterial.new()
	card_mist_mat.shader = _get_shader("swirling_mist")
	card_mist_mat.set_shader_parameter("density", 1.15)
	card_mist_mat.set_shader_parameter("speed", 0.72)
	card_mist_mat.set_shader_parameter("swirl_scale", 3.3)
	card_mist.material = card_mist_mat
	root.add_child(card_mist)

	var glass_panel = PanelContainer.new()
	glass_panel.anchor_right = 1.0
	glass_panel.anchor_bottom = 1.0
	glass_panel.clip_contents = true
	glass_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glass_style = StyleBoxFlat.new()
	glass_style.bg_color = Color(1.0, 1.0, 1.0, 0.02)
	glass_style.border_color = Color(0.88, 0.94, 0.98, 0.65)
	glass_style.border_width_left = 2
	glass_style.border_width_right = 2
	glass_style.border_width_top = 2
	glass_style.border_width_bottom = 3
	glass_style.corner_radius_top_left = 18
	glass_style.corner_radius_top_right = 18
	glass_style.corner_radius_bottom_left = 18
	glass_style.corner_radius_bottom_right = 18
	glass_style.shadow_size = 0
	glass_style.content_margin_left = 0
	glass_style.content_margin_right = 0
	glass_style.content_margin_top = 0
	glass_style.content_margin_bottom = 0
	glass_panel.add_theme_stylebox_override("panel", glass_style)
	root.add_child(glass_panel)

	var glass_back = ColorRect.new()
	glass_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	glass_back.size_flags_vertical = Control.SIZE_EXPAND_FILL
	glass_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glass_back_mat = ShaderMaterial.new()
	glass_back_mat.shader = _get_shader("glass_vase_back")
	glass_back.material = glass_back_mat
	glass_panel.add_child(glass_back)

	var pad = MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 12)
	pad.add_theme_constant_override("margin_right", 12)
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_bottom", 12)
	glass_panel.add_child(pad)

	var vbox = VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 8)
	pad.add_child(vbox)

	var portrait_frame = PanelContainer.new()
	portrait_frame.custom_minimum_size = Vector2(204, 272)
	portrait_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	portrait_frame.clip_contents = true
	portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p_style = StyleBoxFlat.new()
	p_style.bg_color = Color(0.04, 0.05, 0.09, 1.0)
	p_style.border_color = Color(1, 1, 1, 0.45)
	p_style.border_width_left = 1
	p_style.border_width_right = 1
	p_style.border_width_top = 1
	p_style.border_width_bottom = 1
	p_style.corner_radius_top_left = 12
	p_style.corner_radius_top_right = 12
	p_style.corner_radius_bottom_left = 12
	p_style.corner_radius_bottom_right = 12
	p_style.content_margin_left = 0
	p_style.content_margin_right = 0
	p_style.content_margin_top = 0
	p_style.content_margin_bottom = 0
	portrait_frame.add_theme_stylebox_override("panel", p_style)
	vbox.add_child(portrait_frame)

	var portrait = TextureRect.new()
	portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_frame.add_child(portrait)

	var info_panel = PanelContainer.new()
	info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var info_style = StyleBoxFlat.new()
	info_style.bg_color = Color(0.05, 0.07, 0.13, 0.84)
	info_style.border_color = Color(0.95, 0.78, 0.35, 0.95)
	info_style.border_width_left = 2
	info_style.border_width_right = 2
	info_style.border_width_top = 2
	info_style.border_width_bottom = 2
	info_style.corner_radius_top_left = 14
	info_style.corner_radius_top_right = 14
	info_style.corner_radius_bottom_left = 14
	info_style.corner_radius_bottom_right = 14
	info_style.shadow_color = Color(0.95, 0.78, 0.35, 0.65)
	info_style.shadow_size = 8
	info_style.content_margin_left = 8
	info_style.content_margin_right = 8
	info_style.content_margin_top = 6
	info_style.content_margin_bottom = 6
	info_panel.add_theme_stylebox_override("panel", info_style)
	vbox.add_child(info_panel)

	var info_vbox = VBoxContainer.new()
	info_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	info_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_vbox.add_theme_constant_override("separation", 2)
	info_panel.add_child(info_vbox)

	var name_lbl = Label.new()
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if GameFonts.get_card_name_font() != null:
		name_lbl.add_theme_font_override("font", GameFonts.get_card_name_font())
	name_lbl.add_theme_font_size_override("font_size", 17)
	name_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.66))
	name_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	name_lbl.add_theme_constant_override("shadow_offset_x", 1)
	name_lbl.add_theme_constant_override("shadow_offset_y", 2)
	info_vbox.add_child(name_lbl)

	var house_lbl = Label.new()
	house_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	house_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	house_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if GameFonts.get_body_font() != null:
		house_lbl.add_theme_font_override("font", GameFonts.get_body_font())
	house_lbl.add_theme_font_size_override("font_size", 11)
	house_lbl.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0))
	info_vbox.add_child(house_lbl)

	var stats_lbl = Label.new()
	stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_lbl.add_theme_font_override("font", ThemeDB.fallback_font)
	stats_lbl.add_theme_font_size_override("font_size", 10)
	stats_lbl.add_theme_color_override("font_color", Color(0.84, 0.92, 1.0, 0.96))
	info_vbox.add_child(stats_lbl)

	var glass_front = ColorRect.new()
	glass_front.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	glass_front.size_flags_vertical = Control.SIZE_EXPAND_FILL
	glass_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glass_front_mat = ShaderMaterial.new()
	glass_front_mat.shader = _get_shader("glass_vase_front")
	glass_front.material = glass_front_mat
	glass_panel.add_child(glass_front)

	root.set_meta("card_mist_mat", card_mist_mat)
	root.set_meta("info_style", info_style)
	root.set_meta("p_style", p_style)
	root.set_meta("glass_back_mat", glass_back_mat)
	root.set_meta("glass_front_mat", glass_front_mat)
	root.set_meta("portrait", portrait)
	root.set_meta("name_lbl", name_lbl)
	root.set_meta("house_lbl", house_lbl)
	root.set_meta("stats_lbl", stats_lbl)

	root.mouse_entered.connect(func():
		var tw = create_tween()
		tw.set_parallel(true)
		tw.tween_property(root, "scale", Vector2(1.04, 1.04), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(v: float):
			glass_back_mat.set_shader_parameter("hover_amount", v)
			glass_front_mat.set_shader_parameter("hover_amount", v)
		, 0.0, 1.0, 0.16)
	)
	root.mouse_exited.connect(func():
		var tw = create_tween()
		tw.set_parallel(true)
		tw.tween_property(root, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(v: float):
			glass_back_mat.set_shader_parameter("hover_amount", v)
			glass_front_mat.set_shader_parameter("hover_amount", v)
		, 1.0, 0.0, 0.18)
	)
	root.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_trigger_card_house_fx(root)
	)

	return root

func _assign_next_card_to_slot(slot: Control) -> void:
	if _shuffled_cards.is_empty():
		return
	var card: CardInstance = _shuffled_cards[_next_card_index]
	_next_card_index = (_next_card_index + 1) % _shuffled_cards.size()
	if _next_card_index == 0:
		_prepare_shuffled_showcase()

	var h_col = _get_house_color(card.house)
	var card_mist_mat: ShaderMaterial = slot.get_meta("card_mist_mat")
	var info_style: StyleBoxFlat = slot.get_meta("info_style")
	var p_style: StyleBoxFlat = slot.get_meta("p_style")
	var portrait: TextureRect = slot.get_meta("portrait")
	var name_lbl: Label = slot.get_meta("name_lbl")
	var house_lbl: Label = slot.get_meta("house_lbl")
	var stats_lbl: Label = slot.get_meta("stats_lbl")

	slot.set_meta("card_data", card)
	card_mist_mat.set_shader_parameter("mist_color_a", h_col.lightened(0.22))
	card_mist_mat.set_shader_parameter("mist_color_b", h_col.darkened(0.28))

	info_style.border_color = h_col.lightened(0.15)
	info_style.shadow_color = Color(h_col.r, h_col.g, h_col.b, 0.72)
	p_style.border_color = Color(h_col.r, h_col.g, h_col.b, 0.55)

	if card.image_path != "" and ResourceLoader.exists(card.image_path):
		portrait.texture = load(card.image_path)

	var house_text = ""
	match card.house:
		GameEnums.House.GRYFFINDOR: house_text = "🦁 Gryffindor"
		GameEnums.House.SLYTHERIN: house_text = "🐍 Slytherin"
		GameEnums.House.RAVENCLAW: house_text = "🦅 Ravenclaw"
		GameEnums.House.HUFFLEPUFF: house_text = "🦡 Hufflepuff"

	var type_text = ""
	match card.type:
		GameEnums.CardType.SUPREME_WIZARD: type_text = "⭐ Supreme"
		GameEnums.CardType.HEALER: type_text = "💚 Healer"
		GameEnums.CardType.DUELIST: type_text = "🗡️ Duelist"
		GameEnums.CardType.DAMAGE_DEALER: type_text = "💥 Striker"

	name_lbl.text = card.name
	house_lbl.text = "%s • %s" % [house_text, type_text]
	stats_lbl.text = "HP:%d  ATK:%d  DEF:%.1f  DOD:%d%%" % [
		card.stats.max_hp, card.stats.base_damage, card.stats.defense, int(round(card.stats.dodge_chance * 100.0))
	]

func _trigger_card_house_fx(slot: Control) -> void:
	if not slot.has_meta("card_data"):
		return
	var card: CardInstance = slot.get_meta("card_data")
	var h_col = _get_house_color(card.house)

	var card_tw = create_tween()
	card_tw.tween_property(slot, "scale", Vector2(1.10, 1.10), 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	card_tw.tween_property(slot, "scale", Vector2(1.03, 1.03), 0.26).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	var vp_size = get_viewport_rect().size
	var click_center = slot.get_global_rect().get_center()
	var origin_uv = Vector2(clampf(click_center.x / maxf(vp_size.x, 1.0), 0.0, 1.0), clampf(click_center.y / maxf(vp_size.y, 1.0), 0.0, 1.0))

	var house_id = 0
	var mood_col = Color(0, 0, 0, 0)
	_house_fx_particles.position = click_center
	_house_fx_particles.tangential_accel_min = 0.0
	_house_fx_particles.tangential_accel_max = 0.0
	_house_fx_particles.orbit_velocity_min = 0.0
	_house_fx_particles.orbit_velocity_max = 0.0

	match card.house:
		GameEnums.House.GRYFFINDOR:
			house_id = 0
			mood_col = Color(0.58, 0.16, 0.02, 0.48)
			_house_fx_particles.gravity = Vector2(0, -240)
			_house_fx_particles.color = Color(1.0, 0.52, 0.10, 0.96)
		GameEnums.House.SLYTHERIN:
			house_id = 1
			mood_col = Color(0.01, 0.10, 0.04, 0.72)
			_house_fx_particles.gravity = Vector2(0, -25)
			_house_fx_particles.tangential_accel_min = 120.0
			_house_fx_particles.tangential_accel_max = 220.0
			_house_fx_particles.color = Color(0.18, 1.0, 0.34, 0.96)
		GameEnums.House.RAVENCLAW:
			house_id = 2
			mood_col = Color(0.02, 0.06, 0.22, 0.70)
			_house_fx_particles.gravity = Vector2(0, 0)
			_house_fx_particles.orbit_velocity_min = 0.8
			_house_fx_particles.orbit_velocity_max = 1.5
			_house_fx_particles.color = Color(0.56, 0.88, 1.0, 0.96)
		GameEnums.House.HUFFLEPUFF:
			house_id = 3
			mood_col = Color(0.52, 0.38, 0.06, 0.40)
			_house_fx_particles.gravity = Vector2(0, 35)
			_house_fx_particles.color = Color(1.0, 0.90, 0.32, 0.96)

	_house_fx_mat.set_shader_parameter("origin_uv", origin_uv)
	_house_fx_mat.set_shader_parameter("house_id", house_id)
	_house_fx_particles.restart()
	_house_fx_particles.emitting = true
	_ambient_dust.color = Color(h_col.r, h_col.g, h_col.b, 0.58)

	if _house_fx_tween != null and _house_fx_tween.is_valid():
		_house_fx_tween.kill()
	_golden_vines.growth = 0.0

	_house_fx_tween = create_tween()
	_house_fx_tween.set_parallel(true)
	_house_fx_tween.tween_property(_mood_overlay_rect, "color", mood_col, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_house_fx_tween.tween_property(_mood_overlay_rect, "color", Color(0, 0, 0, 0), 0.72).set_delay(1.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_house_fx_tween.tween_method(func(v: float): _house_fx_mat.set_shader_parameter("progress", v), 0.0, 1.0, 2.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_house_fx_tween.tween_method(func(v: float): _house_fx_mat.set_shader_parameter("intensity", v), 1.25, 0.0, 2.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	if card.house == GameEnums.House.HUFFLEPUFF:
		var btn_rect = _match_wrapper.get_global_rect()
		_golden_vines.target_rect = Rect2(btn_rect.position, Vector2(340, 92))
		_house_fx_tween.tween_property(_golden_vines, "growth", 1.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_house_fx_tween.tween_property(_golden_vines, "growth", 0.0, 0.52).set_delay(1.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

	var shake_tw = create_tween()
	shake_tw.tween_property(_main_menu_layer, "position", Vector2(4, -3), 0.04)
	shake_tw.tween_property(_main_menu_layer, "position", Vector2(-4, 3), 0.04)
	shake_tw.tween_property(_main_menu_layer, "position", Vector2(2, -2), 0.04)
	shake_tw.tween_property(_main_menu_layer, "position", Vector2.ZERO, 0.06)

func _process(delta: float) -> void:
	if _bg_frames.size() > 1 and _menu_bg_rect != null and _menu_bg_rect.visible:
		_bg_frame_timer += delta
		var frame_duration = 1.0 / _bg_fps
		if _bg_frame_timer >= frame_duration:
			_bg_frame_timer -= frame_duration
			_bg_frame_index += _bg_frame_dir
			if _bg_frame_index >= _bg_frames.size() - 1:
				_bg_frame_index = _bg_frames.size() - 1
				_bg_frame_dir = -1
			elif _bg_frame_index <= 0:
				_bg_frame_index = 0
				_bg_frame_dir = 1
			_menu_bg_rect.texture = _bg_frames[_bg_frame_index]

	if not _deck_initialized or _is_transitioning_to_match or not _main_menu_layer.visible:
		return
	var step_y = _deck_scroll_speed * delta
	var pitch = _deck_card_size.y + _deck_gap_y
	var bottom_limit = _deck_viewport.size.y + 50.0
	for col_idx in range(2):
		var col_slots: Array = _deck_columns[col_idx]
		for slot in col_slots:
			slot.position.y += step_y
		for slot in col_slots:
			if slot.position.y > bottom_limit:
				var min_y = slot.position.y
				for other in col_slots:
					if other.position.y < min_y:
						min_y = other.position.y
				slot.position.y = min_y - pitch
				_assign_next_card_to_slot(slot)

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

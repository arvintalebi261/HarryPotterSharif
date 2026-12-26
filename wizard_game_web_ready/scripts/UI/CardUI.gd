class_name CardUI
extends PanelContainer

signal card_clicked(card_ui: CardUI)

var card_data: CardInstance = null
var is_selected: bool = false
var is_targetable: bool = false
var is_face_down: bool = false

var _is_hovered: bool = false
var _displayed_hp_ratio: float = 1.0
var _target_hp_ratio: float = 1.0

static var _texture_cache: Dictionary = {}
static var _soft_particle_tex: GradientTexture2D = null
static var _shaders: Dictionary = {}
static var _dead_material: ShaderMaterial = null

var _card_heal_material: ShaderMaterial

var _portrait_image: TextureRect
var _spell_effect_overlay: ColorRect
var _spell_effect_material: ShaderMaterial
var _aurora_overlay: ColorRect
var _aurora_material: ShaderMaterial

var _bottom_hp_container: PanelContainer
var _heart_icon: TextureRect
var _hp_glass_bar: ColorRect
var _hp_glass_material: ShaderMaterial
var _hp_label: Label

var _info_overlay: PanelContainer
var _house_type_label: Label
var _name_label: Label
var _cast_rune_icon: TextureRect
var _cast_bar: ProgressBar
var _cast_label: Label
var _stats_label: Label
var _status_label: Label

var _protego_overlay: PanelContainer
var _protego_spirit_aura: ColorRect
var _protego_icon_label: Label
var _protego_title_label: Label

var _expelliarmus_overlay: PanelContainer
var _expelliarmus_cross_label: Label
var _disarmed_badge_label: Label

var _crucio_circle_rect: TextureRect
var _crucio_circle_material: ShaderMaterial
var _crucio_circle_spinning: bool = false

var _effect_particles: CPUParticles2D
var _heal_pollen_particles: CPUParticles2D

var _synergy_aura_panel: Panel
var _synergy_aura_style: StyleBoxFlat

var _card_back_overlay: TextureRect
var _card_style: StyleBoxFlat

var _original_position: Vector2 = Vector2.ZERO
var _shake_intensity: float = 0.0
var _shake_timer: float = 0.0

static func _get_shader(key: String) -> Shader:
	if _shaders.has(key):
		return _shaders[key]
	var sh = Shader.new()
	match key:
		"dead":
			sh.code = """
shader_type canvas_item;

void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    float gray = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
    COLOR = vec4(vec3(gray) * 0.40, tex.a);
}
"""
		"heal":
			sh.code = """
shader_type canvas_item;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    vec3 bright = mix(tex.rgb, vec3(1.0, 0.96, 0.82), flash_amount * 0.65);
    COLOR = vec4(bright, tex.a);
}
"""
		"aurora":
			sh.code = """
shader_type canvas_item;
uniform vec4 aurora_color : source_color = vec4(0.75, 0.2, 1.0, 1.0);
uniform float intensity : hint_range(0.0, 1.0) = 0.80;

void fragment() {
    vec2 uv = UV;
    float edge_x = min(uv.x, 1.0 - uv.x);
    float edge_y = min(uv.y, 1.0 - uv.y);
    float edge = min(edge_x, edge_y);

    float t = TIME * 1.8;
    float wave1 = sin(uv.x * 9.0 + t) * 0.5 + 0.5;
    float wave2 = sin(uv.y * 11.0 - t * 1.3 + uv.x * 4.0) * 0.5 + 0.5;
    float ribbon = smoothstep(0.16, 0.0, edge) * (0.45 + 0.55 * wave1 * wave2);

    float curtain = pow(sin(uv.x * 18.0 + sin(uv.y * 6.0 + t)) * 0.5 + 0.5, 2.0);
    float border_glow = exp(-edge * 17.0) * (0.65 + 0.35 * curtain);

    float alpha = clamp((ribbon * 0.55 + border_glow * 0.80) * intensity, 0.0, 0.88);
    vec3 bright_tint = mix(aurora_color.rgb, vec3(1.0, 1.0, 1.0), border_glow * 0.30);
    COLOR = vec4(bright_tint, alpha);
}
"""
		"spell_fx":
			sh.code = """
shader_type canvas_item;
uniform int effect_mode = 0;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
    float v = 0.0;
    float amp = 0.5;
    for (int i = 0; i < 4; i++) {
        v += amp * noise(p);
        p *= 2.05;
        amp *= 0.5;
    }
    return v;
}

float sdSegment(vec2 p, vec2 a, vec2 b) {
    vec2 pa = p - a, ba = b - a;
    float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * h);
}

void fragment() {
    vec2 uv = UV;
    float t = TIME;
    vec3 col = vec3(0.0);
    float alpha = 0.0;

    if (effect_mode == 1) {
        // INCENDIO: Literal rising flames licking up from bottom & sides
        float y_from_bottom = 1.0 - uv.y;
        float n = fbm(vec2(uv.x * 6.5, y_from_bottom * 4.5 - t * 3.2));
        float n2 = fbm(vec2(uv.x * 12.0 + 3.1, y_from_bottom * 8.0 - t * 5.0));
        float flame_height = 0.48 + 0.24 * sin(uv.x * 9.0 + t * 2.5) * 0.5 + n * 0.34;
        float flame = smoothstep(flame_height, flame_height - 0.32, y_from_bottom);
        float edge_lick = smoothstep(0.14, 0.0, min(uv.x, 1.0 - uv.x)) * smoothstep(0.85, 0.15, y_from_bottom) * n2;
        float f = clamp(flame * (0.65 + 0.55 * n2) + edge_lick * 0.8, 0.0, 1.0);
        col = mix(vec3(0.85, 0.12, 0.02), vec3(1.0, 0.52, 0.05), smoothstep(0.15, 0.55, f));
        col = mix(col, vec3(1.0, 0.96, 0.65), smoothstep(0.65, 0.95, f));
        alpha = f * 0.78;
    } else if (effect_mode == 2) {
        // LOCOMOTOR MORTIS: Crystalline frost & ice freezing inward from edges/corners
        float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
        float crystal = fbm(uv * 11.0 + vec2(0.0, t * 0.12));
        float jagged = fbm(uv * 24.0);
        float frost_reach = 0.24 + crystal * 0.22 + jagged * 0.08;
        float frost_mask = smoothstep(frost_reach, frost_reach - 0.14, edge);
        float sparkle = pow(sin(uv.x * 40.0 + uv.y * 35.0 + t * 3.0) * 0.5 + 0.5, 6.0) * frost_mask;
        // Subtle icy glaze across entire card
        float glaze = 0.14 + 0.06 * crystal;
        col = mix(vec3(0.45, 0.85, 1.0), vec3(0.92, 0.98, 1.0), clamp(jagged * 0.8 + sparkle, 0.0, 1.0));
        alpha = clamp(frost_mask * 0.78 + glaze, 0.0, 0.84);
    } else if (effect_mode == 3) {
        // PETRIFICUS TOTALUS: Glowing metallic arcane chains across lower half
        float lower = smoothstep(0.32, 0.45, uv.y);
        vec2 p1 = vec2(uv.x * 7.0 + uv.y * 3.5, uv.y * 7.0 - uv.x * 3.5);
        vec2 p2 = vec2(uv.x * 7.0 - uv.y * 3.5, uv.y * 7.0 + uv.x * 3.5);
        float c1 = abs(fract(p1.y) - 0.5);
        float c2 = abs(fract(p2.y) - 0.5);
        float link1 = smoothstep(0.11, 0.03, abs(c1 - 0.06 * sin(p1.x * 6.28)));
        float link2 = smoothstep(0.11, 0.03, abs(c2 - 0.06 * sin(p2.x * 6.28)));
        float chain = max(link1, link2) * lower;
        float sheen = 0.75 + 0.25 * sin(uv.x * 12.0 - t * 3.0);
        col = mix(vec3(0.55, 0.65, 0.78), vec3(0.92, 0.96, 1.0), sheen * 0.65);
        alpha = chain * 0.76;
    } else if (effect_mode == 4) {
        // SECTUMSEMPRA: Deep glowing crimson diagonal blade slashes
        float s1 = sdSegment(uv, vec2(0.16, 0.18), vec2(0.84, 0.52));
        float s2 = sdSegment(uv, vec2(0.14, 0.40), vec2(0.86, 0.72));
        float s3 = sdSegment(uv, vec2(0.22, 0.62), vec2(0.78, 0.86));
        float d = min(s1, min(s2, s3));
        float pulse = 0.75 + 0.25 * sin(t * 4.2);
        float cut = smoothstep(0.032, 0.005, d);
        float glow = exp(-d * 24.0) * 0.75 * pulse;
        col = mix(vec3(0.75, 0.02, 0.08), vec3(1.0, 0.45, 0.45), cut * 0.8);
        alpha = clamp(cut + glow, 0.0, 0.85);
    } else if (effect_mode == 5) {
        // PARTIS TEMPORUS: Swirling protective golden-orange fire ring around card
        vec2 c = (uv - 0.5) * 2.0;
        float r = length(c);
        float a = atan(c.y, c.x);
        float swirl = fbm(vec2(a * 2.5 + t * 1.4, r * 5.0 - t * 2.0));
        float ring = smoothstep(0.22, 0.0, abs(r - 0.82 - (swirl - 0.5) * 0.16));
        col = mix(vec3(1.0, 0.42, 0.05), vec3(1.0, 0.92, 0.52), swirl);
        alpha = ring * 0.82;
    } else if (effect_mode == 6) {
        // LEGILIMENS: Psychic violet concentric mind-probe ripple waves
        vec2 c = (uv - 0.5) * 2.0;
        float r = length(c);
        float wave = pow(sin(r * 18.0 - t * 4.5) * 0.5 + 0.5, 4.0);
        float mask = smoothstep(1.1, 0.15, r);
        col = mix(vec3(0.65, 0.20, 1.0), vec3(0.95, 0.75, 1.0), wave);
        alpha = wave * mask * 0.55;
    } else if (effect_mode == 7) {
        // MORSMORDRE: Eerie toxic-green Dark Mark mist billowing from bottom
        float n = fbm(vec2(uv.x * 5.0 + sin(t * 0.7) * 0.5, (1.0 - uv.y) * 4.0 - t * 1.1));
        float mist = smoothstep(0.85, 0.1, 1.0 - uv.y) * smoothstep(0.25, 0.75, n);
        col = mix(vec3(0.05, 0.45, 0.15), vec3(0.35, 1.0, 0.42), n);
        alpha = mist * 0.65;
    } else if (effect_mode == 8) {
        // PIERTOTUM LOCOMOTOR / PROTEGO MAXIMA: Runic hexagonal stone armor barrier
        float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
        vec2 g = uv * vec2(8.0, 10.5);
        vec2 gv = abs(fract(g) - 0.5);
        float hex_line = smoothstep(0.42, 0.49, max(gv.x, gv.y));
        float sheen = 0.6 + 0.4 * sin(uv.y * 8.0 - t * 2.5);
        float frame = smoothstep(0.24, 0.0, edge);
        col = mix(vec3(0.68, 0.64, 0.54), vec3(0.95, 0.90, 0.75), sheen);
        alpha = clamp(hex_line * 0.45 * sheen + frame * 0.35, 0.0, 0.72);
    } else if (effect_mode == 9) {
        // LUMOS / LUMOS MAXIMA: Blinding warm golden sunbeams
        float beam1 = pow(sin((uv.x * 1.4 + uv.y * 0.7) * 8.0 - t * 2.2) * 0.5 + 0.5, 4.0);
        float flare = exp(-length(uv - vec2(0.5, 0.25)) * 2.4);
        col = vec3(1.0, 0.97, 0.72);
        alpha = clamp(beam1 * 0.35 + flare * 0.55, 0.0, 0.75);
    } else if (effect_mode == 10) {
        // NOX: Swirling midnight-indigo shadow cloak
        float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
        float n = fbm(uv * 6.0 + vec2(t * 0.6, -t * 0.8));
        float veil = smoothstep(0.35, 0.0, edge) * (0.55 + 0.45 * n);
        col = mix(vec3(0.06, 0.04, 0.16), vec3(0.32, 0.18, 0.62), n);
        alpha = veil * 0.80;
    } else if (effect_mode == 11) {
        // SALVIO HEXIA: Shimmering emerald-silver camouflage ripples
        float ripple = pow(sin(uv.y * 22.0 - t * 3.0 + sin(uv.x * 10.0) * 1.5) * 0.5 + 0.5, 5.0);
        col = mix(vec3(0.25, 0.90, 0.58), vec3(0.88, 1.0, 0.95), ripple);
        alpha = ripple * 0.50;
    } else if (effect_mode == 12) {
        // STUPEFY: Crackling crimson-white electric stun arcs
        float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
        float bolt = abs(sin(uv.y * 28.0 + t * 14.0 + fbm(uv * 16.0 + t * 3.0) * 6.0));
        float arc = smoothstep(0.14, 0.0, bolt) * smoothstep(0.28, 0.0, edge);
        col = mix(vec3(1.0, 0.22, 0.18), vec3(1.0, 0.95, 0.92), arc);
        alpha = arc * 0.85;
    } else if (effect_mode == 13) {
        // CRUCIO: Writhing dark-violet torture veins along edges
        float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
        float v = abs(fbm(uv * 9.0 + vec2(t * 0.5, -t * 0.7)) - 0.5);
        float vein = smoothstep(0.075, 0.008, v) * smoothstep(0.34, 0.0, edge);
        col = mix(vec3(0.55, 0.05, 0.85), vec3(1.0, 0.55, 1.0), vein);
        alpha = vein * 0.80;
    }

    COLOR = vec4(col, clamp(alpha, 0.0, 0.88));
}
"""
		"wood":
			sh.code = """
shader_type canvas_item;

void fragment() {
    vec2 uv = UV;
    float plank = fract(uv.y * 3.0);
    float seam = smoothstep(0.0, 0.08, plank) * smoothstep(1.0, 0.92, plank);

    float grain = sin(uv.x * 38.0 + sin(uv.y * 14.0) * 2.5) * 0.5 + 0.5;
    float fine = sin(uv.x * 95.0 + uv.y * 20.0) * 0.5 + 0.5;
    float wood_mix = grain * 0.65 + fine * 0.35;

    vec3 dark_wood = vec3(0.24, 0.14, 0.07);
    vec3 light_wood = vec3(0.45, 0.27, 0.13);
    vec3 col = mix(dark_wood, light_wood, wood_mix);

    col *= (0.78 + 0.22 * seam);
    col += vec3(0.08, 0.05, 0.02) * smoothstep(0.25, 0.0, uv.y);
    col *= mix(0.82, 1.0, smoothstep(1.0, 0.75, uv.y));

    COLOR = vec4(col, 0.96);
}
"""
		"hp_glass":
			sh.code = """
shader_type canvas_item;
uniform float hp_ratio : hint_range(0.0, 1.0) = 1.0;
uniform vec4 fill_color : source_color = vec4(0.08, 0.72, 0.22, 1.0);
uniform vec2 bar_size = vec2(150.0, 14.0);

float sdCapsule(vec2 p, vec2 size) {
    float r = size.y * 0.5;
    vec2 q = abs(p) - vec2(max(0.0, size.x * 0.5 - r), 0.0);
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float bubble(vec2 px, vec2 center, float radius) {
    float d = length(px - center);
    float ring = smoothstep(radius, radius * 0.55, d) - smoothstep(radius * 0.62, radius * 0.15, d) * 0.55;
    float spec = smoothstep(radius * 0.42, 0.0, length(px - (center + vec2(-radius * 0.28, -radius * 0.28))));
    return clamp(ring * 0.55 + spec * 0.85, 0.0, 1.0);
}

void fragment() {
    vec2 px = (UV - 0.5) * bar_size;
    float d = sdCapsule(px, bar_size - vec2(2.0, 2.0));

    // Clip outside glass capsule
    float outer_mask = smoothstep(1.0, -0.6, d);
    if (outer_mask <= 0.001) {
        discard;
    }

    // Recessed dark glass interior background
    vec3 bg_col = mix(vec3(0.05, 0.07, 0.10), vec3(0.11, 0.14, 0.19), 1.0 - UV.y);

    // Animated liquid meniscus wave at the right fill edge
    float wave = sin(UV.y * 14.0 + TIME * 4.5) * 0.012;
    float fill_edge = hp_ratio + wave * step(0.02, hp_ratio) * step(hp_ratio, 0.98);
    float liquid_mask = smoothstep(fill_edge + 0.012, fill_edge - 0.012, UV.x) * step(0.001, hp_ratio);

    // Rich liquid body gradient (brighter near top, deeper near bottom)
    float depth_grad = 0.72 + 0.38 * (1.0 - UV.y);
    float shimmer = 0.06 * sin(UV.x * 16.0 - TIME * 2.8 + UV.y * 6.0);
    vec3 liquid_col = fill_color.rgb * depth_grad + vec3(shimmer);

    // Glowing meniscus rim right at the liquid edge
    float meniscus = smoothstep(0.028, 0.0, abs(UV.x - fill_edge)) * step(0.02, hp_ratio) * step(hp_ratio, 0.98);
    liquid_col += vec3(0.35, 0.45, 0.40) * meniscus;

    // Animated rising & drifting bubbles inside the liquid
    vec2 b_px = UV * bar_size;
    float b_total = 0.0;
    for (int i = 0; i < 6; i++) {
        float fi = float(i);
        float speed = 0.28 + 0.09 * mod(fi * 1.7, 3.0);
        float by = 1.0 - fract(TIME * speed + fi * 0.21);
        float bx = fract(0.11 + fi * 0.165 + sin(TIME * 1.6 + fi * 2.1) * 0.018);
        float br = 1.6 + 0.85 * mod(fi, 3.0);
        b_total += bubble(b_px, vec2(bx * bar_size.x, by * bar_size.y), br);
    }
    liquid_col = mix(liquid_col, vec3(0.92, 1.0, 0.98), clamp(b_total * 0.55, 0.0, 0.78));

    vec3 col = mix(bg_col, liquid_col, liquid_mask);

    // Glossy glass capsule top specular reflection streak
    float top_gloss = smoothstep(0.42, 0.12, UV.y) * smoothstep(0.04, 0.16, UV.y) * smoothstep(0.02, 0.12, UV.x) * smoothstep(0.98, 0.88, UV.x);
    col = mix(col, vec3(1.0, 1.0, 1.0), top_gloss * 0.42);

    // Subtle bottom inner glass bounce light
    float bot_gloss = smoothstep(0.76, 0.94, UV.y) * smoothstep(0.06, 0.18, UV.x) * smoothstep(0.94, 0.82, UV.x);
    col += vec3(0.22, 0.28, 0.34) * bot_gloss * 0.35;

    // Crisp translucent glass capsule border rim
    float rim = smoothstep(2.0, 0.3, abs(d));
    col = mix(col, vec3(0.82, 0.92, 1.0), rim * 0.72);

    COLOR = vec4(col, outer_mask * 0.96);
}
"""
		"white_key":
			sh.code = """
shader_type canvas_item;

void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    float whiteness = min(tex.r, min(tex.g, tex.b));
    float max_c = max(tex.r, max(tex.g, tex.b));
    float sat = max_c - whiteness;
    float bg_mask = smoothstep(0.84, 0.96, whiteness) * smoothstep(0.14, 0.02, sat);
    float alpha = tex.a * (1.0 - bg_mask);
    COLOR = vec4(tex.rgb, alpha);
}
"""
		"crucio":
			sh.code = """
shader_type canvas_item;
uniform vec4 house_color : source_color = vec4(0.15, 0.95, 0.35, 1.0);
uniform float fade_alpha : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
    float whiteness = min(tex.r, min(tex.g, tex.b));
    float max_c = max(tex.r, max(tex.g, tex.b));
    float sat = max_c - whiteness;

    float ink = clamp((1.0 - lum) * 1.45 + sat * 0.95, 0.0, 1.0);
    float alpha = smoothstep(0.12, 0.45, ink) * tex.a * fade_alpha;

    vec3 tinted = mix(house_color.rgb * 0.85, vec3(1.0, 1.0, 1.0), clamp(sat * 0.35, 0.0, 0.45));
    COLOR = vec4(tinted, alpha);
}
"""
		"patronus_blue":
			sh.code = """
shader_type canvas_item;

void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    if (tex.a <= 0.01) {
        discard;
    }
    float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
    float shimmer = 0.08 * sin(TIME * 3.5 + UV.y * 8.0);
    vec3 deep_blue = vec3(0.22, 0.62, 1.0);
    vec3 bright_cyan = vec3(0.86, 0.97, 1.0);
    vec3 patronus_col = mix(deep_blue, bright_cyan, clamp(lum * 0.95 + 0.18 + shimmer, 0.0, 1.0));
    COLOR = vec4(patronus_col, tex.a * 0.80);
}
"""
		"spirit_crest":
			sh.code = """
shader_type canvas_item;
uniform vec4 spirit_color : source_color = vec4(0.32, 0.78, 1.0, 1.0);

void fragment() {
    vec2 uv = (UV - 0.5) * 2.0;
    float r = length(uv);
    float a = atan(uv.y, uv.x);
    float pulse = 0.05 * sin(TIME * 3.0 + a * 6.0);
    float halo = exp(-(r - 0.1 + pulse) * 3.0) * 0.72;
    float ring = smoothstep(0.06, 0.0, abs(r - 0.68 - pulse * 0.6)) * 0.58;
    float alpha = clamp(halo + ring, 0.0, 0.85);
    COLOR = vec4(mix(spirit_color.rgb, vec3(0.90, 0.98, 1.0), ring * 0.65), alpha);
}
"""
	_shaders[key] = sh
	return sh

static func _get_dead_material() -> ShaderMaterial:
	if _dead_material == null:
		_dead_material = ShaderMaterial.new()
		_dead_material.shader = _get_shader("dead")
	return _dead_material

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
	custom_minimum_size = Vector2(195, 260)
	mouse_filter = Control.MOUSE_FILTER_STOP

	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

	_card_heal_material = ShaderMaterial.new()
	_card_heal_material.shader = _get_shader("heal")

	_setup_style()
	_build_visual_tree()

	if card_data != null:
		_displayed_hp_ratio = float(card_data.current_hp) / float(maxi(1, card_data.stats.max_hp))
		_target_hp_ratio = _displayed_hp_ratio
		update_visuals()

func _setup_style() -> void:
	_card_style = StyleBoxFlat.new()
	_card_style.corner_radius_top_left = 10
	_card_style.corner_radius_top_right = 10
	_card_style.corner_radius_bottom_left = 10
	_card_style.corner_radius_bottom_right = 10
	_card_style.border_width_left = 3
	_card_style.border_width_right = 3
	_card_style.border_width_top = 3
	_card_style.border_width_bottom = 3
	_card_style.content_margin_left = 0
	_card_style.content_margin_right = 0
	_card_style.content_margin_top = 0
	_card_style.content_margin_bottom = 0
	_card_style.bg_color = Color(0.08, 0.09, 0.12)
	_card_style.border_color = Color(0.4, 0.4, 0.5)
	add_theme_stylebox_override("panel", _card_style)
	clip_children = CanvasItem.CLIP_CHILDREN_ONLY

func _build_visual_tree() -> void:
	var root_control = Control.new()
	root_control.mouse_filter = Control.MOUSE_FILTER_PASS
	root_control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_control.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(root_control)

	# 1. Portrait
	_portrait_image = TextureRect.new()
	_portrait_image.anchor_right = 1.0
	_portrait_image.anchor_bottom = 1.0
	_portrait_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait_image.mouse_filter = Control.MOUSE_FILTER_PASS
	root_control.add_child(_portrait_image)

	# 2. Per-Spell Effect Shader Overlay
	_spell_effect_overlay = ColorRect.new()
	_spell_effect_overlay.anchor_right = 1.0
	_spell_effect_overlay.anchor_bottom = 1.0
	_spell_effect_overlay.offset_bottom = -44
	_spell_effect_overlay.visible = false
	_spell_effect_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spell_effect_material = ShaderMaterial.new()
	_spell_effect_material.shader = _get_shader("spell_fx")
	_spell_effect_overlay.material = _spell_effect_material
	root_control.add_child(_spell_effect_overlay)

	# 3. Aurora Border Overlay
	_aurora_overlay = ColorRect.new()
	_aurora_overlay.anchor_right = 1.0
	_aurora_overlay.anchor_bottom = 1.0
	_aurora_overlay.visible = false
	_aurora_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aurora_material = ShaderMaterial.new()
	_aurora_material.shader = _get_shader("aurora")
	_aurora_overlay.material = _aurora_material
	root_control.add_child(_aurora_overlay)

	# 4. Synergy Aura Halo
	_synergy_aura_panel = Panel.new()
	_synergy_aura_panel.anchor_right = 1.0
	_synergy_aura_panel.anchor_bottom = 1.0
	_synergy_aura_panel.visible = false
	_synergy_aura_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_synergy_aura_style = StyleBoxFlat.new()
	_synergy_aura_style.corner_radius_top_left = 10
	_synergy_aura_style.corner_radius_top_right = 10
	_synergy_aura_style.corner_radius_bottom_left = 10
	_synergy_aura_style.corner_radius_bottom_right = 10
	_synergy_aura_style.border_width_left = 5
	_synergy_aura_style.border_width_right = 5
	_synergy_aura_style.border_width_top = 5
	_synergy_aura_style.border_width_bottom = 5
	_synergy_aura_style.draw_center = false
	_synergy_aura_panel.add_theme_stylebox_override("panel", _synergy_aura_style)
	root_control.add_child(_synergy_aura_panel)

	var soft_tex = _get_soft_particle_texture()

	# 5. Dynamic Per-Spell Persistent Particles
	_effect_particles = CPUParticles2D.new()
	_effect_particles.texture = soft_tex
	_effect_particles.position = Vector2(97, 195)
	_effect_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_effect_particles.emission_rect_extents = Vector2(82, 18)
	_effect_particles.emitting = false
	_effect_particles.amount = 28
	_effect_particles.lifetime = 0.95
	_effect_particles.direction = Vector2.UP
	_effect_particles.spread = 35.0
	_effect_particles.gravity = Vector2(0, -45)
	_effect_particles.initial_velocity_min = 25.0
	_effect_particles.initial_velocity_max = 75.0
	_effect_particles.scale_amount_min = 0.22
	_effect_particles.scale_amount_max = 0.58
	_effect_particles.color = Color(1.0, 0.45, 0.1, 0.90)
	root_control.add_child(_effect_particles)

	# 6. Heal Rising Pollen Sparkles
	_heal_pollen_particles = CPUParticles2D.new()
	_heal_pollen_particles.texture = soft_tex
	_heal_pollen_particles.position = Vector2(97, 240)
	_heal_pollen_particles.emitting = false
	_heal_pollen_particles.one_shot = true
	_heal_pollen_particles.amount = 32
	_heal_pollen_particles.lifetime = 1.1
	_heal_pollen_particles.explosiveness = 0.2
	_heal_pollen_particles.spread = 45.0
	_heal_pollen_particles.direction = Vector2.UP
	_heal_pollen_particles.gravity = Vector2(0, -60)
	_heal_pollen_particles.initial_velocity_min = 50.0
	_heal_pollen_particles.initial_velocity_max = 120.0
	_heal_pollen_particles.scale_amount_min = 0.20
	_heal_pollen_particles.scale_amount_max = 0.50
	_heal_pollen_particles.color = Color(1.0, 0.98, 0.85, 0.95)
	root_control.add_child(_heal_pollen_particles)

	# 7. Disarmed / Stunned Overlay
	_expelliarmus_overlay = PanelContainer.new()
	_expelliarmus_overlay.anchor_right = 1.0
	_expelliarmus_overlay.anchor_bottom = 1.0
	_expelliarmus_overlay.offset_bottom = -44
	_expelliarmus_overlay.visible = false
	_expelliarmus_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var exp_style = StyleBoxFlat.new()
	exp_style.bg_color = Color(0.35, 0.04, 0.20, 0.32)
	_expelliarmus_overlay.add_theme_stylebox_override("panel", exp_style)
	root_control.add_child(_expelliarmus_overlay)

	var exp_center = CenterContainer.new()
	exp_center.anchor_right = 1.0
	exp_center.anchor_bottom = 1.0
	_expelliarmus_overlay.add_child(exp_center)

	var exp_vbox = VBoxContainer.new()
	exp_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	exp_center.add_child(exp_vbox)

	_expelliarmus_cross_label = Label.new()
	_expelliarmus_cross_label.text = "✕"
	_expelliarmus_cross_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_expelliarmus_cross_label.add_theme_font_size_override("font_size", 68)
	_expelliarmus_cross_label.add_theme_color_override("font_color", Color(1.0, 0.25, 0.65, 0.88))
	_expelliarmus_cross_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	_expelliarmus_cross_label.add_theme_constant_override("shadow_offset_x", 3)
	_expelliarmus_cross_label.add_theme_constant_override("shadow_offset_y", 3)
	exp_vbox.add_child(_expelliarmus_cross_label)

	_disarmed_badge_label = Label.new()
	_disarmed_badge_label.text = "DISARMED"
	_disarmed_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if GameFonts.get_spell_font() != null:
		_disarmed_badge_label.add_theme_font_override("font", GameFonts.get_spell_font())
	_disarmed_badge_label.add_theme_font_size_override("font_size", 15)
	_disarmed_badge_label.add_theme_color_override("font_color", Color(1.0, 0.75, 0.92))
	exp_vbox.add_child(_disarmed_badge_label)

	# 8. Protego / Patronus Ethereal Blue Spirit Overlay
	_protego_overlay = PanelContainer.new()
	_protego_overlay.anchor_right = 1.0
	_protego_overlay.anchor_bottom = 1.0
	_protego_overlay.visible = false
	_protego_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var prot_style = StyleBoxFlat.new()
	prot_style.bg_color = Color(0.06, 0.24, 0.45, 0.24)
	_protego_overlay.add_theme_stylebox_override("panel", prot_style)
	root_control.add_child(_protego_overlay)

	var prot_root = Control.new()
	prot_root.anchor_right = 1.0
	prot_root.anchor_bottom = 1.0
	prot_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_protego_overlay.add_child(prot_root)

	_protego_spirit_aura = ColorRect.new()
	_protego_spirit_aura.custom_minimum_size = Vector2(156, 156)
	_protego_spirit_aura.size = Vector2(156, 156)
	_protego_spirit_aura.position = Vector2(19, 24)
	_protego_spirit_aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var spirit_mat = ShaderMaterial.new()
	spirit_mat.shader = _get_shader("spirit_crest")
	_protego_spirit_aura.material = spirit_mat
	prot_root.add_child(_protego_spirit_aura)

	var prot_center = CenterContainer.new()
	prot_center.anchor_right = 1.0
	prot_center.anchor_bottom = 1.0
	prot_center.offset_bottom = -36
	prot_root.add_child(prot_center)

	var prot_vbox = VBoxContainer.new()
	prot_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	prot_center.add_child(prot_vbox)

	_protego_icon_label = Label.new()
	_protego_icon_label.text = "🦁"
	_protego_icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_protego_icon_label.add_theme_font_size_override("font_size", 80)
	var pblue_mat = ShaderMaterial.new()
	pblue_mat.shader = _get_shader("patronus_blue")
	_protego_icon_label.material = pblue_mat
	prot_vbox.add_child(_protego_icon_label)

	_protego_title_label = Label.new()
	_protego_title_label.text = "PROTEGO SHIELD"
	_protego_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if GameFonts.get_spell_font() != null:
		_protego_title_label.add_theme_font_override("font", GameFonts.get_spell_font())
	_protego_title_label.add_theme_font_size_override("font_size", 14)
	_protego_title_label.add_theme_color_override("font_color", Color(0.75, 0.94, 1.0, 0.95))
	prot_vbox.add_child(_protego_title_label)

	# 9. Crucio Rotating Magic Circle
	_crucio_circle_rect = TextureRect.new()
	_crucio_circle_rect.custom_minimum_size = Vector2(188, 188)
	_crucio_circle_rect.size = Vector2(188, 188)
	_crucio_circle_rect.position = Vector2(3.5, 14.0)
	_crucio_circle_rect.pivot_offset = Vector2(94.0, 94.0)
	_crucio_circle_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_crucio_circle_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_crucio_circle_rect.visible = false
	_crucio_circle_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crucio_circle_material = ShaderMaterial.new()
	_crucio_circle_material.shader = _get_shader("crucio")
	_crucio_circle_material.set_shader_parameter("fade_alpha", 0.0)
	_crucio_circle_rect.material = _crucio_circle_material
	_load_crucio_circle_texture()
	root_control.add_child(_crucio_circle_rect)

	# 10. Wooden Deck Bottom Health Bar Container
	_bottom_hp_container = PanelContainer.new()
	_bottom_hp_container.anchor_left = 0.0
	_bottom_hp_container.anchor_right = 1.0
	_bottom_hp_container.anchor_top = 1.0
	_bottom_hp_container.anchor_bottom = 1.0
	_bottom_hp_container.offset_top = -44
	_bottom_hp_container.offset_bottom = 0
	_bottom_hp_container.mouse_filter = Control.MOUSE_FILTER_PASS
	_bottom_hp_container.clip_contents = true

	var hp_box_style = StyleBoxFlat.new()
	hp_box_style.bg_color = Color(0.24, 0.14, 0.07, 0.96)
	hp_box_style.border_color = Color(0.55, 0.36, 0.16, 0.95)
	hp_box_style.border_width_top = 2
	hp_box_style.border_width_left = 2
	hp_box_style.border_width_right = 2
	hp_box_style.border_width_bottom = 2
	hp_box_style.corner_radius_bottom_left = 8
	hp_box_style.corner_radius_bottom_right = 8
	hp_box_style.content_margin_left = 2
	hp_box_style.content_margin_right = 2
	hp_box_style.content_margin_top = 2
	hp_box_style.content_margin_bottom = 2
	_bottom_hp_container.add_theme_stylebox_override("panel", hp_box_style)
	root_control.add_child(_bottom_hp_container)

	var wood_bg = ColorRect.new()
	wood_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wood_bg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wood_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wood_mat = ShaderMaterial.new()
	wood_mat.shader = _get_shader("wood")
	wood_bg.material = wood_mat
	_bottom_hp_container.add_child(wood_bg)

	var hp_margin = MarginContainer.new()
	hp_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hp_margin.mouse_filter = Control.MOUSE_FILTER_PASS
	hp_margin.add_theme_constant_override("margin_left", 6)
	hp_margin.add_theme_constant_override("margin_right", 8)
	hp_margin.add_theme_constant_override("margin_top", 4)
	hp_margin.add_theme_constant_override("margin_bottom", 3)
	_bottom_hp_container.add_child(hp_margin)

	var hp_row = HBoxContainer.new()
	hp_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	hp_row.mouse_filter = Control.MOUSE_FILTER_PASS
	hp_row.add_theme_constant_override("separation", 6)
	hp_margin.add_child(hp_row)

	_heart_icon = TextureRect.new()
	_heart_icon.custom_minimum_size = Vector2(26, 26)
	_heart_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_heart_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_heart_icon.mouse_filter = Control.MOUSE_FILTER_PASS
	_heart_icon.pivot_offset = Vector2(13, 13)
	var wk_mat = ShaderMaterial.new()
	wk_mat.shader = _get_shader("white_key")
	_heart_icon.material = wk_mat
	_load_heart_texture()
	hp_row.add_child(_heart_icon)

	var hp_vbox = VBoxContainer.new()
	hp_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hp_vbox.mouse_filter = Control.MOUSE_FILTER_PASS
	hp_vbox.add_theme_constant_override("separation", 2)
	hp_row.add_child(hp_vbox)

	_hp_glass_bar = ColorRect.new()
	_hp_glass_bar.custom_minimum_size = Vector2(0, 14)
	_hp_glass_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hp_glass_bar.mouse_filter = Control.MOUSE_FILTER_PASS
	_hp_glass_material = ShaderMaterial.new()
	_hp_glass_material.shader = _get_shader("hp_glass")
	_hp_glass_material.set_shader_parameter("hp_ratio", 1.0)
	_hp_glass_material.set_shader_parameter("fill_color", Color(0.08, 0.72, 0.22))
	_hp_glass_material.set_shader_parameter("bar_size", Vector2(146.0, 14.0))
	_hp_glass_bar.material = _hp_glass_material
	hp_vbox.add_child(_hp_glass_bar)

	_hp_label = Label.new()
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_label.text = "100 / 100"
	_hp_label.mouse_filter = Control.MOUSE_FILTER_PASS
	if GameFonts.get_body_font() != null:
		_hp_label.add_theme_font_override("font", GameFonts.get_body_font())
	_hp_label.add_theme_font_size_override("font_size", 12)
	_hp_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88, 0.98))
	_hp_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	_hp_label.add_theme_constant_override("shadow_offset_x", 1)
	_hp_label.add_theme_constant_override("shadow_offset_y", 1)
	hp_vbox.add_child(_hp_label)

	# 11. Info Overlay (Hover / Selected)
	_info_overlay = PanelContainer.new()
	_info_overlay.anchor_left = 0.0
	_info_overlay.anchor_right = 1.0
	_info_overlay.anchor_top = 0.0
	_info_overlay.anchor_bottom = 1.0
	_info_overlay.offset_bottom = -44
	_info_overlay.visible = false
	_info_overlay.mouse_filter = Control.MOUSE_FILTER_PASS
	var info_style = StyleBoxFlat.new()
	info_style.bg_color = Color(0.04, 0.05, 0.08, 0.93)
	info_style.corner_radius_top_left = 8
	info_style.corner_radius_top_right = 8
	info_style.content_margin_left = 8
	info_style.content_margin_right = 8
	info_style.content_margin_top = 8
	info_style.content_margin_bottom = 6
	_info_overlay.add_theme_stylebox_override("panel", info_style)
	root_control.add_child(_info_overlay)

	var info_vbox = VBoxContainer.new()
	info_vbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	info_vbox.mouse_filter = Control.MOUSE_FILTER_PASS
	info_vbox.add_theme_constant_override("separation", 4)
	_info_overlay.add_child(info_vbox)

	_house_type_label = Label.new()
	_house_type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_house_type_label.text = "House • Type"
	_house_type_label.mouse_filter = Control.MOUSE_FILTER_PASS
	if GameFonts.get_body_font() != null:
		_house_type_label.add_theme_font_override("font", GameFonts.get_body_font())
	_house_type_label.add_theme_font_size_override("font_size", 15)
	_house_type_label.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0))
	_house_type_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	_house_type_label.add_theme_constant_override("shadow_offset_x", 1)
	_house_type_label.add_theme_constant_override("shadow_offset_y", 1)
	info_vbox.add_child(_house_type_label)

	_name_label = Label.new()
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.text = "Wizard Name"
	_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_label.mouse_filter = Control.MOUSE_FILTER_PASS
	if GameFonts.get_card_name_font() != null:
		_name_label.add_theme_font_override("font", GameFonts.get_card_name_font())
	_name_label.add_theme_font_size_override("font_size", 21)
	_name_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
	info_vbox.add_child(_name_label)

	var sep = HSeparator.new()
	sep.mouse_filter = Control.MOUSE_FILTER_PASS
	info_vbox.add_child(sep)

	var cast_row = HBoxContainer.new()
	cast_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	cast_row.mouse_filter = Control.MOUSE_FILTER_PASS
	cast_row.add_theme_constant_override("separation", 6)
	info_vbox.add_child(cast_row)

	_cast_rune_icon = TextureRect.new()
	_cast_rune_icon.custom_minimum_size = Vector2(24, 24)
	_cast_rune_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cast_rune_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cast_rune_icon.mouse_filter = Control.MOUSE_FILTER_PASS
	_cast_rune_icon.pivot_offset = Vector2(12, 12)
	if ResourceLoader.exists("res://assets/images/generic-cast.png"):
		_cast_rune_icon.texture = load("res://assets/images/generic-cast.png")
	cast_row.add_child(_cast_rune_icon)

	var cast_vbox = VBoxContainer.new()
	cast_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cast_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	cast_vbox.mouse_filter = Control.MOUSE_FILTER_PASS
	cast_vbox.add_theme_constant_override("separation", 2)
	cast_row.add_child(cast_vbox)

	_cast_bar = ProgressBar.new()
	_cast_bar.custom_minimum_size = Vector2(0, 10)
	_cast_bar.show_percentage = false
	_cast_bar.max_value = 8
	_cast_bar.value = 0
	_cast_bar.mouse_filter = Control.MOUSE_FILTER_PASS
	var cast_bg = StyleBoxFlat.new()
	cast_bg.bg_color = Color(0.08, 0.12, 0.22)
	cast_bg.corner_radius_top_left = 3
	cast_bg.corner_radius_top_right = 3
	cast_bg.corner_radius_bottom_left = 3
	cast_bg.corner_radius_bottom_right = 3
	var cast_fg = StyleBoxFlat.new()
	cast_fg.bg_color = Color(0.2, 0.65, 1.0)
	cast_fg.corner_radius_top_left = 3
	cast_fg.corner_radius_top_right = 3
	cast_fg.corner_radius_bottom_left = 3
	cast_fg.corner_radius_bottom_right = 3
	_cast_bar.add_theme_stylebox_override("background", cast_bg)
	_cast_bar.add_theme_stylebox_override("fill", cast_fg)
	cast_vbox.add_child(_cast_bar)

	_cast_label = Label.new()
	_cast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cast_label.text = "Cast: 0 / 8"
	_cast_label.mouse_filter = Control.MOUSE_FILTER_PASS
	if GameFonts.get_body_font() != null:
		_cast_label.add_theme_font_override("font", GameFonts.get_body_font())
	_cast_label.add_theme_font_size_override("font_size", 13)
	cast_vbox.add_child(_cast_label)

	_stats_label = Label.new()
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_label.text = "ATK: 8  DEF: 1.0\nSKL: 10%  ATT: +1"
	_stats_label.mouse_filter = Control.MOUSE_FILTER_PASS
	if GameFonts.get_body_font() != null:
		_stats_label.add_theme_font_override("font", GameFonts.get_body_font())
	_stats_label.add_theme_font_size_override("font_size", 13)
	info_vbox.add_child(_stats_label)

	_status_label = Label.new()
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.text = ""
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.mouse_filter = Control.MOUSE_FILTER_PASS
	if GameFonts.get_body_font() != null:
		_status_label.add_theme_font_override("font", GameFonts.get_body_font())
	_status_label.add_theme_font_size_override("font_size", 12)
	info_vbox.add_child(_status_label)

	# 12. Card Back Overlay
	_card_back_overlay = TextureRect.new()
	_card_back_overlay.anchor_right = 1.0
	_card_back_overlay.anchor_bottom = 1.0
	_card_back_overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_card_back_overlay.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_card_back_overlay.visible = false
	_card_back_overlay.z_index = 20
	_card_back_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back_tex = GameFonts.load_card_back_texture()
	if back_tex != null:
		_card_back_overlay.texture = back_tex
	root_control.add_child(_card_back_overlay)

func _load_heart_texture() -> void:
	if ResourceLoader.exists("res://assets/images/heart.png"):
		_heart_icon.texture = load("res://assets/images/heart.png")
	elif ResourceLoader.exists("res://assets/images/heart.jpg"):
		_heart_icon.texture = load("res://assets/images/heart.jpg")

func _load_crucio_circle_texture() -> void:
	if ResourceLoader.exists("res://assets/images/crucio_circle.png"):
		_crucio_circle_rect.texture = load("res://assets/images/crucio_circle.png")
	elif ResourceLoader.exists("res://assets/images/crucio_circle.jpg"):
		_crucio_circle_rect.texture = load("res://assets/images/crucio_circle.jpg")

func play_crucio_circle_effect(caster_house_color: Color) -> void:
	if _crucio_circle_rect == null:
		return
	if _crucio_circle_rect.texture == null:
		_load_crucio_circle_texture()

	_crucio_circle_material.set_shader_parameter("house_color", caster_house_color)
	_crucio_circle_material.set_shader_parameter("fade_alpha", 0.0)
	_crucio_circle_rect.visible = true
	_crucio_circle_rect.rotation = 0.0
	_crucio_circle_spinning = true

	var tween = create_tween()
	tween.tween_method(func(v: float): _crucio_circle_material.set_shader_parameter("fade_alpha", v), 0.0, 0.82, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_interval(2.0)
	tween.tween_method(func(v: float): _crucio_circle_material.set_shader_parameter("fade_alpha", v), 0.82, 0.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(func():
		_crucio_circle_spinning = false
		_crucio_circle_rect.visible = false
	)

func _process(delta: float) -> void:
	if is_instance_valid(_hp_glass_bar) and _hp_glass_material != null:
		if absf(_displayed_hp_ratio - _target_hp_ratio) > 0.001:
			_displayed_hp_ratio = lerpf(_displayed_hp_ratio, _target_hp_ratio, minf(1.0, delta * 8.0))
			_hp_glass_material.set_shader_parameter("hp_ratio", _displayed_hp_ratio)
		if _hp_glass_bar.size.x > 10.0:
			_hp_glass_material.set_shader_parameter("bar_size", _hp_glass_bar.size)

	if is_instance_valid(_heart_icon) and _heart_icon.visible:
		var cycle = fmod(float(Time.get_ticks_msec()) * 0.001, 1.15)
		var beat = 0.0
		if cycle < 0.14:
			beat = sin((cycle / 0.14) * PI) * 0.16
		elif cycle >= 0.22 and cycle < 0.34:
			beat = sin(((cycle - 0.22) / 0.12) * PI) * 0.10
		var s = 1.0 + beat
		_heart_icon.scale = Vector2(s, s)

	if is_instance_valid(_cast_rune_icon) and _cast_rune_icon.visible:
		_cast_rune_icon.rotation += delta * 0.85

	if _crucio_circle_spinning and is_instance_valid(_crucio_circle_rect):
		_crucio_circle_rect.rotation += delta * 1.35

	if _shake_timer > 0.0:
		_shake_timer -= delta
		var progress = _shake_timer / 0.4
		var current_intensity = _shake_intensity * maxf(0.0, progress)
		position = _original_position + Vector2(
			(randf() * 2.0 - 1.0) * current_intensity,
			(randf() * 2.0 - 1.0) * current_intensity
		)
		if _shake_timer <= 0.0:
			position = _original_position

	if _protego_overlay.visible:
		var float_offset = sin(float(Time.get_ticks_msec()) * 0.004) * 5.0
		_protego_icon_label.position = Vector2(_protego_icon_label.position.x, float_offset)

func trigger_shake(intensity: float = 8.0, duration: float = 0.4) -> void:
	_original_position = position
	_shake_intensity = intensity
	_shake_timer = duration

func trigger_heavy_shake(intensity: float = 22.0, duration: float = 0.7) -> void:
	trigger_shake(intensity, duration)

func play_heal_effect() -> void:
	_portrait_image.material = _card_heal_material
	_heal_pollen_particles.emitting = true

	var tween = create_tween()
	tween.tween_method(func(v: float): _card_heal_material.set_shader_parameter("flash_amount", v), 1.0, 0.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func():
		if card_data != null and card_data.is_alive():
			_portrait_image.material = null
	)

func trigger_synergy_aura(aura_color: Color) -> void:
	_synergy_aura_style.border_color = aura_color
	_synergy_aura_panel.visible = true
	_synergy_aura_panel.modulate = Color(1, 1, 1, 1)

	var tween = create_tween()
	tween.tween_property(_synergy_aura_panel, "modulate:a", 0.0, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func(): _synergy_aura_panel.visible = false)

func bind_card(card: CardInstance) -> void:
	var is_new = (card_data == null or card_data.id != card.id)
	card_data = card
	if is_new:
		_displayed_hp_ratio = float(card.current_hp) / float(maxi(1, card.stats.max_hp))
		_target_hp_ratio = _displayed_hp_ratio
	update_visuals()

func _get_primary_spell_effect_mode(card: CardInstance) -> int:
	if not card.is_alive(): return 0
	if card.burn_duration > 0: return 1
	if card.leg_locked_duration > 0: return 2
	if card.bleed_duration > 0: return 4
	if card.is_crucio_cursed: return 13
	if card.flame_wall_duration > 0: return 5
	if card.rooted_duration > 0: return 3
	if card.is_stunned: return 12
	if card.dark_mark_duration > 0: return 7
	if card.mind_exposed_duration > 0: return 6
	if card.lumos_duration > 0: return 9
	if card.nox_duration > 0: return 10
	if card.shield_armor > 0: return 8
	if card.salvio_hexia_duration > 0: return 11
	return 0

func _get_active_aurora_color(card: CardInstance) -> Variant:
	if not card.is_alive(): return null
	if card.burn_duration > 0: return Color(1.0, 0.45, 0.08, 1.0)
	if card.leg_locked_duration > 0: return Color(0.42, 0.88, 1.0, 1.0)
	if card.bleed_duration > 0: return Color(0.95, 0.10, 0.22, 1.0)
	if card.is_crucio_cursed: return Color(0.75, 0.15, 1.0, 1.0)
	if card.dark_mark_duration > 0: return Color(0.18, 0.95, 0.30, 1.0)
	if card.has_protego_shield: return Color(0.32, 0.78, 1.0, 1.0)
	if card.flame_wall_duration > 0: return Color(1.0, 0.58, 0.12, 1.0)
	if card.is_disarmed: return Color(1.0, 0.20, 0.65, 1.0)
	if card.is_stunned: return Color(1.0, 0.25, 0.20, 1.0)
	if card.mind_exposed_duration > 0: return Color(0.85, 0.40, 1.0, 1.0)
	if card.rooted_duration > 0: return Color(0.75, 0.82, 0.95, 1.0)
	if card.shield_armor > 0: return Color(0.78, 0.72, 0.55, 1.0)
	if card.lumos_duration > 0: return Color(1.0, 0.95, 0.55, 1.0)
	if card.nox_duration > 0: return Color(0.42, 0.25, 0.75, 1.0)
	if card.salvio_hexia_duration > 0: return Color(0.30, 0.95, 0.58, 1.0)
	return null

func _update_effect_particles(card: CardInstance) -> void:
	if not card.is_alive():
		_effect_particles.emitting = false
		return

	if card.burn_duration > 0 or card.flame_wall_duration > 0:
		_effect_particles.position = Vector2(97, 205)
		_effect_particles.emission_rect_extents = Vector2(84, 14)
		_effect_particles.direction = Vector2.UP
		_effect_particles.spread = 28.0
		_effect_particles.gravity = Vector2(0, -65)
		_effect_particles.initial_velocity_min = 35.0
		_effect_particles.initial_velocity_max = 95.0
		_effect_particles.color = Color(1.0, 0.45, 0.06, 0.92) if card.burn_duration > 0 else Color(1.0, 0.72, 0.18, 0.90)
		_effect_particles.emitting = true
	elif card.leg_locked_duration > 0:
		_effect_particles.position = Vector2(97, 45)
		_effect_particles.emission_rect_extents = Vector2(84, 30)
		_effect_particles.direction = Vector2.DOWN
		_effect_particles.spread = 45.0
		_effect_particles.gravity = Vector2(0, 28)
		_effect_particles.initial_velocity_min = 15.0
		_effect_particles.initial_velocity_max = 45.0
		_effect_particles.color = Color(0.72, 0.95, 1.0, 0.90)
		_effect_particles.emitting = true
	elif card.bleed_duration > 0:
		_effect_particles.position = Vector2(97, 110)
		_effect_particles.emission_rect_extents = Vector2(68, 45)
		_effect_particles.direction = Vector2.DOWN
		_effect_particles.spread = 20.0
		_effect_particles.gravity = Vector2(0, 110)
		_effect_particles.initial_velocity_min = 10.0
		_effect_particles.initial_velocity_max = 35.0
		_effect_particles.color = Color(0.92, 0.06, 0.14, 0.95)
		_effect_particles.emitting = true
	elif card.is_crucio_cursed:
		_effect_particles.position = Vector2(97, 120)
		_effect_particles.emission_rect_extents = Vector2(75, 80)
		_effect_particles.direction = Vector2.UP
		_effect_particles.spread = 180.0
		_effect_particles.gravity = Vector2(0, -25)
		_effect_particles.initial_velocity_min = 20.0
		_effect_particles.initial_velocity_max = 55.0
		_effect_particles.color = Color(0.85, 0.20, 1.0, 0.88)
		_effect_particles.emitting = true
	elif card.dark_mark_duration > 0:
		_effect_particles.position = Vector2(97, 190)
		_effect_particles.emission_rect_extents = Vector2(80, 20)
		_effect_particles.direction = Vector2.UP
		_effect_particles.spread = 40.0
		_effect_particles.gravity = Vector2(0, -35)
		_effect_particles.initial_velocity_min = 20.0
		_effect_particles.initial_velocity_max = 55.0
		_effect_particles.color = Color(0.22, 0.98, 0.35, 0.85)
		_effect_particles.emitting = true
	elif card.lumos_duration > 0:
		_effect_particles.position = Vector2(97, 100)
		_effect_particles.emission_rect_extents = Vector2(78, 70)
		_effect_particles.direction = Vector2.UP
		_effect_particles.spread = 180.0
		_effect_particles.gravity = Vector2.ZERO
		_effect_particles.initial_velocity_min = 10.0
		_effect_particles.initial_velocity_max = 30.0
		_effect_particles.color = Color(1.0, 0.96, 0.60, 0.88)
		_effect_particles.emitting = true
	else:
		_effect_particles.emitting = false

func update_visuals() -> void:
	if card_data == null or _name_label == null or _card_style == null:
		return

	var border_color = Color(0.6, 0.6, 0.6)
	var house_badge = "Neutral"
	var animal_symbol = "✨"

	match card_data.house:
		GameEnums.House.GRYFFINDOR:
			border_color = Color(0.95, 0.25, 0.2)
			house_badge = "🦁 Gryffindor"
			animal_symbol = "🦁"
		GameEnums.House.SLYTHERIN:
			border_color = Color(0.25, 0.88, 0.45)
			house_badge = "🐍 Slytherin"
			animal_symbol = "🐍"
		GameEnums.House.RAVENCLAW:
			border_color = Color(0.28, 0.68, 1.0)
			house_badge = "🦅 Ravenclaw"
			animal_symbol = "🦅"
		GameEnums.House.HUFFLEPUFF:
			border_color = Color(1.0, 0.88, 0.25)
			house_badge = "🦡 Hufflepuff"
			animal_symbol = "🦡"

	var type_name = ""
	match card_data.type:
		GameEnums.CardType.SUPREME_WIZARD: type_name = "⭐ Supreme"
		GameEnums.CardType.HEALER: type_name = "💚 Healer"
		GameEnums.CardType.DUELIST: type_name = "🗡️ Duelist"
		GameEnums.CardType.DAMAGE_DEALER: type_name = "💥 Attacker"

	_house_type_label.text = "%s • %s" % [house_badge, type_name]
	_name_label.text = card_data.name

	var effect_mode = _get_primary_spell_effect_mode(card_data)
	if effect_mode > 0:
		_spell_effect_material.set_shader_parameter("effect_mode", effect_mode)
		_spell_effect_overlay.visible = true
	else:
		_spell_effect_overlay.visible = false
	_update_effect_particles(card_data)

	var aurora_col = _get_active_aurora_color(card_data)
	if aurora_col != null:
		_aurora_material.set_shader_parameter("aurora_color", aurora_col)
		_aurora_overlay.visible = true
	else:
		_aurora_overlay.visible = false

	var hp_percent = float(card_data.current_hp) / float(maxi(1, card_data.stats.max_hp))
	_target_hp_ratio = clampf(hp_percent, 0.0, 1.0)
	_hp_glass_material.set_shader_parameter("hp_ratio", _displayed_hp_ratio)

	if card_data.shield_armor > 0:
		_hp_label.text = "%d/%d (+%d ARMOR)" % [card_data.current_hp, card_data.stats.max_hp, card_data.shield_armor]
	else:
		_hp_label.text = "%d / %d" % [card_data.current_hp, card_data.stats.max_hp]

	var fill_color: Color
	if not card_data.is_alive():
		fill_color = Color(0.25, 0.25, 0.25)
	elif hp_percent > 0.75:
		fill_color = Color(0.08, 0.76, 0.26)
	elif hp_percent > 0.50:
		fill_color = Color(0.62, 0.84, 0.16)
	elif hp_percent > 0.25:
		fill_color = Color(0.95, 0.78, 0.12)
	else:
		fill_color = Color(0.92, 0.16, 0.16)
	_hp_glass_material.set_shader_parameter("fill_color", fill_color)

	_cast_bar.max_value = 8
	_cast_bar.value = mini(8, card_data.cast_potential)
	_cast_label.text = "Cast: %d / 8" % card_data.cast_potential

	_stats_label.text = "ATK: %d  HEAL: %.2f\nSKL: %d%%  ATT: +%d" % [
		card_data.stats.base_damage,
		card_data.stats.heal_potency,
		int(round(card_data.stats.dodge_chance * 100.0)),
		card_data.stats.cast_per_attack
	]

	var parts: Array[String] = []
	if card_data.has_protego_shield: parts.append("[PROTEGO]")
	if card_data.is_disarmed: parts.append("[DISARMED]")
	if card_data.is_stunned: parts.append("[STUNNED]")
	if card_data.is_crucio_cursed: parts.append("[CRUCIO]")
	if card_data.burn_duration > 0: parts.append("[BURN %d]" % card_data.burn_duration)
	if card_data.bleed_duration > 0: parts.append("[BLEED %d]" % card_data.bleed_duration)
	if card_data.rooted_duration > 0: parts.append("[CHAINED %d]" % card_data.rooted_duration)
	if card_data.leg_locked_duration > 0: parts.append("[FROZEN %d]" % card_data.leg_locked_duration)
	if card_data.flame_wall_duration > 0: parts.append("[FLAME WALL %d]" % card_data.flame_wall_duration)
	if card_data.mind_exposed_duration > 0: parts.append("[EXPOSED %d]" % card_data.mind_exposed_duration)
	if card_data.dark_mark_duration > 0: parts.append("[DARK MARK %d]" % card_data.dark_mark_duration)
	if card_data.shield_armor > 0: parts.append("[ARMOR %d]" % card_data.shield_armor)
	if card_data.lumos_duration > 0: parts.append("[LUMOS %d]" % card_data.lumos_duration)
	if card_data.nox_duration > 0: parts.append("[NOX %d]" % card_data.nox_duration)
	if card_data.salvio_hexia_duration > 0: parts.append("[WARD %d]" % card_data.salvio_hexia_duration)
	if card_data.has_acted_this_turn and card_data.is_alive(): parts.append("[ACTED]")
	if card_data.was_healed and card_data.is_alive(): parts.append("[HEALED]")
	if not card_data.is_alive(): parts.append("[DEFEATED]")
	_status_label.text = " ".join(parts)

	if card_data.has_protego_shield and card_data.is_alive():
		_protego_overlay.visible = true
		_protego_icon_label.text = animal_symbol
		_protego_title_label.text = "%s Protego" % GameEnums.house_name(card_data.house)
	else:
		_protego_overlay.visible = false

	var incapacitated = (card_data.is_disarmed or card_data.is_stunned) and card_data.is_alive()
	_expelliarmus_overlay.visible = incapacitated
	if incapacitated:
		_disarmed_badge_label.text = "DISARMED" if card_data.is_disarmed else "STUNNED"

	if card_data.image_path != "":
		if not _texture_cache.has(card_data.image_path):
			if ResourceLoader.exists(card_data.image_path):
				var tex = load(card_data.image_path) as Texture2D
				if tex != null:
					_texture_cache[card_data.image_path] = tex
		if _texture_cache.has(card_data.image_path):
			_portrait_image.texture = _texture_cache[card_data.image_path]

	if not card_data.is_alive():
		_portrait_image.material = _get_dead_material()
		_card_style.border_color = Color(0.35, 0.35, 0.35)
		_card_style.border_width_left = 2
		_card_style.border_width_right = 2
		_card_style.border_width_top = 2
		_card_style.border_width_bottom = 2
		_hp_label.text = "DEFEATED"
		_target_hp_ratio = 0.0
		_displayed_hp_ratio = 0.0
		_hp_glass_material.set_shader_parameter("hp_ratio", 0.0)
		modulate = Color(0.75, 0.75, 0.75, 0.85)
	else:
		if _portrait_image.material != _card_heal_material:
			_portrait_image.material = null

		if is_selected:
			_card_style.border_color = Color(1.0, 0.95, 0.3)
			_card_style.border_width_left = 4
			_card_style.border_width_right = 4
			_card_style.border_width_top = 4
			_card_style.border_width_bottom = 4
			modulate = Color(1.15, 1.15, 1.0, 1.0)
		elif is_targetable:
			_card_style.border_color = Color(1.0, 0.25, 0.25)
			_card_style.border_width_left = 4
			_card_style.border_width_right = 4
			_card_style.border_width_top = 4
			_card_style.border_width_bottom = 4
			modulate = Color(1.1, 1.0, 1.0, 1.0)
		else:
			_card_style.border_color = border_color
			_card_style.border_width_left = 3
			_card_style.border_width_right = 3
			_card_style.border_width_top = 3
			_card_style.border_width_bottom = 3
			modulate = Color.WHITE

	_update_overlay_visibility()

func set_face_down(face_down: bool) -> void:
	is_face_down = face_down
	if _card_back_overlay != null:
		_card_back_overlay.visible = face_down
	_update_overlay_visibility()

func flip_to_face_up(duration: float = 0.42, on_complete: Callable = Callable()) -> void:
	pivot_offset = size / 2.0
	var tween = create_tween()
	tween.tween_property(self, "scale:x", 0.0, duration * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func():
		set_face_down(false)
		modulate = Color(1.30, 1.25, 1.05, 1.0)
	)
	tween.set_parallel(true)
	tween.tween_property(self, "scale:x", 1.0, duration * 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate", Color.WHITE, duration * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(func():
		scale = Vector2.ONE
		if on_complete.is_valid():
			on_complete.call()
	)

func _update_overlay_visibility() -> void:
	if _info_overlay == null:
		return
	_info_overlay.visible = not is_face_down and (_is_hovered or is_selected)

func _on_mouse_entered() -> void:
	_is_hovered = true
	_update_overlay_visibility()

func _on_mouse_exited() -> void:
	_is_hovered = false
	_update_overlay_visibility()

func set_selected(selected: bool) -> void:
	is_selected = selected
	update_visuals()

func set_targetable(targetable: bool) -> void:
	is_targetable = targetable
	update_visuals()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		card_clicked.emit(self)
		accept_event()
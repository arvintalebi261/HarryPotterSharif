class_name SpellVfxOverlay
extends Control

enum SpellVisualShape {
	ORB = 0,
	LIGHTNING_BOLT = 1,
	FIREBALL = 2,
	CRESCENT_SLASH = 3,
	WATER_WAVE = 4,
	DARK_SKULL = 5,
	SHIELD_WAVE = 6,
	SUNBURST = 7,
	SHADOW_WISP = 8,
	CHAIN = 9,
	MIND_SPIRAL = 10,
	STONE_SHARD = 11
}

static var _soft_particle_texture: GradientTexture2D = null
static var _projectile_shader: Shader = null
static var _shockwave_shader: Shader = null

var _active_deal_root: Node = null

static func _get_projectile_shader() -> Shader:
	if _projectile_shader == null:
		_projectile_shader = Shader.new()
		_projectile_shader.code = """
shader_type canvas_item;
uniform vec4 spell_color : source_color = vec4(0.3, 0.8, 1.0, 1.0);
uniform int shape_type = 0;
uniform float time_offset = 0.0;

float sdCircle(vec2 p, float r) {
    return length(p) - r;
}

float sdSegment(vec2 p, vec2 a, vec2 b) {
    vec2 pa = p - a, ba = b - a;
    float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * h);
}

void fragment() {
    vec2 uv = (UV - 0.5) * 2.0;
    float t = TIME * 4.5 + time_offset;
    float d = 1.0;
    float glow = 0.0;
    float core = 0.0;

    if (shape_type == 0) {
        float r = length(uv);
        core = smoothstep(0.34, 0.08, r);
        float ring = smoothstep(0.08, 0.0, abs(r - 0.48 - 0.04 * sin(atan(uv.y, uv.x) * 5.0 + t)));
        glow = exp(-r * 3.2) * 0.85 + ring * 0.45;
    } else if (shape_type == 1) {
        float d1 = sdSegment(uv, vec2(-0.78, 0.06), vec2(-0.15, -0.16));
        float d2 = sdSegment(uv, vec2(-0.15, -0.16), vec2(0.18, 0.14));
        float d3 = sdSegment(uv, vec2(0.18, 0.14), vec2(0.82, 0.0));
        d = min(d1, min(d2, d3));
        core = smoothstep(0.13, 0.02, d);
        glow = exp(-d * 6.5) * 1.1;
    } else if (shape_type == 2) {
        vec2 p = uv;
        p.y += sin(p.x * 7.0 - t * 2.0) * 0.08 * smoothstep(0.2, -0.8, p.x);
        float head = sdCircle(p - vec2(0.25, 0.0), 0.28);
        float tail = sdSegment(p, vec2(-0.75, 0.0), vec2(0.25, 0.0)) - mix(0.04, 0.26, smoothstep(-0.75, 0.25, p.x));
        d = min(head, tail);
        core = smoothstep(0.05, -0.14, d);
        glow = exp(-max(0.0, d) * 5.0) * 0.95;
    } else if (shape_type == 3) {
        float c1 = sdCircle(uv - vec2(-0.08, 0.0), 0.62);
        float c2 = sdCircle(uv - vec2(-0.34, 0.0), 0.56);
        d = max(c1, -c2);
        core = smoothstep(0.04, -0.08, d);
        glow = exp(-max(0.0, d) * 8.0) * 0.95;
    } else if (shape_type == 4) {
        vec2 p = uv;
        float w1 = sdCircle(p - vec2(0.15, 0.0), 0.36);
        float w2 = sdCircle(p - vec2(-0.22, 0.22), 0.22);
        float w3 = sdCircle(p - vec2(-0.22, -0.22), 0.22);
        d = min(w1, min(w2, w3));
        float wave = sin(p.x * 8.0 - t) * 0.04;
        core = smoothstep(0.05 + wave, -0.12, d);
        glow = exp(-max(0.0, d) * 5.5) * 0.9;
    } else if (shape_type == 5) {
        float r = length(uv);
        float a = atan(uv.y, uv.x);
        float swirl = sin(a * 3.0 + r * 7.0 - t * 1.5);
        core = smoothstep(0.42, 0.12, r) * (0.65 + 0.35 * swirl);
        float eye1 = smoothstep(0.11, 0.04, length(uv - vec2(0.14, -0.14)));
        float eye2 = smoothstep(0.11, 0.04, length(uv - vec2(0.14, 0.14)));
        core = max(core, (eye1 + eye2) * 1.2);
        glow = exp(-r * 2.8) * (0.75 + 0.25 * swirl);
    } else if (shape_type == 6) {
        float r = length(uv);
        float arc = abs(r - 0.52);
        float front = smoothstep(-0.2, 0.35, uv.x);
        d = arc;
        core = smoothstep(0.10, 0.02, d) * front;
        glow = exp(-d * 6.0) * (0.35 + 0.75 * front);
    } else if (shape_type == 7) {
        float r = length(uv);
        float a = atan(uv.y, uv.x) + t * 0.35;
        float rays = 0.30 + 0.36 * pow(abs(cos(a * 4.0)), 3.0);
        d = r - rays;
        core = smoothstep(0.08, -0.15, d);
        glow = exp(-r * 2.6) * 1.05;
    } else if (shape_type == 8) {
        float r = length(uv);
        float ring = abs(r - 0.42);
        core = smoothstep(0.10, 0.02, ring);
        glow = exp(-ring * 5.0) * 0.9;
    } else if (shape_type == 9) {
        float r1 = abs(length(uv - vec2(-0.26, 0.0)) - 0.26);
        float r2 = abs(length(uv - vec2(0.26, 0.0)) - 0.26);
        d = min(r1, r2);
        core = smoothstep(0.09, 0.02, d);
        glow = exp(-d * 7.5) * 0.95;
    } else if (shape_type == 10) {
        float r = length(uv);
        float a = atan(uv.y, uv.x);
        float spiral = abs(sin(a * 2.0 + r * 9.0 - t * 1.8));
        float mask = smoothstep(0.75, 0.15, r);
        core = smoothstep(0.25, 0.02, spiral) * mask;
        glow = exp(-r * 2.8) * 0.85 + core * 0.4;
    } else {
        vec2 p = abs(uv);
        d = (p.x * 0.65 + p.y * 1.15) - 0.55;
        core = smoothstep(0.04, -0.12, d);
        glow = exp(-max(0.0, d) * 6.5) * 0.9;
    }

    vec3 col = mix(spell_color.rgb, vec3(1.0, 1.0, 1.0), clamp(core * 0.85, 0.0, 1.0));
    float alpha = clamp(glow + core, 0.0, 1.0) * spell_color.a;
    COLOR = vec4(col, alpha);
}
"""
	return _projectile_shader

static func _get_shockwave_shader() -> Shader:
	if _shockwave_shader == null:
		_shockwave_shader = Shader.new()
		_shockwave_shader.code = """
shader_type canvas_item;
uniform vec4 ring_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec2 uv = (UV - 0.5) * 2.0;
    float r = length(uv);
    float ring_radius = mix(0.15, 0.92, progress);
    float thickness = mix(0.16, 0.03, progress);
    float ring = smoothstep(thickness, 0.0, abs(r - ring_radius));
    float inner_glow = exp(-r * 3.5) * (1.0 - progress) * 0.55;
    float alpha = (ring + inner_glow) * (1.0 - progress) * ring_color.a;
    vec3 col = mix(ring_color.rgb, vec3(1.0), ring * 0.5);
    COLOR = vec4(col, clamp(alpha, 0.0, 1.0));
}
"""
	return _shockwave_shader

static func ensure_soft_particle_texture() -> Texture2D:
	if _soft_particle_texture != null:
		return _soft_particle_texture
	var grad = Gradient.new()
	grad.set_offset(0, 0.0)
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.add_point(0.35, Color(1, 1, 1, 0.75))
	grad.set_offset(grad.get_point_count() - 1, 1.0)
	grad.set_color(grad.get_point_count() - 1, Color(1, 1, 1, 0.0))

	_soft_particle_texture = GradientTexture2D.new()
	_soft_particle_texture.gradient = grad
	_soft_particle_texture.width = 32
	_soft_particle_texture.height = 32
	_soft_particle_texture.fill = GradientTexture2D.FILL_RADIAL
	_soft_particle_texture.fill_from = Vector2(0.5, 0.5)
	_soft_particle_texture.fill_to = Vector2(0.5, 0.0)
	return _soft_particle_texture

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_right = 1.0
	anchor_bottom = 1.0
	ensure_soft_particle_texture()

func launch_spell(start_pos: Vector2, target_pos: Vector2, spell_color: Color, is_dodged: bool, is_avada_kedavra: bool, on_impact: Callable, shape: int = SpellVisualShape.ORB) -> void:
	var bolt = Node2D.new()
	bolt.position = start_pos
	add_child(bolt)

	var dir = (target_pos - start_pos).normalized()
	var angle = dir.angle()

	var sz: float = 86.0 if is_avada_kedavra else 64.0
	var shape_rect = ColorRect.new()
	shape_rect.custom_minimum_size = Vector2(sz, sz)
	shape_rect.size = Vector2(sz, sz)
	shape_rect.position = Vector2(-sz / 2.0, -sz / 2.0)
	shape_rect.pivot_offset = Vector2(sz / 2.0, sz / 2.0)
	shape_rect.rotation = angle
	shape_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var mat = ShaderMaterial.new()
	mat.shader = _get_projectile_shader()
	mat.set_shader_parameter("spell_color", spell_color)
	mat.set_shader_parameter("shape_type", shape)
	mat.set_shader_parameter("time_offset", randf() * 6.28)
	shape_rect.material = mat
	bolt.add_child(shape_rect)

	var trail = CPUParticles2D.new()
	trail.texture = ensure_soft_particle_texture()
	trail.amount = 36 if is_avada_kedavra else 24
	trail.lifetime = 0.30
	trail.speed_scale = 1.4
	trail.direction = -dir
	trail.spread = 28.0
	trail.gravity = Vector2.ZERO
	trail.initial_velocity_min = 25.0
	trail.initial_velocity_max = 75.0
	trail.scale_amount_min = 0.25
	trail.scale_amount_max = 0.65 if is_avada_kedavra else 0.48
	trail.color = spell_color
	bolt.add_child(trail)

	var duration: float = 0.36 if is_avada_kedavra else 0.26
	var tween = create_tween()
	tween.set_parallel(false)

	if is_dodged:
		var past_target = target_pos + dir * 350.0
		tween.tween_property(bolt, "position", target_pos, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_callback(func():
			if on_impact.is_valid():
				on_impact.call()
			spawn_floating_text(target_pos, "DODGED! 💨", Color(1.0, 0.75, 0.2), 1.2, false)
		)
		tween.parallel().tween_property(bolt, "position", past_target, 0.22)
		tween.parallel().tween_property(bolt, "modulate:a", 0.0, 0.22)
		tween.tween_callback(bolt.queue_free)
	else:
		tween.tween_property(bolt, "position", target_pos, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_callback(func():
			bolt.queue_free()
			_spawn_impact_burst(target_pos, spell_color, is_avada_kedavra)
			if on_impact.is_valid():
				on_impact.call()
		)

func _spawn_impact_burst(pos: Vector2, color: Color, is_heavy: bool) -> void:
	var burst = Node2D.new()
	burst.position = pos
	add_child(burst)

	var ptex = ensure_soft_particle_texture()

	var sparks = CPUParticles2D.new()
	sparks.texture = ptex
	sparks.emitting = true
	sparks.one_shot = true
	sparks.explosiveness = 0.92
	sparks.amount = 52 if is_heavy else 32
	sparks.lifetime = 0.75 if is_heavy else 0.55
	sparks.direction = Vector2.UP
	sparks.spread = 180.0
	sparks.gravity = Vector2(0, 65)
	sparks.initial_velocity_min = 120.0 if is_heavy else 70.0
	sparks.initial_velocity_max = 280.0 if is_heavy else 180.0
	sparks.damping_min = 80.0
	sparks.damping_max = 140.0
	sparks.scale_amount_min = 0.20
	sparks.scale_amount_max = 0.75 if is_heavy else 0.55
	sparks.color = color
	burst.add_child(sparks)

	var inner_embers = CPUParticles2D.new()
	inner_embers.texture = ptex
	inner_embers.emitting = true
	inner_embers.one_shot = true
	inner_embers.explosiveness = 0.96
	inner_embers.amount = 24 if is_heavy else 14
	inner_embers.lifetime = 0.40
	inner_embers.spread = 180.0
	inner_embers.gravity = Vector2.ZERO
	inner_embers.initial_velocity_min = 40.0
	inner_embers.initial_velocity_max = 150.0 if is_heavy else 100.0
	inner_embers.scale_amount_min = 0.15
	inner_embers.scale_amount_max = 0.42
	inner_embers.color = Color(1.0, 1.0, 1.0, 0.92)
	burst.add_child(inner_embers)

	var ring_size: float = 190.0 if is_heavy else 130.0
	var shockwave = ColorRect.new()
	shockwave.custom_minimum_size = Vector2(ring_size, ring_size)
	shockwave.size = Vector2(ring_size, ring_size)
	shockwave.position = Vector2(-ring_size / 2.0, -ring_size / 2.0)
	shockwave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring_mat = ShaderMaterial.new()
	ring_mat.shader = _get_shockwave_shader()
	ring_mat.set_shader_parameter("ring_color", Color(0.1, 1.0, 0.45, 0.95) if is_heavy else color)
	ring_mat.set_shader_parameter("progress", 0.0)
	shockwave.material = ring_mat
	burst.add_child(shockwave)

	var dur: float = 0.48 if is_heavy else 0.35
	var tween = create_tween()
	tween.tween_method(func(v: float): ring_mat.set_shader_parameter("progress", v), 0.0, 1.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.45)
	tween.tween_callback(burst.queue_free)

func spawn_magical_sparkles(pos: Vector2, color: Color, amount: int = 22) -> void:
	var burst = Node2D.new()
	burst.position = pos
	add_child(burst)

	var sparkles = CPUParticles2D.new()
	sparkles.texture = ensure_soft_particle_texture()
	sparkles.emitting = true
	sparkles.one_shot = true
	sparkles.explosiveness = 0.85
	sparkles.amount = amount
	sparkles.lifetime = 0.70
	sparkles.spread = 180.0
	sparkles.gravity = Vector2(0, -35)
	sparkles.initial_velocity_min = 30.0
	sparkles.initial_velocity_max = 110.0
	sparkles.scale_amount_min = 0.15
	sparkles.scale_amount_max = 0.45
	sparkles.color = color
	burst.add_child(sparkles)

	var tween = create_tween()
	tween.tween_interval(0.85)
	tween.tween_callback(burst.queue_free)

func spawn_floating_text(pos: Vector2, text_str: String, color: Color, scale_val: float = 1.0, is_spell_name: bool = false) -> void:
	var label = Label.new()
	label.text = text_str
	label.position = pos + Vector2(-80, -30)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size = Vector2(160, 32)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.scale = Vector2.ONE * scale_val

	var font = GameFonts.get_spell_font() if is_spell_name else GameFonts.get_body_font()
	if font != null:
		label.add_theme_font_override("font", font)

	label.add_theme_font_size_override("font_size", 20 if is_spell_name else 16)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(label)

	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 45.0, 0.85).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.85).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(label.queue_free)

func _create_card_back_visual(card_size: Vector2, card_back_tex: Texture2D, with_shadow: bool = false) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = card_size
	panel.size = card_size
	panel.pivot_offset = card_size / 2.0
	panel.clip_contents = true
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.09, 0.06)
	style.border_color = Color(0.76, 0.58, 0.28)
	style.border_width_left = 3
	style.border_width_right = 3
	style.border_width_top = 3
	style.border_width_bottom = 3
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.content_margin_left = 3
	style.content_margin_right = 3
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	if with_shadow:
		style.shadow_color = Color(0, 0, 0, 0.65)
		style.shadow_size = 12
		style.shadow_offset = Vector2(4, 8)
	panel.add_theme_stylebox_override("panel", style)

	if card_back_tex != null:
		var tex_rect = TextureRect.new()
		tex_rect.texture = card_back_tex
		tex_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tex_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(tex_rect)

	return panel

func play_deck_deal_sequence(cards: Array, on_all_flipped: Callable = Callable()) -> void:
	if is_instance_valid(_active_deal_root):
		_active_deal_root.queue_free()

	if cards.size() == 0:
		if on_all_flipped.is_valid():
			on_all_flipped.call()
		return

	var deal_root = Control.new()
	deal_root.anchor_right = 1.0
	deal_root.anchor_bottom = 1.0
	deal_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(deal_root)
	_active_deal_root = deal_root

	var card_back_tex = GameFonts.load_card_back_texture()
	var card_size: Vector2 = cards[0].size if cards[0].size.x > 10.0 else Vector2(195, 260)
	var viewport_size = get_viewport_rect().size
	var deck_center_pos = viewport_size / 2.0 - card_size / 2.0

	for card in cards:
		card.set_face_down(true)
		card.modulate = Color(1, 1, 1, 0)

	var flying_layer = Control.new()
	flying_layer.anchor_right = 1.0
	flying_layer.anchor_bottom = 1.0
	flying_layer.z_index = 15
	flying_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deal_root.add_child(flying_layer)

	var deck_stack = Control.new()
	deck_stack.position = deck_center_pos
	deck_stack.size = card_size
	deck_stack.pivot_offset = card_size / 2.0
	deck_stack.z_index = 10
	deck_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deal_root.add_child(deck_stack)

	var stack_layers = 9
	for s in range(stack_layers):
		var layer = _create_card_back_visual(card_size, card_back_tex, s == 0)
		layer.position = Vector2(-s * 1.1, -s * 1.8)
		layer.rotation = 0.0
		deck_stack.add_child(layer)

	var top_of_deck_pos = deck_center_pos + Vector2(-(stack_layers - 1) * 1.1, -(stack_layers - 1) * 1.8)

	deck_stack.scale = Vector2(0.86, 0.86)
	deck_stack.modulate = Color(1, 1, 1, 0)
	var intro_tween = create_tween()
	intro_tween.set_parallel(true)
	intro_tween.tween_property(deck_stack, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	intro_tween.tween_property(deck_stack, "modulate:a", 1.0, 0.20)

	var total = cards.size()
	var start_delay = 0.26
	var deal_interval = 0.14
	var flight_duration = 0.40

	for i in range(total):
		var target_card = cards[i]
		var target_global_pos: Vector2 = target_card.global_position
		var delay = start_delay + float(i) * deal_interval

		var flying_card = _create_card_back_visual(card_size, card_back_tex, true)
		flying_card.position = top_of_deck_pos
		flying_card.rotation = 0.0
		flying_card.scale = Vector2.ONE
		flying_card.z_index = i
		flying_card.visible = false
		flying_layer.add_child(flying_card)

		var card_tween = create_tween()
		card_tween.tween_interval(delay)
		card_tween.tween_callback(func():
			if is_instance_valid(flying_card):
				flying_card.visible = true
		)
		card_tween.set_parallel(true)
		card_tween.tween_property(flying_card, "position", target_global_pos, flight_duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		card_tween.tween_property(flying_card, "rotation", 0.0, flight_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		card_tween.chain().tween_callback(func():
			if is_instance_valid(target_card):
				target_card.modulate = Color.WHITE
			if is_instance_valid(flying_card):
				flying_card.queue_free()
		)

	var all_landed_time = start_delay + float(total - 1) * deal_interval + flight_duration + 0.12
	var deck_exit_duration = 0.48

	var seq_tween = create_tween()
	seq_tween.tween_interval(all_landed_time)
	seq_tween.set_parallel(true)
	seq_tween.tween_property(deck_stack, "position:x", viewport_size.x + card_size.x + 100.0, deck_exit_duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	seq_tween.tween_property(deck_stack, "rotation", 0.12, deck_exit_duration)
	seq_tween.tween_property(deck_stack, "modulate:a", 0.0, deck_exit_duration * 0.92)

	seq_tween.chain().tween_callback(func():
		if is_instance_valid(deal_root):
			deal_root.queue_free()

		var state = {"remaining": cards.size()}
		for card in cards:
			if not is_instance_valid(card):
				state["remaining"] -= 1
				continue
			var card_center: Vector2 = card.global_position + card.size / 2.0
			spawn_magical_sparkles(card_center, Color(1.0, 0.88, 0.45, 0.9), 14)
			card.flip_to_face_up(0.42, func():
				state["remaining"] -= 1
				if state["remaining"] <= 0 and on_all_flipped.is_valid():
					on_all_flipped.call()
			)
	)

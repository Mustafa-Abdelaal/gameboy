
extends RefCounted
# Test sequences for f04_screen.gdshader, one per --fx name, frame f at 60 per second.

static func drive(m: ShaderMaterial, fx: String, f: int) -> void:
	m.set_shader_parameter("center", Vector2(0.62, 0.5))
	match fx:
		"blur":  # Star Rail basic: blur on at contact for 9 frames (Welt), radius 1, 8 taps
			m.set_shader_parameter("blur", 0.18 if f >= 10 and f < 19 else 0.0)
		"drain":  # colour drain wiping in from the hero over 12 frames, held, then back
			var k: float = clamp((f - 5) / 12.0, 0.0, 1.0)
			m.set_shader_parameter("drain", 1.0 if f >= 5 else 0.0)
			m.set_shader_parameter("drain_radius", lerp(1.2, 0.12, k))
		"dim":  # skill dim: to 0.3 in 0.2 s (12 frames), back in 0.5 s
			var down: float = clamp(f / 12.0, 0.0, 1.0)
			m.set_shader_parameter("dim", lerp(1.0, 0.3, down))
		"stack":  # contact frame 10: invert 1 frame, flash 2+2, blur 9 frames, drain held
			m.set_shader_parameter("drain", 1.0 if f >= 4 else 0.0)
			m.set_shader_parameter("drain_radius", 0.15)
			m.set_shader_parameter("invert", 1.0 if f == 10 else 0.0)
			var a := 0.0
			if f >= 11 and f < 13: a = 1.0
			elif f >= 13 and f < 15: a = 1.0 - (f - 12) / 3.0
			m.set_shader_parameter("flash", Color(1, 1, 1, a))
			m.set_shader_parameter("blur", 0.18 if f >= 10 and f < 19 else 0.0)
		"spam":  # what NOT to do: a full white flash of 2 frames on every hit, hits 10 frames apart
			m.set_shader_parameter("flash", Color(1, 1, 1, 1.0 if f % 10 < 2 else 0.0))
		"redhit":  # a red tint flash of 3 frames at 0.6 strength, twice, 12 frames apart
			m.set_shader_parameter("flash", Color(0.9, 0.05, 0.05, 0.95 if (f >= 10 and f < 13) or (f >= 22 and f < 25) else 0.0))

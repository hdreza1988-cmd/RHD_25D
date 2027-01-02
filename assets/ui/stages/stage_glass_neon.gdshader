shader_type canvas_item;
// شیدر Glassmorphism نئونی متحرک برای اسلایدر ۳بعدی استیج‌ها و مراحل در Godot 4

uniform vec4 neon_primary : source_color = vec4(0.180, 0.902, 0.651, 1.0);
uniform vec4 neon_secondary : source_color = vec4(0.976, 0.451, 0.086, 1.0);
uniform float sheen_speed : hint_range(0.1, 3.0) = 0.7;
uniform float sheen_strength : hint_range(0.0, 0.6) = 0.45;
uniform float rim_glow : hint_range(0.0, 1.0) = 0.55;
uniform float scanline_strength : hint_range(0.0, 0.25) = 0.06;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.02) {
		COLOR = tex;
	} else {
		vec2 p = UV - vec2(0.5);
		float dist = length(p) * 2.0;
		float angle = atan(p.y, p.x);

		float wave = 0.5 + 0.5 * sin(angle * 2.0 - TIME * sheen_speed * 2.4);
		vec3 neon = mix(neon_primary.rgb, neon_secondary.rgb, wave);
		float edge = smoothstep(0.56, 0.94, dist);

		float sweep_pos = fract(TIME * sheen_speed * 0.42) * 2.6 - 1.3;
		float diag = (p.x * 0.85 + p.y * 0.52) - sweep_pos;
		float beam = exp(-diag * diag * 26.0) * sheen_strength;

		float scan = sin(UV.y * 160.0) * 0.5 + 0.5;
		vec3 out_rgb = tex.rgb + neon * edge * rim_glow * 0.55 + vec3(beam) - vec3(scan * scanline_strength);
		COLOR = vec4(out_rgb, tex.a);
	}
}

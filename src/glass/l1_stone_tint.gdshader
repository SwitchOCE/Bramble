// The painted shop arch, its stone tinted in its card's tier colour by a soft-light blend
// (buy-screen-l1.md §9, S1 "stone tint"). Only where the texture is drawn: never the opening.
shader_type canvas_item;

uniform vec4 tint : source_color = vec4(0.5, 0.5, 0.5, 1.0);
// share of the soft-light result over the plain stone (0: untinted)
uniform float amount = 0.0;
// period (s), depth, phase (share of a period): the same slow breath as the arch's light
uniform vec3 motion = vec3(6.0, 0.0, 0.0);

vec3 soft_light(vec3 b, vec3 s) {
	vec3 d = mix(sqrt(b), ((16.0 * b - 12.0) * b + 4.0) * b, step(b, vec3(0.25)));
	vec3 dark = b - (1.0 - 2.0 * s) * b * (1.0 - b);
	vec3 light = b + (2.0 * s - 1.0) * (d - b);
	return mix(light, dark, step(s, vec3(0.5)));
}

void fragment() {
	// COLOR already contains the painted texture. Sampling it a second time
	// here crushed all the chisel marks and also squared the edge coverage.
	vec4 stone = COLOR;
	float breath = 1.0 + motion.y * sin(TAU * (TIME / max(motion.x, 0.01) + motion.z));
	float share = clamp(amount * breath, 0.0, 1.0);
	// The painted piece includes its own bevel. Edge light follows that actual
	// silhouette, including the stepped capitals and bases of the two shafts.
	vec2 inset = TEXTURE_PIXEL_SIZE * 4.0;
	float side = sign(0.5 - UV.x);
	float inside = 1.0 - texture(TEXTURE, UV + vec2(inset.x * side, inset.y)).a;
	float crown = 1.0 - texture(TEXTURE, UV - vec2(inset.x * side, inset.y)).a;
	float warmth = 1.0 - smoothstep(0.06, 0.40, UV.y);
	vec3 relief = stone.rgb * vec3(0.72, 0.76, 0.76);
	relief += stone.rgb * vec3(0.28, 0.16, 0.015) * warmth;
	relief += vec3(0.15, 0.12, 0.08) * crown;
	relief += (vec3(0.18, 0.14, 0.09) + tint.rgb * share) * inside;
	COLOR = vec4(mix(relief, soft_light(relief, tint.rgb), share), stone.a);
}

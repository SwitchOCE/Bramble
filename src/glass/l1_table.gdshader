// The shop and fight use the same timber. All distances are in 1920 x 1080 stage pixels.
shader_type canvas_item;
render_mode unshaded;

uniform vec2 table_size;
uniform vec2 extent;
uniform float rail;
uniform float lip = 20.0;
uniform sampler2D timber : source_color, filter_linear;
uniform sampler2D leather : source_color, filter_linear;
uniform sampler2D edge : source_color, filter_linear;

float line_at(float d, float width) {
	return 1.0 - smoothstep(width - 0.8, width + 0.8, abs(d));
}

// A shallow, oblique projection of the leaded side lights. The panes lose definition
// as their light travels across the varnish. The centre stays warm.
vec3 window_light(vec2 p, float side) {
	float travel = side / 485.0;
	float y = p.y - side * 0.38;
	vec2 q = vec2(side / 165.0, y / 88.0);
	vec2 panes = abs(fract(vec2(q.x + q.y, q.x - q.y)) - 0.5);
	float lattice = 1.0 - smoothstep(0.22 - travel * 0.2, 0.52, max(panes.x, panes.y));
	float light = 0.55 + 0.45 * cos(y * 0.019 + 0.5);
	float fade = smoothstep(0.0, 106.0, side) * (1.0 - smoothstep(0.16, 1.0, travel));
	vec3 tint = p.x < table_size.x * 0.5 ? vec3(0.055, 0.097, 0.152) : vec3(0.091, 0.113, 0.061);
	return tint * fade * (0.35 + 0.65 * light) * (0.44 + 0.62 * lattice);
}

vec3 oak(vec2 p, vec2 margin) {
	// Each painted board occupies a quarter of the source. Cut the planks to length
	// individually. Keep the end boards vertical and mitre the perimeter.
	float border = min(min(margin.x, margin.y), (margin.x + margin.y - 71.0) * 0.7071);
	vec2 cut = border < 20.0 && margin.x < margin.y ? p.yx : p;
	float course = cut.y / 135.0 + 0.16;
	float board = floor(course);
	float across = fract(course);
	float x = cut.x / 1710.0 + 0.13 * fract(board * 0.62);
	float y = (mod(board, 4.0) + 0.025 + 0.95 * across) * 0.25;
	vec3 paint = texture(timber, vec2(x, y)).rgb;
	float fibre = texture(timber, vec2(0.93 - x * 0.85, y + (paint.r - 0.21) * 0.016)).r;
	vec3 wood = paint * vec3(1.19, 1.17, 1.11) + vec3(0.023, 0.011, 0.007);
	wood += (fibre - 0.21) * vec3(0.78, 0.59, 0.42);
	float joint = min(across, 1.0 - across) * 135.0;
	wood *= 0.49 + 0.51 * smoothstep(0.0, 1.8, joint);
	wood += vec3(0.052, 0.036, 0.023) * line_at(across * 135.0 - 2.1, 0.75);

	// Dark crossband, maple stringing and a thin brass wire with a burnished edge.
	float wire = border - 18.0;
	float glint = 0.5 + 0.5 * cos(p.x * 0.017 + p.y * 0.009);
	wood *= 1.0 - 0.62 * line_at(wire, 5.3);
	wood += line_at(wire, 1.55) * vec3(0.48, 0.32, 0.15) * (0.72 + 0.37 * glint);
	wood += line_at(wire + 0.9, 0.65) * vec3(0.20, 0.16, 0.09);
	wood += line_at(wire - 6.0, 0.75) * vec3(0.20, 0.13, 0.07);

	vec2 from_centre = p / table_size - vec2(0.5, 0.46);
	wood *= 1.13 - 1.35 * dot(from_centre, from_centre);
	wood += window_light(p, margin.x) * (0.48 + 2.6 * fibre);
	if (rail > 0.0 && p.y < rail) {
		wood = wood * vec3(0.82, 0.91, 1.01) + vec3(0.003, 0.015, 0.039);
	}
	wood *= 0.45 + 0.55 * smoothstep(0.0, 48.0, margin.x);
	wood *= 0.34 + 0.66 * smoothstep(0.0, 47.0, margin.y);
	return wood;
}

vec3 moulding(vec2 p, float side) {
	float t = p.y / lip;
	vec3 face = texture(edge, vec2(fract(p.x / 228.0), t)).rgb;
	face *= vec3(1.03, 1.09, 1.17) * (1.0 - 0.52 * t);
	face += vec3(0.39, 0.27, 0.12) * line_at(p.y - 2.0, 1.05);
	face += vec3(0.19, 0.11, 0.06) * line_at(t * 23.0 - 16.0, 0.82);
	face *= 0.48 + 0.52 * smoothstep(0.0, 108.0, side);
	return face;
}

vec3 hand_rest(vec2 p, float side) {
	vec2 uv = p / vec2(extent.x, extent.y - table_size.y - lip);
	vec3 hide = texture(leather, uv).rgb;
	// Oxblood leather, rubbed smooth below the lip and recessed around its seam.
	float sheen = 1.0 - smoothstep(0.0, 0.62, abs(uv.y - 0.36));
	hide *= vec3(0.86, 0.94, 1.12) * (0.7 + 0.53 * sheen);
	hide += vec3(0.083, 0.068, 0.052) * sheen * sheen;
	// Leave a plain patch of leather under the painted hand count.
	float seam = max(smoothstep(142.0, 190.0, extent.x - p.x), smoothstep(52.0, 82.0, p.y));
	float crease = min(side, p.y) - 21.0;
	hide *= 1.0 - 0.52 * seam * line_at(crease, 3.1);
	hide += seam * line_at(crease - 4.3, 0.8) * vec3(0.08, 0.044, 0.021);
	float stitch = line_at(mod(max(side, p.y), 12.0) - 6.0, 3.6);
	hide += seam * line_at(crease, 0.9) * stitch * vec3(0.32, 0.19, 0.103);
	hide *= 0.32 + 0.68 * smoothstep(0.0, 43.0, p.y);
	hide *= 0.47 + 0.53 * smoothstep(0.0, 154.0, side);
	return hide;
}

void fragment() {
	vec2 p = UV * extent;
	vec2 margin = min(p, table_size - p);
	vec3 colour;
	if (rail > 0.0) {
		margin.y -= lip;
		if (margin.y < 0.0) {
			colour = moulding(vec2(p.x, -margin.y), margin.x);
		} else {
			colour = oak(p, margin);
		}
	} else if (p.y < table_size.y) {
		colour = oak(p, margin);
	} else if (p.y < table_size.y + lip) {
		colour = moulding(p - vec2(0.0, table_size.y), margin.x);
	} else {
		colour = hand_rest(p - vec2(0.0, table_size.y + lip), margin.x);
	}
	COLOR = vec4(colour, 1.0) * COLOR;
}

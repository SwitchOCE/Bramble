// The clipped art, lead and solid glass edge of an L1 unit card or hand spell.
shader_type canvas_item;

uniform vec2 face_size;
uniform float face_scale;
uniform vec2 slopes;
uniform bool circle;
uniform bool numbered;
uniform bool gilded;
uniform sampler2D pane : source_color, filter_linear_mipmap, repeat_disable;
uniform float lead_width;
uniform vec2 lead_direction;
uniform sampler2D lead_ramp : source_color, filter_linear, repeat_disable;
uniform bool has_art;
// Shop trial only. At zero keep the original glass, including in fights and previews.
uniform float quiet_glass : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D art : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 crop;
uniform vec2 bevel_stops;
uniform vec2 bevel_alpha;
uniform vec4 edge_top : source_color;
uniform vec4 edge_bottom : source_color;
uniform vec4 edge_line : source_color;
uniform vec2 edge_offsets;
// A golden card's glint along its gilt (buy-screen-l1.md §9, G3): period (s), sweep (s), width (a
// share of the way round), phase (a share of the period). The colour's alpha is its strength; 0
// draws none. Only the lead takes it, never the art.
uniform vec4 glint = vec4(5.0, 1.4, 0.05, 0.0);
uniform vec4 glint_colour : source_color = vec4(0.0);

varying vec2 local;
varying vec4 tint;

void vertex() {
	local = VERTEX / face_scale;
	tint = COLOR;
}

// Signed distance to the closest side's line inside the hexagon, or to the circle.
float outline(vec2 at) {
	vec2 half_size = face_size * 0.5;
	vec2 p = abs(at - half_size);
	if (circle) {
		return length(p) - half_size.x;
	}
	return max(p.x - half_size.x, dot(vec2(p.x, p.y - half_size.y), slopes));
}

float coverage(float d, float half_pixel) {
	return 1.0 - smoothstep(-half_pixel, half_pixel, d);
}

// All cuts below are in the same 130 by 220 design space as the stat positions.
// The tall paintings fit a central light flanked by narrow, quiet panes. Keeping the
// original scene together leaves the hands and feet visible above the numbers.
const vec2 PAINTING = vec2(100.0, 166.0);
const vec3 INK = vec3(0.072, 0.055, 0.082);
const vec3 BRASS = vec3(0.94, 0.77, 0.48);

vec3 rose_window(vec2 p, vec3 picture, float aa) {
	float x = abs(p.x);
	float join_x = x - PAINTING.x * 0.5;
	float cut = p.y - (163.0 - x * 0.319);
	vec3 grain = texture(pane, vec2(x / 64.0, p.y / 214.0)).rgb;

	// A pair of smoky blue-green lights on the shoulders. Their central facet catches
	// a little light as it returns into the lead at either end.
	float facet = abs(p.y - 91.0) + join_x * 2.4;
	vec3 side = mix(vec3(0.11, 0.19, 0.22), vec3(0.22, 0.36, 0.37), coverage(facet - 49.0, aa));
	side *= 0.68 + grain * 0.6;
	side = mix(side, INK, coverage(abs(facet - 49.0) - 1.0, aa));
	side = mix(side, BRASS, 0.52 * coverage(abs(join_x - 2.0) - 0.65, aa));
	vec3 glass = mix(side, picture, coverage(join_x, aa));
	glass = mix(glass, INK, coverage(abs(join_x) - 1.6, aa));

	// Copper for Attack, ruby for Health. Shared overlaid lead meets in a lozenge.
	float right = step(0.0, p.x);
	vec3 lit = mix(vec3(0.72, 0.39, 0.14), vec3(0.79, 0.20, 0.28), right);
	vec3 base = mix(vec3(0.21, 0.095, 0.07), vec3(0.19, 0.048, 0.108), right);
	vec3 colour = mix(lit, base, smoothstep(0.0, 60.0, cut));
	colour *= 0.89 + grain * 0.2;
	colour += vec3(0.09, 0.06, 0.044) * coverage(cut + x * 0.17 - 12.0, aa);
	colour *= 1.0 - 0.24 * coverage(207.0 - x * 0.48 - p.y, aa);
	float lead_cut = min(cut, x);
	colour = mix(colour, BRASS, 0.68 * coverage(abs(lead_cut - 2.85) - 0.8, aa));
	colour = mix(colour, INK, coverage(lead_cut - 1.9, aa));
	glass = mix(glass, colour, coverage(-cut - 1.9, aa));

	float gem = x * 1.45 + abs(p.y - 191.0);
	glass = mix(glass, INK, coverage(gem - 9.0, aa));
	glass = mix(glass, BRASS, coverage(gem - 6.5, aa));
	vec3 amber = mix(vec3(0.71, 0.30, 0.065), vec3(1.0, 0.78, 0.35), step(p.y, 191.0));
	return mix(glass, amber, coverage(gem - 4.0, aa));
}

void fragment() {
	float half_pixel = max(length(vec2(dFdx(local.x), dFdy(local.x))) * 0.5, 0.001);
	float d = outline(local);
	float face = coverage(d, half_pixel);
	float window = coverage(d + lead_width, half_pixel);
	float axis = dot(abs(lead_direction), face_size);
	float t = 0.5 + dot(local - face_size * 0.5, lead_direction) / axis;
	vec3 lead = texture(lead_ramp, vec2(t, 0.5)).rgb;
	if (numbered) {
		// Light on the raised leading, with a dark line on either edge.
		if (!gilded) {
			float shine = abs(2.0 * t - 1.0);
			lead = mix(vec3(0.34, 0.29, 0.29), vec3(0.90, 0.84, 0.71), shine);
		}
		lead = mix(INK, lead, coverage(abs(d + 2.6) - 1.44, half_pixel));
	}
	if (glint_colour.a > 0.0) {
		// the way round the outline, clockwise on screen from the bottom point
		vec2 c = (local - face_size * 0.5) / (face_size * 0.5);
		float way = fract((atan(c.y, c.x) - PI * 0.5) / TAU);
		float head = mod(TIME / glint.x + glint.w, 1.0) * glint.x / glint.y;
		float behind = head - way;
		float band = behind >= 0.0 ? exp(-pow(behind / glint.z, 2.0)) : exp(-pow(behind / (glint.z * 0.4), 2.0));
		band *= step(head, 1.3);
		lead += glint_colour.rgb * glint_colour.a * band;
	}
	vec3 glass = vec3(14.0, 18.0, 17.0) / 255.0;
	vec2 at = local / face_size;
	vec2 p = vec2(local.x - face_size.x * 0.5, local.y);
	if (window > 0.0 && has_art) {
		vec2 art_at = circle ? (local - lead_width) / (face_size - 2.0 * lead_width) : at;
		if (numbered) {
			art_at = p / PAINTING + vec2(0.5, 0.0);
		}
		vec4 picture = texture(art, crop.xy + art_at * crop.zw);
		if (quiet_glass > 0.0) {
			// Keep the light around the figure. Let the outer panes recede into the lead.
			vec2 offset = (at - vec2(0.5, 0.39)) * vec2(1.65, 1.45);
			float rim = smoothstep(0.19, 0.88, length(offset));
			float light = dot(picture.rgb, vec3(0.213, 0.715, 0.072));
			vec3 dim = mix(picture.rgb, light * vec3(0.93, 1.0, 1.04), 0.19 + 0.37 * rim);
			dim *= 0.92 - rim * 0.42;
			picture.rgb = mix(picture.rgb, dim, quiet_glass);
		}
		glass = mix(glass, picture.rgb, picture.a);
	}
	if (!circle) {
		float shade = bevel_alpha.x * (1.0 - clamp(at.y / bevel_stops.x, 0.0, 1.0));
		float shine = bevel_alpha.y * clamp((at.y - bevel_stops.y) / (1.0 - bevel_stops.y), 0.0, 1.0);
		glass = mix(glass * (1.0 - shade), vec3(1.0, 240.0 / 255.0, 210.0 / 255.0), shine);
	}
	if (numbered) {
		glass = rose_window(p, glass, half_pixel);
	}
	vec3 front = mix(lead, glass, window);
	float edge = coverage(outline(local - vec2(0.0, edge_offsets.x)), half_pixel);
	float line = coverage(outline(local - vec2(0.0, edge_offsets.y)), half_pixel);
	float edge_y = clamp((local.y - edge_offsets.x) / face_size.y, 0.0, 1.0);
	vec3 slab = mix(mix(edge_top.rgb, edge_bottom.rgb, edge_y), edge_line.rgb, line * edge_line.a);
	float behind = edge * (1.0 - face);
	float alpha = face + behind;
	vec3 surface = (front * face + slab * behind) / max(alpha, 0.001);
	// Limit the glint to the display range before multiplying by the card's tint.
	COLOR = tint * vec4(min(surface, vec3(1.0)), alpha);
}

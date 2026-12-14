// The pointed head and quarries are the painted L1 pieces. Model the thickness of
// each cut, the backlight beyond it and the shadows of the ironwork in stage pixels.
shader_type canvas_item;

uniform sampler2D head : source_color, filter_linear;
uniform sampler2D quarry : source_color, filter_linear;
uniform sampler2D pier : source_color, filter_linear, repeat_enable;
uniform vec2 stage_size;
uniform float head_h;
uniform float tile_h;
uniform float strip;
uniform float bar;
uniform bool moss;

float ridge(float d, float radius) {
	return 1.0 - smoothstep(radius - 0.8, radius + 0.8, abs(d));
}

vec3 stained_glass(vec2 p, vec2 tile_uv, vec3 paint, float wear) {
	// Four diamonds across each painted tile, five down. Its two diagonal
	// coordinates give the distances to the cames and the slope of each facet.
	vec2 grid = tile_uv * vec2(4.0, 5.0);
	vec2 cut = fract(vec2(grid.x + grid.y, grid.y - grid.x));
	vec2 delta = (fract(cut + 0.5) - 0.5) * 47.0;
	float lead = min(abs(delta.x), abs(delta.y));
	float bevel = ridge(lead - 2.45, 0.95) * (0.48 + 0.52 * step(min(cut.x, cut.y), 0.1));
	float y = p.y / stage_size.y;
	float ray = (moss ? p.x : stage_size.x - p.x) / stage_size.x;
	float light = 1.0 - smoothstep(0.02, 0.82, abs(y - 0.36));
	float diagonal = 1.0 - smoothstep(0.0, 0.22, abs(y + ray * 0.28 - 0.47));
	float face = 0.74 + light * 0.23 + diagonal * 0.14 + (cut.x + cut.y - 1.0) * 0.19;
	face *= 0.65 + 0.35 * smoothstep(0.0, 6.5, lead);
	// Keep the dark paint in the solder lines. Pick up a little reflected
	// sky in the moss glass so its paler panes have a celadon tint.
	vec3 filter_colour = moss ? vec3(0.55, 0.76, 0.85) : vec3(0.45, 0.62, 0.69);
	vec3 sky = moss ? vec3(0.45, 0.94, 0.72) : vec3(0.37, 0.74, 1.0);
	vec3 glass = paint * filter_colour * face;
	glass += sky * (bevel * 0.11 + wear * 0.022) * light;
	vec3 solder = vec3(0.042, 0.054, 0.062) + vec3(0.085, 0.084, 0.071) * ridge(lead - 0.8, 0.4);
	return mix(glass, solder, ridge(lead, 1.25));
}

void fragment() {
	vec2 p = UV * stage_size;
	float side = min(p.x, stage_size.x - p.x);
	vec2 tile_uv = vec2(UV.x, fract((p.y - head_h) / tile_h));
	vec2 head_uv = vec2(UV.x, p.y / head_h);
	vec4 top = texture(head, head_uv);
	vec3 paint = texture(quarry, tile_uv).rgb;
	float coverage = 1.0;
	if (p.y < head_h) {
		paint = top.rgb;
		coverage = top.a;
		// The first intersection in the painted head is 10% below its apex.
		tile_uv.y = (head_uv.y - 0.10) * head_h / tile_h;
	}
	vec3 stone = texture(pier, vec2(UV.x, p.y / (2.0 * stage_size.x))).rgb;
	float wear = texture(pier, p / vec2(118.0, 236.0) + vec2(0.12, 0.37)).g;
	wear = clamp((wear - 0.14) * 9.0, -0.65, 0.65);
	vec3 glass = stained_glass(p, tile_uv, paint, wear);
	glass *= 0.40 + 0.60 * smoothstep(strip - 2.0, strip + 28.0, side);
	// Aged brass catches a thin vertical reflection on the stone jamb.
	vec3 brass = vec3(0.63, 0.46, 0.26) * (0.85 + wear);
	vec3 jamb = stone * vec3(1.17, 1.22, 1.22);
	jamb += brass * (ridge(side - 3.2, 0.95) * 0.86 + ridge(side - strip + 2.0, 0.7) * 0.38);
	jamb *= 1.0 - 0.72 * ridge(side - strip + 0.5, 1.4);
	vec3 result = mix(jamb, glass, coverage * smoothstep(strip - 0.8, strip + 0.8, side));
	// Rolled transoms cover the tile joints. Shadow on the glass, small bronze
	// collars at the jambs and a narrow glint across the top of each bar.
	float joint = mod(p.y - head_h + tile_h * 0.5, tile_h) - tile_h * 0.5;
	joint = p.y < head_h * 0.5 ? -head_h : joint;
	result *= 1.0 - 0.62 * ridge(joint - 4.0, bar * 0.5 + 1.5);
	float collar = ridge(side - strip + 0.5, 8.0);
	float half_bar = bar * 0.5 + collar * 3.0;
	float crest = ridge(joint + half_bar - 2.1, 0.8);
	vec3 lead = mix(vec3(0.065, 0.072, 0.085), vec3(0.21, 0.24, 0.25), ridge(joint + 1.5, 2.2));
	lead += brass * (crest * 0.60 + collar * 0.27);
	result = mix(result, lead, ridge(joint, half_bar));
	vec2 pin = vec2(side - strip + 1.5, joint);
	result = mix(result, vec3(0.06), ridge(length(pin), 4.0));
	result = mix(result, brass * (0.96 - pin.y * 0.20), ridge(length(pin), 2.8));
	COLOR = vec4(result, 1.0) * COLOR;
}

shader_type canvas_item;
render_mode unshaded;

uniform vec2 map_size;
uniform vec2 origin;
uniform vec2 camp;
uniform vec2 hunter;
uniform float night;
uniform float wind;

varying vec2 position_ws;

void vertex() {
	position_ws = VERTEX + origin;
}

// 光带和路径只用固定的色阶，草地纹理保持世界坐标对齐。
float band(float x, float steps) {
	return floor(x * steps + .5) / steps;
}

void fragment() {
	vec2 p = floor(position_ws * .5) * 2. + 1.;
	vec2 delta = p - camp;
	vec2 uv = p / 460.;
	vec2 tile = 1. - abs(mod(uv, vec2(2.)) - 1.);
	vec3 base = texture(TEXTURE, tile).rgb;
	vec2 coarse = floor(p / 6.) * 6.;
	float patch = texture(TEXTURE, fract(coarse / 840.0)).g - .40;
	float grit = floor(base.g * 12. + .4) / 12.;
	float stripe = abs(delta.x + 30. * sin(coarse.y * .012) + patch * 110.);
	float trail = (1. - smoothstep(32., 87., stripe)) * smoothstep(34., 151., delta.y);
	float edge = max(abs(delta.x), abs(delta.y + 9.)) + 132. * patch;
	float yard = 1. - smoothstep(143., 197., edge);
	float dust = band(max(trail * .86, yard), 4.);
	vec3 moss = base * vec3(.85,.84,1.) + vec3(.0,.032,.04);
	vec3 clay = vec3(.94, .65, .42) * grit + vec3(.086,.042,.018);
	vec3 ground = mix(moss, clay, dust);
	float campfire = 1. - smoothstep(15., 273., length(delta - vec2(0.,42.)));
	float torch = 1. - smoothstep(25., 186., length(p - hunter));
	float cloud = sin(coarse.x * .014 + sin(coarse.y * .018) + wind * .65);
	float light = band(.065 * cloud + patch * .24, 16.);
	vec3 cold = mix(vec3(1.), vec3(.48,.64,.95), night);
	vec3 warm = vec3(.4,.22,.055) * band(campfire + torch * .76, 6.) * (.53 + .88 * night);
	vec2 border = min(p, map_size - p);
	float wall = band(smoothstep(-32., 57., min(border.x, border.y)), 5.);
	vec3 surface = mix(vec3(.042,.082,.125), ground * (cold + warm + light), wall);
	COLOR = vec4(floor(surface * 32. + .5) / 32., 1.);
}

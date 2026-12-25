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

void fragment() {
	vec2 p = position_ws;
	vec2 q = p - camp;
	vec2 uv = p / 525.0;
	vec2 tile = 1.0 - abs(mod(uv, vec2(2.0)) - 1.0);
	vec3 base = texture(TEXTURE, tile).rgb;
	float noise = texture(TEXTURE, fract(p / 1103.0)).g - .35;
	float light = 0.06 * sin(p.x * .014 + sin(p.y * .02) + wind) + noise * .16;
	float trail = abs(q.x + 27.0 * sin(q.y * .012) + noise * 74.0);
	float path = 1.0 - smoothstep(26.0, 94.0, trail);
	path *= smoothstep(0.0, 170.0, q.y);
	float village = 1.0 - smoothstep(135.0, 205.0, max(abs(q.x),abs(q.y + 8.0)) + 110.0 * noise);
	float luminance = dot(base, vec3(.3, .6, .1));
	vec3 moss = mix(base, vec3(luminance), 0.26) * vec3(.76, .93, .84) + vec3(-.01,.038,.07);
	vec3 soil = vec3(1.23,.94,.64) * (luminance + .10);
	vec3 earth = mix(moss, soil, max(path * .57, village * .85));
	float fire = 1.0 - smoothstep(0.0, 260.0, length(q - vec2(0.0,42.0)));
	float torch = 1.0 - smoothstep(0.0, 216.0, length(p - hunter));
	vec3 cool = mix(vec3(1.0), vec3(.50, .67, .87), night);
	vec3 warm = vec3(.38,.19,.04) * (fire + .7 * torch) * (.4 + .75 * night);
	vec2 edge = min(p, map_size - p);
	float limit = smoothstep(-42.0, 45.0, min(edge.x, edge.y));
	COLOR = vec4(mix(vec3(.035,.071,.067), earth * (cool + warm + light), limit), 1.0);
}

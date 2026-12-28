shader_type canvas_item; // POST PROCESSING SHADER
uniform sampler2D screen_tex : hint_screen_texture;
uniform bool flip_x = false; // Adds the ability to render the camera x scale negative

group_uniforms LUT;
uniform bool lut_enabled = false;
uniform sampler3D lut_texture_1; 
uniform sampler3D lut_texture_2; 
uniform float lut_strength : hint_range(0.0, 1.0) = 0.0;
uniform float blend = 0.0;

group_uniforms Grain;
uniform bool grain_enabled = true;
uniform sampler2D grain_texture;
uniform float strength : hint_range(0.0, 1.0) = 0.11;
uniform float speed = 1.0;
uniform float realtime = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	if (flip_x) {uv.x = 1.0 - uv.x;}
	vec3 col = texture(screen_tex, uv).rgb;

	if (lut_enabled) {
		vec3 original_col = col;
		vec3 col_default = texture(lut_texture_1, col).rgb;
		vec3 col_dest = texture(lut_texture_2, col).rgb;
		col = mix(col_default, col_dest, blend);
		col = mix(original_col, col, lut_strength);
		}

	if (grain_enabled) {
		vec2 grain_uv = fract(uv * 2.0 + vec2(fract(sin(realtime * speed) * 43758.5453)));
		float grain = texture(grain_texture, grain_uv).r - 0.5;
		col += grain * strength;
		}

	COLOR = vec4(col, 1.0);
}

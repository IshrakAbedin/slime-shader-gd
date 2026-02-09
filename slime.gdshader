shader_type spatial;

render_mode depth_draw_always, cull_back; 

group_uniforms Transparency_and_Transmission;
// Uncomment the alpha (uniform and final ouput) and comment out the SSS related settings for see-through
// uniform float alpha : hint_range(0.0, 1.0) = 0.85;
uniform float transmission_amount : hint_range(0.0, 1.0) = 0.9; 
uniform float transmission_roughness : hint_range(0.0, 1.0) = 0.05;
uniform float edge_density : hint_range(0.0, 1.0) = 0.76;

group_uniforms Subsurface_Scattering;
uniform float sss_strength : hint_range(0.0, 1.0) = 0.7;
uniform float sss_depth : hint_range(0.0, 10.0) = 2.0; 

group_uniforms Fresnel_and_Rim;
uniform float fresnel_power : hint_range(0.1, 5.0) = 1.25;
uniform float fresnel_boost : hint_range(0.0, 20.0) = 1.75;
uniform float rim_power : hint_range(0.1, 15.0) = 7.5;
uniform float rim_boost : hint_range(0.0, 20.0) = 1.35;
uniform vec3 rim_color : source_color = vec3(0.85, 1.0, 0.9);

group_uniforms Textures_and_Colors;
uniform vec3 color_edge : source_color = vec3(0.0, 0.42, 0.24);
uniform vec3 color_core : source_color = vec3(0.00, 0.83, 0.25);
uniform float color_boost : hint_range(0.0, 10.0, 0.1) = 1.0;
uniform sampler2D main_texture : source_color;
uniform vec2 main_texture_scale = vec2(2.4, 2.3);
uniform vec2 main_texture_panning_speed = vec2(0.05, -0.08);
uniform float main_texture_displacement_amount : hint_range(0.0, 100.0, 0.1) = 0.8;
uniform float main_texture_phase : hint_range(0.0, 2.0 * PI) = 0.345;

uniform sampler2D sub_texture : source_color;
uniform vec2 sub_texture_scale = vec2(2.0, 2.0);
uniform vec2 sub_texture_panning_speed = vec2(-0.05, -0.08);
uniform float sub_texture_displacement_amount : hint_range(0.0, 100.0, 0.1) = 1.0;
uniform float sub_texture_phase : hint_range(0.0, 2.0 * PI) = 0.789;

uniform sampler2D subsub_texture : source_color;
uniform vec2 subsub_texture_scale = vec2(2.8, 2.8);
uniform vec2 subsub_texture_panning_speed = vec2(-0.06, -0.08);
uniform float subsub_texture_displacement_amount : hint_range(0.0, 100.0, 0.1) = 1.2;
uniform float subsub_texture_phase : hint_range(0.0, 2.0 * PI) = 2.358;

uniform float pattern_gamma : hint_range(0.0, 20.0) = 3.9;

void fragment() {
    // Texture and Panning
    vec2 main_panned_uv = (UV * main_texture_scale) + (main_texture_displacement_amount * sin(main_texture_panning_speed * TIME + main_texture_phase));
    vec2 sub_panned_uv = (UV * sub_texture_scale) + (sub_texture_displacement_amount * sin(sub_texture_panning_speed * TIME + sub_texture_phase));
    vec2 subsub_panned_uv = (UV * subsub_texture_scale) + (subsub_texture_displacement_amount * sin(subsub_texture_panning_speed * TIME + subsub_texture_phase));
	vec4 main_tex_color = texture(main_texture, main_panned_uv);
    vec4 sub_tex_color = texture(sub_texture, sub_panned_uv);
    vec4 subsub_tex_color = texture(subsub_texture, subsub_panned_uv);

    // Fresnel Calculation
    float n_dot_v = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
    float fresnel = clamp(fresnel_boost * pow(1.0 - n_dot_v, fresnel_power), 0.0, 1.0);
    float rim_fresnel = clamp(rim_boost * pow(1.0 - n_dot_v, rim_power), 0.0, 1.0);

    // Color Compositing
    vec3 slime_color = mix(color_core, color_edge, fresnel);
	vec3 pattern_color = vec3(1.0, 1.0, 1.0);
	pattern_color = mix(pattern_color, subsub_tex_color.rgb, subsub_tex_color.a);
	pattern_color = mix(pattern_color, sub_tex_color.rgb, sub_tex_color.a);
	pattern_color = mix(pattern_color, main_tex_color.rgb, main_tex_color.a);
	pattern_color = pow(pattern_color, vec3(1.0 / pattern_gamma, 1.0 / pattern_gamma, 1.0 / pattern_gamma));
    vec3 final_albedo = (main_tex_color.rgb * sub_tex_color.rgb) * color_boost * slime_color;
    final_albedo = pattern_color * color_boost * slime_color;
	final_albedo = final_albedo + (rim_fresnel * rim_color);

	// Transparency/backlit
    float calculated_opacity = (1.0 - transmission_amount) + (fresnel * edge_density);
    vec3 light_pass_through = vec3(clamp(1.0 - calculated_opacity, 0.0, 1.0));
    light_pass_through *= color_core; 

	// Output
    ALBEDO = final_albedo;
	ROUGHNESS = transmission_roughness; 
    BACKLIGHT = light_pass_through;
	// ALPHA = alpha;
	SSS_STRENGTH = sss_strength;
   	SSS_TRANSMITTANCE_DEPTH = sss_depth;
}

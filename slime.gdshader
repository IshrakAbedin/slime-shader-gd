shader_type spatial;

// Uncomment the alpha (uniform and final ouput) and comment out the SSS related settings for see-through

render_mode depth_draw_always, cull_back; 

group_uniforms Transparency_and_Transmission;
// uniform float alpha : hint_range(0.0, 1.0) = 0.85;
uniform float transmission_amount : hint_range(0.0, 1.0) = 0.8; 
uniform float transmission_roughness : hint_range(0.0, 1.0) = 0.05;
uniform float edge_density : hint_range(0.0, 1.0) = 0.65;

group_uniforms Subsurface_Scattering;
uniform float sss_strength : hint_range(0.0, 1.0) = 0.7;
uniform float sss_depth : hint_range(0.0, 10.0) = 2.0; 

group_uniforms Fresnel_and_Rim;
uniform float fresnel_power : hint_range(0.1, 5.0) = 1.25;
uniform float fresnel_boost : hint_range(0.0, 20.0) = 1.75;
uniform float rim_power : hint_range(0.1, 10.0) = 5.0;
uniform float rim_boost : hint_range(0.0, 20.0) = 0.68;
uniform vec3 rim_color : source_color = vec3(0.9, 1.0, 0.8);

group_uniforms Textures_and_Colors;
uniform vec3 color_edge : source_color = vec3(0.0, 0.6, 0.2);
uniform vec3 color_core : source_color = vec3(0.47, 0.80, 0.10);
uniform float color_boost : hint_range(0.0, 10.0, 0.1) = 1.0;
uniform sampler2D main_texture : source_color;
uniform vec2 main_texture_scale = vec2(1.0, 1.0);
uniform vec2 main_texture_panning_speed = vec2(0.05, 0.01);
uniform float main_texture_displacement_amount : hint_range(0.0, 100.0, 0.1) = 5.0;
uniform sampler2D sub_texture : source_color;
uniform vec2 sub_texture_scale = vec2(1.0, 1.0);
uniform vec2 sub_texture_panning_speed = vec2(-0.01, 0.05);
uniform float sub_texture_displacement_amount : hint_range(0.0, 100.0, 0.1) = 2.5;

void fragment() {
    // Texture and Panning
    vec2 main_panned_uv = (UV * main_texture_scale) + (main_texture_displacement_amount * sin(main_texture_panning_speed * TIME));
    vec2 sub_panned_uv = (UV * sub_texture_scale) + (sub_texture_displacement_amount * sin(sub_texture_panning_speed * TIME));
    vec4 main_tex_color = texture(main_texture, main_panned_uv);
    vec4 sub_tex_color = texture(sub_texture, sub_panned_uv);

    // Fresnel Calculation
    float n_dot_v = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
    float fresnel = clamp(fresnel_boost * pow(1.0 - n_dot_v, fresnel_power), 0.0, 1.0);
    float rim_fresnel = clamp(rim_boost * pow(1.0 - n_dot_v, rim_power), 0.0, 1.0);

    // Color Compositing
    vec3 slime_color = mix(color_core, color_edge, fresnel);
    vec3 final_albedo = (main_tex_color.rgb * sub_tex_color.rgb) * color_boost * slime_color;
    final_albedo = final_albedo + (rim_fresnel * rim_color);

	// Transparency/backlit
    float calculated_opacity = (1.0 - transmission_amount) + (fresnel * edge_density);
    vec3 light_pass_through = vec3(clamp(1.0 - calculated_opacity, 0.0, 1.0));
    light_pass_through *= color_core; 

	// Output
    ALBEDO = final_albedo;
    // ALPHA = alpha; 
    ROUGHNESS = transmission_roughness; 
    BACKLIGHT = light_pass_through;
    SSS_STRENGTH = sss_strength;
    SSS_TRANSMITTANCE_DEPTH = sss_depth;
}

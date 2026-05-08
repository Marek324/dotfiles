// Pre-distort screen output to compensate for red-tinted glasses.
//
// Red lenses pass red and absorb most green/blue, so the natural image
// arrives nearly monochromatic. We can't restore wavelengths the lens
// removed, but we can rebalance: dim red on the panel and boost
// green/blue, so what makes it through the lens is closer to neutral.
// Without glasses the screen looks washed-out; through glasses it
// looks less crushed.
//
// Mirrors `redshift -g 0.6:1.4:1.4`: per-channel gamma where output
// channel = pow(input, 1.0 / gamma). Red gamma 0.6 darkens red,
// green/blue gamma 1.4 brightens those.
//
// Version must match Hyprland's vertex shader (tex300.vert) — GLES 3.00.

#version 300 es
precision mediump float;

in vec2 v_texcoord;
out vec4 fragColor;
uniform sampler2D tex;

const vec3 GAMMA = vec3(0.4, 1.65, 1.65);

void main() {
    vec4 c = texture(tex, v_texcoord);
    c.rgb = pow(c.rgb, 1.0 / GAMMA);
    fragColor = c;
}

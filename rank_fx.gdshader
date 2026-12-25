shader_type canvas_item;
// Supporter rank text effects (rank_fx.gd). Only a texture rank_fx.gd made (its marker pixel at 0, 0) is painted here: its top half is drawn
// as it is (badge, helm, a plain title), its bottom half holds the letter masks (r: the name, g: the rank title, a: 255 - the letter of
// each column). Everything else the view draws (text, icons, emojis) keeps its normal look.
// Ranks: 1 Ember, 2 Marauder, 3 Reaper, 4 Wraith, 5 Skull Knight, 6 Eternal, 7 Mythic, 8 Godslayer, 9 Founder. The title gets the lite look.
// 10: a store title (Matt 2026-11-22, look B): its own colour (pixel 3, 0) lit from the top, a dark edge, a shine every 5 s; no glow, no sparks.
// 11: "Lord of the Flies" (2026-11-29, a title made for one player): white lit from the top with the same shine, a black edge with red corners, three flies
// over the title's columns (pixel 3, 0).
// 12: "the Infernal" (the Inferno's title): the Infernal cape's own lava texture (cache 59, scrolling as the cache says: direction 1, speed 1) at half
// size in the letters, its black cells drawn in its red rim so the letters read, the cape's black as the edge, a red glow and embers rising over the title (pixel 3, 0).
// 13: "the Caver" (the Fight Caves' title): the Fire cape's lava texture (cache 40, direction 1, speed 2) at half size flowing up the letters, a dark edge, an orange glow.
// 14: "Salamander" (2026-12-14, Matt's pick B "Licking flames"): red over yellow over green, the bands licking up and down per column, a flicker per
// letter, a dark edge, an orange glow and eight embers over the title (pixel 3, 0).
// 15: "divine" (2026-12-15, Matt's picks G2 and S1, one gift gives both; the last free rank, ranks are packed % 16). Pixel (3, 0)'s alpha picks the look
// (255 gold, 128 silver), which the shader then calls rank 16. Gold "Blessed stars": gold lit from the top, a shine every 4 s, a dark gold edge, a gold glow
// and three twinkling 4-point stars over the title's columns (pixel 3, 0). Silver "Polished": the Eternal's metal bands in silver with its grain, a shine every 4 s,
// a dark blue-grey edge, no glow.

uniform bool animate = true;
uniform bool soft = false;
uniform sampler2D inferno_tex : repeat_enable, filter_nearest;     // (rank_fx.gd FIRE_TEXTURES)
uniform sampler2D caves_tex : repeat_enable, filter_nearest;                // (pixel_aa.gd Smooth text: plain text evened when on, hard pixels when off)

varying vec4 v_mod;

void vertex() {
	v_mod = COLOR;
}

float hash1(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}
vec3 hue(float h) { return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0); }
float lum(vec3 c) { return dot(c, vec3(0.3, 0.59, 0.11)); }

// The "color" blend: the tint's hue and saturation with the base's lightness (chrome keeps its shading).
vec3 colour_blend(vec3 base, vec3 tint) {
	vec3 c = tint + (lum(base) - lum(tint));
	float l = lum(c);
	float n = min(min(c.r, c.g), c.b);
	float x = max(max(c.r, c.g), c.b);
	if (n < 0.0) { c = l + (c - l) * l / max(l - n, 0.0001); }
	if (x > 1.0) { c = l + (c - l) * (1.0 - l) / max(x - l, 0.0001); }
	return clamp(c, 0.0, 1.0);
}

vec3 grad3(float v, vec3 a, vec3 b, vec3 c) {
	return v < 0.5 ? mix(a, b, clamp(v * 2.0, 0.0, 1.0)) : mix(b, c, clamp(v * 2.0 - 1.0, 0.0, 1.0));
}

// Salamander's colours from the letters' top (0) to their foot (1): red, orange, yellow, then green.
vec3 salamander(float v) {
	if (v < 0.3) { return mix(vec3(0.93, 0.22, 0.02), vec3(1.0, 0.45, 0.03), v / 0.3); }
	if (v < 0.5) { return mix(vec3(1.0, 0.45, 0.03), vec3(1.0, 0.86, 0.16), (v - 0.3) / 0.2); }
	if (v < 0.64) { return mix(vec3(1.0, 0.86, 0.16), vec3(0.55, 0.88, 0.10), (v - 0.5) / 0.14); }
	if (v < 0.8) { return mix(vec3(0.55, 0.88, 0.10), vec3(0.20, 0.66, 0.06), (v - 0.64) / 0.16); }
	return mix(vec3(0.20, 0.66, 0.06), vec3(0.08, 0.40, 0.03), (v - 0.8) / 0.2);
}

// Metal bands by letter row (r 0 = the capitals' top): three upper bands, the horizon row, two lower.
vec3 bands(float r, vec3 c0, vec3 c1, vec3 c2, vec3 hz, vec3 c4, vec3 c5) {
	if (r < 2.0) { return mix(c0, c1, clamp(r / 2.0, 0.0, 1.0)); }
	if (r < 5.0) { return mix(c1, c2, clamp((r - 2.0) / 2.0, 0.0, 1.0)); }
	if (r < 6.0) { return hz; }
	return mix(c4, c5, clamp((r - 6.0) / 4.0, 0.0, 1.0));
}

// A diagonal stripe sweeping across every `period` seconds, taking `dur`: 0..1 strength at column x, row r.
float sweep(float x, float r, float t, float period, float dur, float w, float half_w, float slant) {
	float ph = mod(t, period);
	if (ph > dur) { return 0.0; }
	float s = ph / dur * (w + 24.0) - 12.0;
	float d = x + r * slant - s;
	return 1.0 - smoothstep(half_w * 0.5, half_w, abs(d));
}

float sweep_d(float x, float r, float t, float period, float dur, float w, float slant) {
	float ph = mod(t, period);
	if (ph > dur) { return 999.0; }
	float s = ph / dur * (w + 24.0) - 12.0;
	return x + r * slant - s;
}

// The fill inside a letter: rgb and alpha. `r` the letter row, `letter` its number, `x` the column, `y` the pixel row.
vec4 fill(int rank, float x, float y, float r, float letter, float t, float w, vec3 own) {
	float v = clamp((r + 0.5) / 10.0, 0.0, 1.3);
	vec3 c = vec3(1.0);
	float a = 1.0;
	if (rank == 10) {
		c = mix(mix(own, vec3(1.0), 0.28), own * 0.78, clamp(v, 0.0, 1.0));
		c = mix(c, vec3(1.0), sweep(x, r, t, 5.0, 0.9, w, 2.2, 0.5) * 0.8);
	} else if (rank == 11) {
		c = mix(vec3(1.0), vec3(0.80), clamp(v, 0.0, 1.0));
		c = mix(c, vec3(1.0), sweep(x, r, t, 5.0, 0.9, w, 2.2, 0.5) * 0.8);
	} else if (rank == 12) {
		// (main.gd's scroll for a cache texture: direction 1 moves v by speed x 0.05 a second)
		vec3 lava = texture(inferno_tex, vec2(x, y) * (2.0 / 128.0) + vec2(0.0, -t * 0.05)).rgb;
		float ph = hash1(letter * 3.71 + 4.0) * 6.283;
		c = max(lava, vec3(0.729, 0.110, 0.110)) * (0.92 + 0.08 * sin(t * 6.0 + ph));    // (the black cells as the texture's red rim: the letters read)
	} else if (rank == 13) {
		c = texture(caves_tex, vec2(x, y) * (2.0 / 128.0) + vec2(0.0, -t * 0.1)).rgb;
	} else if (rank == 14) {
		float n = vnoise(vec2(x * 0.45, t * 2.6)) * 0.55 + vnoise(vec2(x * 1.1 + 7.0, t * 5.0)) * 0.45;
		float vv = clamp(clamp((r + 0.5) / 11.0, 0.0, 1.0) + (n - 0.5) * 0.55, 0.0, 1.0);
		c = salamander(vv) + exp(-(vv - 0.42) * (vv - 0.42) / 0.006) * 0.35 * vec3(0.4, 0.35, 0.1);      // (a yellow seam where the red meets the green)
		float ph = hash1(letter * 7.13 + 1.0) * 6.283;
		c = clamp(c * (0.93 + 0.07 * sin(t * 11.0 + ph)), 0.0, 1.0);
	} else if (rank == 15) {
		c = grad3(clamp((r - 1.0) / 9.0, 0.0, 1.0), vec3(1.0, 0.97, 0.72), vec3(1.0, 0.80, 0.25), vec3(0.72, 0.46, 0.06));
		c = mix(c, vec3(1.0), sweep(x, r, t, 4.0, 0.8, w, 2.0, 0.6) * 0.7);
	} else if (rank == 16) {
		c = bands(r, vec3(1.0), vec3(0.86, 0.89, 0.95), vec3(0.62, 0.66, 0.74), vec3(0.38, 0.41, 0.49), vec3(0.90, 0.93, 0.98), vec3(0.54, 0.58, 0.66));
		c = clamp(c * (0.9 + 0.22 * vnoise(vec2(x * 0.9 + t * 0.7, y * 0.9 - t * 0.4))), 0.0, 1.0);
		c = mix(c, vec3(1.0), sweep(x, r, t, 4.0, 1.2, w, 2.5, 0.6) * 0.85);
	} else if (rank == 1) {
		c = grad3(v, vec3(1.000, 0.878, 0.541), vec3(1.000, 0.541, 0.122), vec3(0.776, 0.192, 0.043));
		float ph = hash1(letter * 7.13 + 1.0) * 6.283;
		float fl = 0.9 + 0.1 * sin(t * 11.0 + ph) + 0.08 * sin(t * 37.7 + ph * 1.7);
		c = clamp(c * fl + vec3(0.12, 0.06, 0.0) * max(fl - 0.95, 0.0) * 4.0, 0.0, 1.0);
	} else if (rank == 2) {
		c = bands(r, vec3(1.000, 0.945, 0.788), vec3(0.949, 0.722, 0.424), vec3(0.710, 0.412, 0.165), vec3(0.486, 0.255, 0.078), vec3(0.812, 0.541, 0.282), vec3(0.561, 0.310, 0.110));
		c = mix(c, vec3(1.0), sweep(x, r, t, 4.0, 1.3, w, 2.5, 0.6) * 0.85);
	} else if (rank == 3) {
		c = mix(vec3(1.000, 0.984, 0.937), vec3(0.725, 0.655, 0.486), clamp(v, 0.0, 1.0));
		float n = vnoise(vec2(x * 0.4, t * 3.5)) * 0.7 + vnoise(vec2(x * 0.9 + 13.0, t * 6.0)) * 0.3;
		float edge = 1.0 - (0.2 + 0.3 * n);
		if (v > edge) {
			float f = clamp((v - edge) / max(1.0 - edge, 0.05), 0.0, 1.0);
			c = mix(vec3(0.239, 1.000, 0.557), vec3(0.043, 0.561, 0.271), f);
		}
	} else if (rank == 4) {
		c = mix(vec3(1.0), vec3(0.561, 0.914, 1.000), clamp(v, 0.0, 1.0));
		a = 0.78 + 0.22 * (0.5 + 0.5 * sin(t * 2.1 + letter * 1.3));
	} else if (rank == 5) {
		c = bands(r, vec3(1.0), vec3(0.875, 0.898, 0.925), vec3(0.541, 0.580, 0.631), vec3(0.373, 0.408, 0.455), vec3(0.933, 0.949, 0.965), vec3(0.639, 0.675, 0.718));
		c = mix(c, colour_blend(c, hue(fract(x / 48.0 - t * 0.15))), 0.2);
		float d = sweep_d(x, r, t, 2.6, 1.0, w, 0.6);
		float band = 1.0 - smoothstep(3.0, 5.0, abs(d));
		c = mix(c, colour_blend(c, hue(fract(d / 10.0 + 0.5))), band);
		c = mix(c, vec3(1.0), (1.0 - smoothstep(0.4, 1.0, abs(d))) * 0.9);
	} else if (rank == 6) {
		c = bands(r, vec3(1.000, 0.984, 0.890), vec3(1.000, 0.847, 0.290), vec3(0.780, 0.553, 0.086), vec3(0.584, 0.392, 0.024), vec3(1.000, 0.886, 0.478), vec3(0.659, 0.435, 0.047));
		float n = vnoise(vec2(x * 0.9, y * 0.9) + vec2(t * 0.7, -t * 0.4));
		c = clamp(c * (0.9 + 0.22 * n), 0.0, 1.0);
		c = mix(c, vec3(1.0), sweep(x, r, t, 3.2, 1.2, w, 2.5, 0.6) * 0.85);
	} else if (rank == 7) {
		c = grad3(v, vec3(0.435, 0.545, 1.000), vec3(0.141, 0.188, 0.494), vec3(0.039, 0.055, 0.173));
		float n = vnoise(vec2(x * 0.18 - t * 0.25, y * 0.25 + t * 0.1));
		float n2 = vnoise(vec2(x * 0.22 + 7.0 + t * 0.2, y * 0.3));
		c = mix(c, vec3(0.10, 0.78, 0.75), smoothstep(0.55, 0.85, n) * 0.55);
		c = mix(c, vec3(0.227, 0.36, 1.0), smoothstep(0.6, 0.9, n2) * 0.5);
		float s = hash2(vec2(x + floor(t * 4.0), y));
		if (s > 0.93) {
			c = mix(c, vec3(1.0), 0.6 + 0.4 * sin(t * 5.0 + x));
		}
	} else if (rank == 8) {
		c = grad3(v, vec3(1.0), vec3(1.000, 0.957, 0.749), vec3(1.000, 0.761, 0.239));
		float s = 1.0 - smoothstep(0.0, 1.5, abs(mod(x + r * 0.8 - t * 22.0, 16.0) - 8.0));
		c = mix(c, vec3(1.0), s * 0.9);
	} else if (rank == 9) {
		// Founder "Soulfire" (Matt's pick, 2026-11-22): pale violet letters, purple flames licking up from the bottom, a flicker per letter.
		c = mix(vec3(0.984, 0.953, 1.000), vec3(0.812, 0.659, 1.000), clamp(v, 0.0, 1.0));
		float n = vnoise(vec2(x * 0.45, t * 4.2)) * 0.65 + vnoise(vec2(x * 1.1 + 5.0, t * 7.5)) * 0.35;
		float edge = 1.0 - (0.25 + 0.35 * n);
		if (v > edge) {
			float f = clamp((v - edge) / max(1.0 - edge, 0.05), 0.0, 1.0);
			c = grad3(f, vec3(1.000, 0.761, 0.965), vec3(0.875, 0.420, 1.000), vec3(0.541, 0.173, 0.941));
		}
		float ph = hash1(letter * 5.31 + 2.0) * 6.283;
		float fl = 0.92 + 0.08 * sin(t * 9.0 + ph) + 0.06 * sin(t * 31.0 + ph * 1.3);
		c = clamp(c * fl, 0.0, 1.0);
	}
	return vec4(c, a);
}

// The 1 px edge round the letters.
vec3 edge_colour(int rank, float x, float t, float w) {
	if (rank == 1) { return vec3(0.165, 0.047, 0.000); }
	if (rank == 10) { return vec3(0.120, 0.080, 0.030); }
	if (rank == 12) { return vec3(0.075, 0.071, 0.071); }          // (the cape's black, texture 59's 131212)
	if (rank == 13) { return vec3(0.200, 0.060, 0.000); }
	if (rank == 14) { return vec3(0.140, 0.050, 0.000); }
	if (rank == 15) { return vec3(0.169, 0.094, 0.000); }
	if (rank == 16) { return vec3(0.055, 0.065, 0.095); }
	if (rank == 2) { return vec3(0.110, 0.051, 0.008); }
	if (rank == 3) { return vec3(0.031, 0.086, 0.051); }
	if (rank == 4) { return vec3(0.016, 0.141, 0.188); }
	if (rank == 5) { return vec3(0.043, 0.051, 0.063); }
	if (rank == 6) { return vec3(0.169, 0.094, 0.000); }
	if (rank == 7) {
		float cx = mod(t * 40.0, w + 20.0) - 10.0;
		return mix(vec3(0.310, 0.839, 1.000), vec3(1.0), 1.0 - smoothstep(1.0, 3.0, abs(x - cx)));
	}
	if (rank == 9) {          // (deep violet, a soft silver light crossing it every 8 s in 2.5 s: lighter than a dark edge, so the letters stay open)
		float ph = mod(t, 8.0);
		float cx = ph < 2.5 ? ph / 2.5 * (w + 20.0) - 10.0 : -100.0;
		return mix(vec3(0.239, 0.047, 0.502), vec3(0.780, 0.800, 0.860), 0.55 * (1.0 - smoothstep(1.0, 4.0, abs(x - cx))));
	}
	return mix(vec3(1.000, 0.812, 0.302), hue(fract(x / 28.0 - t * 0.35)), 0.55);      // (half gold: at 1 px strokes a full rainbow edge drowns the white letters)
}

// The glow's colour and strength.
vec4 glow_colour(int rank, float t) {
	if (rank == 10 || rank == 11 || rank == 16) { return vec4(0.0); }
	if (rank == 15) { return vec4(1.000, 0.749, 0.122, 0.45); }
	if (rank == 12) { return vec4(0.996, 0.300, 0.008, 0.75 + 0.15 * sin(t * 4.1) * sin(t * 1.7)); }
	if (rank == 13) { return vec4(0.882, 0.294, 0.094, 0.8); }
	if (rank == 14) { return vec4(1.000, 0.360, 0.000, 1.25 * (0.9 + 0.1 * sin(t * 9.0) * sin(t * 2.3))); }      // (over 1: a title's glow is halved)
	if (rank == 1) { return vec4(1.000, 0.416, 0.000, 0.45); }
	if (rank == 2) { return vec4(0.949, 0.722, 0.424, 0.2); }
	if (rank == 3) { return vec4(0.133, 1.000, 0.478, 0.45); }
	if (rank == 4) { return vec4(0.498, 0.910, 1.000, 0.45); }
	if (rank == 5) { return vec4(mix(vec3(1.0), hue(fract(t * 0.15)), 0.75), 0.4); }
	if (rank == 6) { return vec4(1.000, 0.749, 0.122, 0.5); }
	if (rank == 7) { return vec4(0.227, 0.722, 1.000, 0.5); }
	if (rank == 9) { return vec4(0.740, 0.220, 1.000, 0.62 + 0.1 * sin(t * 13.0) * sin(t * 3.1)); }
	return vec4(1.000, 0.812, 0.302, 0.8);
}

// How far a letter column floats (Wraith, Godslayer): -1, 0 or 1 pixel.
float bob(int rank, float letter, float t) {
	if (rank != 4 && rank != 8) { return 0.0; }
	return floor(sin(t * 2.6 + letter * 0.8) * 1.0 + 0.5);
}

// (Macros, not functions: the built-in TEXTURE can not be handed to a function. They use `w` and `h` of fragment().)
#define LETTER(X) (255.0 - floor(texelFetch(TEXTURE, ivec2(clamp((X), 0, w - 1), h), 0).a * 255.0 + 0.5))
#define MASK_N(X, Y) (((X) >= 0 && (X) < w && (Y) >= 0 && (Y) < h) ? texelFetch(TEXTURE, ivec2((X), (Y) + h), 0).r : 0.0)
#define MASK_T(X, Y) (((X) >= 0 && (X) < w && (Y) >= 0 && (Y) < h) ? texelFetch(TEXTURE, ivec2((X), (Y) + h), 0).g : 0.0)

// Rising sparks and 4-point stars over the name (columns x0..x1): rgb and alpha at pixel p.
vec4 particles(int rank, ivec2 p, float t, float x0, float x1, float seed) {
	vec4 o = vec4(0.0);
	float span = max(x1 - x0, 1.0);
	if (rank == 1 || rank == 3 || rank == 8) {
		float period = rank == 3 ? 2.4 : 1.6;
		vec3 col = rank == 1 ? vec3(1.0, 0.62, 0.2) : (rank == 3 ? vec3(0.239, 1.000, 0.557) : vec3(1.0, 0.93, 0.6));
		for (int k = 0; k < 4; k++) {
			float fk = float(k);
			float u = t / period + fk * 0.25 + hash1(seed + fk);
			float life = fract(u);
			float cyc = floor(u);
			float sx = x0 + floor(hash1(cyc * 13.1 + fk * 7.7 + seed) * span);
			sx += floor(sin(life * 6.0 + fk) * 1.2 + 0.5);
			float sy = floor(11.0 - life * 11.0 + 0.5);
			float tall = rank == 3 ? 1.0 : 0.0;
			if (float(p.x) == sx && float(p.y) >= sy && float(p.y) <= sy + tall) {
				o = vec4(col, (1.0 - life) * 0.95);
			}
		}
	}
	if (rank == 9) {                 // (Founder: six violet and pink embers rising, two pixels tall)
		for (int k = 0; k < 6; k++) {
			float fk = float(k);
			float u = t / 1.3 + fk / 6.0 + hash1(seed + fk);
			float life = fract(u);
			float cyc = floor(u);
			float sx = x0 + floor(hash1(cyc * 13.1 + fk * 7.7 + seed) * span);
			sx += floor(sin(life * 6.0 + fk) * 1.2 + 0.5);
			float sy = floor(11.0 - life * 11.0 + 0.5);
			if (float(p.x) == sx && float(p.y) >= sy && float(p.y) <= sy + 1.0) {
				o = vec4(k % 2 == 0 ? vec3(0.824, 0.482, 1.000) : vec3(1.000, 0.612, 0.941), (1.0 - life) * 0.95);
			}
		}
	}
	if (rank == 6 || rank == 8) {
		for (int k = 0; k < 2; k++) {
			float fk = float(k);
			float u = t / 1.3 + fk * 0.5 + hash1(seed * 3.0 + fk);
			float life = fract(u);
			float cyc = floor(u);
			vec2 c = vec2(x0 + floor(hash1(cyc * 5.3 + fk * 11.0 + seed) * span), 3.0 + floor(hash1(cyc * 9.7 + fk + seed) * 7.0));
			float arm = floor(sin(life * 3.14159) * 2.0 + 0.3);
			vec2 d = abs(vec2(p) - c);
			bool on = (d.x < 0.5 && d.y <= arm) || (d.y < 0.5 && d.x <= arm);
			if (on && life < 0.95) {
				float a = sin(life * 3.14159) * (d.x + d.y < 0.5 ? 1.0 : 0.8);
				o = vec4(1.0, 1.0, 0.95, max(o.a, a));
			}
		}
	}
	return o;
}

// Three flies over the title's columns x0..x1 (rank 11): a 2 px body and a pale wing pixel above it, left then right, 30 times a second: rgb and alpha at pixel p.
vec4 flies(ivec2 p, float t, float x0, float x1) {
	vec4 o = vec4(0.0);
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		float sd = hash1(fk * 17.3 + 4.1);
		float x = x0 + (fk + 0.5) / 3.0 * (x1 - x0);
		x += 8.0 * sin(t * (1.3 + sd) + fk * 2.1 + sd * 6.0) + 3.0 * sin(t * (4.7 + 2.0 * sd) + fk);
		x += (hash1(floor(t * 12.0) + fk * 5.0 + sd) - 0.5) * 1.6;
		float y = 4.5 + 3.5 * sin(t * (1.9 + 0.7 * sd) + fk * 1.3 + sd * 5.0) + 1.2 * sin(t * (6.1 + sd) + fk * 3.0);
		ivec2 d = p - ivec2(int(floor(x + 0.5)), int(floor(y + 0.5)));
		if (d.y == 0 && (d.x == 0 || d.x == 1)) {
			o = vec4(0.05, 0.06, 0.04, 1.0);
		} else if (d.y == -1 && d.x == int(mod(floor(t * 30.0), 2.0))) {
			o = vec4(0.93, 0.96, 1.0, 0.85);
		}
	}
	return o;
}

// Embers rising off a title's columns x0..x1: `count` one-pixel sparks, each up in `period` seconds, taking the first `colours` of `cols` in turn:
// rgb and alpha at pixel p. The Infernal (rank 12): five in the cape texture's yellow and orange; Salamander (14): eight, quicker, a pale yellow too.
vec4 embers(ivec2 p, float t, float x0, float x1, int count, float period, vec3 cols[3], int colours) {
	vec4 o = vec4(0.0);
	float span = max(x1 - x0, 1.0);
	for (int k = 0; k < count; k++) {
		float fk = float(k);
		float u = t / period + fk / float(count) + hash1(fk * 3.3 + 9.0);
		float life = fract(u);
		float cyc = floor(u);
		float sx = x0 + floor(hash1(cyc * 13.1 + fk * 7.7 + 21.0) * span);
		sx += floor(sin(life * 5.0 + fk) * 1.2 + 0.5);
		float sy = floor(12.0 - life * 12.0 + 0.5);
		if (float(p.x) == sx && float(p.y) == sy) {
			o = vec4(cols[k % colours], (1.0 - life) * 0.95);
		}
	}
	return o;
}

// Twinkling 4-point stars over a title's columns x0..x1 ("divine" in gold, rank 15), as the Eternal's name stars: `count` of them, each lit for
// `period` seconds on rows row0 .. row0 + rows - 1, in `col`: rgb and alpha at pixel p.
vec4 stars(ivec2 p, float t, float x0, float x1, int count, float period, float row0, float rows, vec3 col, float seed) {
	vec4 o = vec4(0.0);
	float span = max(x1 - x0, 1.0);
	for (int k = 0; k < count; k++) {
		float fk = float(k);
		float u = t / period + fk / float(count) + hash1(seed * 3.0 + fk);
		float life = fract(u);
		float cyc = floor(u);
		vec2 c = vec2(x0 + floor(hash1(cyc * 5.3 + fk * 11.0 + seed) * span), row0 + floor(hash1(cyc * 9.7 + fk + seed) * rows));
		float arm = floor(sin(life * 3.14159) * 2.0 + 0.3);
		vec2 d = abs(vec2(p) - c);
		bool on = (d.x < 0.5 && d.y <= arm) || (d.y < 0.5 && d.x <= arm);
		if (on && life < 0.95) {
			float a = sin(life * 3.14159) * (d.x + d.y < 0.5 ? 1.0 : 0.8);
			o = vec4(col, max(o.a, a));
		}
	}
	return o;
}

vec4 over(vec4 dst, vec3 rgb, float a) {
	return vec4(rgb * a + dst.rgb * (1.0 - a), a + dst.a * (1.0 - a));
}

void fragment() {
	ivec2 ts = textureSize(TEXTURE, 0);
	vec4 mark = texelFetch(TEXTURE, ivec2(0), 0);
	if (ts.y >= 8 && ts.y % 2 == 0 && abs(mark.a - 2.0 / 255.0) < 0.001 && abs(mark.r - 167.0 / 255.0) < 0.01 && abs(mark.g - 60.0 / 255.0) < 0.01) {
		int w = ts.x;
		int h = ts.y / 2;
		float t = animate ? TIME : 1.37;
		vec4 m1 = texelFetch(TEXTURE, ivec2(1, 0), 0);
		vec4 m2 = texelFetch(TEXTURE, ivec2(2, 0), 0);
		int code = int(floor(m1.a * 255.0 + 0.5));
		int rn = code % 16;
		int rt = int(floor(m2.a * 255.0 + 0.5)) % 16;
		vec4 m3 = floor(texelFetch(TEXTURE, ivec2(3, 0), 0) * 255.0 + 0.5);
		if (rt == 15 && m3.a < 192.0) { rt = 16; }          // ("divine" in silver: pixel 3, 0's alpha 128)
		float nx0 = floor(m1.r * 255.0 + 0.5) + 256.0 * floor(m1.g * 255.0 + 0.5);
		float nx1 = floor(m2.r * 255.0 + 0.5) + 256.0 * floor(m2.g * 255.0 + 0.5);
		ivec2 p = ivec2(int(clamp(floor(UV.x * float(w)), 0.0, float(w - 1))), int(clamp(floor(UV.y * float(h)), 0.0, float(h - 1))));
		float fx = float(p.x);
		float fw = float(w);

		// The float of the 7 columns round p (name and title), then a window of the shaped masks: rows -4..3, columns -3..3.
		float bn[7];
		float bt[7];
		for (int i = 0; i < 7; i++) {
			float l = LETTER(p.x + i - 3);
			bn[i] = bob(rn, l, t);
			bt[i] = bob(rt, l, t);
		}
		vec2 win[56];
		for (int j = 0; j < 8; j++) {
			for (int i = 0; i < 7; i++) {
				int qx = p.x + i - 3;
				int qy = p.y + j - 4;
				win[j * 7 + i] = vec2(MASK_N(qx, qy - int(bn[i])), MASK_T(qx, qy - int(bt[i])));
			}
		}
		vec2 here = win[4 * 7 + 3];

		// Soft blur round p (the glow) and round p one row up (the shadow, one pixel under the letters).
		vec2 glow = vec2(0.0);
		float shadow = 0.0;
		float wsum = 0.0;
		for (int j = -3; j <= 3; j++) {
			for (int i = -3; i <= 3; i++) {
				float wt = exp(-float(i * i + j * j) / (2.0 * 1.75 * 1.75));
				glow += win[(j + 4) * 7 + i + 3] * wt;
				vec2 s = win[(j + 3) * 7 + i + 3];
				shadow += max(s.x, s.y) * wt;
				wsum += wt;
			}
		}
		glow /= wsum;
		shadow /= wsum;

		// The rings: 1 px and 2 px out.
		vec2 ring1 = vec2(0.0);
		vec2 ring2 = vec2(0.0);
		for (int j = -2; j <= 2; j++) {
			for (int i = -2; i <= 2; i++) {
				vec2 s = win[(j + 4) * 7 + i + 3];
				if (abs(i) <= 1 && abs(j) <= 1) { ring1 = max(ring1, s); } else { ring2 = max(ring2, s); }
			}
		}

		vec4 o = vec4(0.0);
		o = over(o, vec3(0.0), 0.9 * clamp(shadow * 3.0, 0.0, 1.0));
		if (rn > 0) {
			vec4 g = glow_colour(rn, t);
			o = over(o, g.rgb, g.a * clamp(glow.x * 3.0, 0.0, 1.0));
		}
		if (rt > 0) {
			vec4 g = glow_colour(rt, t);
			o = over(o, g.rgb, g.a * 0.5 * clamp(glow.y * 3.0, 0.0, 1.0));
		}
		bool letter_here = here.x > 0.5 || here.y > 0.5;

		// What is drawn as it is: badge, helm, a plain title (with the game's hard shadow over the game).
		vec4 col = (p.y == 0 && p.x < 4) ? vec4(0.0) : texelFetch(TEXTURE, p, 0);
		if (col.a < 0.5 && p.x > 0 && p.y > 0) {
			vec4 sh = texelFetch(TEXTURE, p - ivec2(1), 0);
			if (sh.a > 0.5 && !(p.y - 1 == 0 && p.x - 1 < 4)) { o = over(o, vec3(0.0), 1.0); }
		}
		o = over(o, col.rgb, col.a);

		// Wraith's ghosts: two fading copies trailing behind the name, kept inside the name's own columns (not over the title).
		for (int k = 1; k <= 2; k++) {
			float fade = k == 1 ? 0.3 : 0.13;
			int gx = p.x + 3 * k;
			if (gx < w) {
				float l = LETTER(gx);
				float tl = t - 0.25 * float(k);
				float gm = MASK_N(gx, p.y - int(bob(rn, l, tl)));
				if (rn == 4 && gm > 0.5 && fx >= nx0 && fx < nx1) { o = over(o, vec3(0.75, 0.96, 1.0), fade); }
			}
		}

		// The outline: the 1 px edge, then a 2nd dark pixel for Mythic and Godslayer, whose light edges need it. Founder's edge is already dark
		// violet, so it stays at 1 px like the other ranks (Matt, 2026-11-24: the 2 px stroke read too thick).
		bool name_side = max(ring2.x, ring1.x) >= max(ring2.y, ring1.y);
		int re = name_side ? rn : rt;
		if (!letter_here) {
			if (re == 11) {          // (its own edge: near black beside a letter, red where only a corner touches one)
				if (ring1.y > 0.5) {
					bool side = max(max(win[3 * 7 + 3].y, win[5 * 7 + 3].y), max(win[4 * 7 + 2].y, win[4 * 7 + 4].y)) > 0.5;
					o = side ? over(o, vec3(0.02), 0.8) : over(o, vec3(0.86, 0.08, 0.08), 0.6);
				}
			} else if (re > 0 && max(ring1.x, ring1.y) > 0.5) {
				o = over(o, edge_colour(re, fx, t, fw), 1.0);
			} else if ((re == 7 || re == 8) && max(ring2.x, ring2.y) > 0.5) {
				o = over(o, re == 7 ? vec3(0.0) : vec3(0.078, 0.035, 0.000), 1.0);
			}
		}

		// The letters.
		int ri = here.x > 0.5 ? rn : (here.y > 0.5 ? rt : 0);
		if (ri > 0) {
			float b = here.x > 0.5 ? bn[3] : bt[3];
			float l = LETTER(p.x);
			float r = float(p.y) - b - 2.0;
			vec4 f = fill(ri, fx, float(p.y) - b, r, l, t, fw, texelFetch(TEXTURE, ivec2(3, 0), 0).rgb);
			o = over(o, f.rgb, f.a);
		}

		// Sparks and stars over the name (not on the title).
		if (rn > 0 && nx1 > nx0) {
			vec4 s = particles(rn, p, t, nx0, nx1, float(w) * 0.37 + nx0);
			o = over(o, s.rgb, s.a);
		}

		if ((rt == 11 || rt == 12 || rt == 14) && !(p.y == 0 && p.x < 4)) {
			float tx1 = m3.g + 256.0 * m3.b;
			vec3 cols[3] = { vec3(1.000, 0.671, 0.012), vec3(0.996, 0.451, 0.008), vec3(1.000, 0.900, 0.300) };
			vec4 s = rt == 11 ? flies(p, t, m3.r, tx1) : (rt == 12 ? embers(p, t, m3.r, tx1, 5, 1.9, cols, 2) : embers(p, t, m3.r, tx1, 8, 1.5, cols, 3));
			o = over(o, s.rgb, s.a);
		}
		if (rt == 15 && !(p.y == 0 && p.x < 4)) {
			vec4 s = stars(p, t, m3.r, m3.g + 256.0 * m3.b, 3, 1.6, 2.0, 9.0, vec3(1.0, 0.97, 0.78), m3.r * 0.37 + 5.0);
			o = over(o, s.rgb, s.a);
		}

		COLOR = vec4(o.rgb / max(o.a, 0.0001), o.a) * v_mod;
	} else {
		// Everything else in the chat (the plain OSRS bitmap text, icons) drawn as pixel_aa.gd draws the rest of the UI (the chat has this
		// material, so pixel_aa.gd's own does not reach it): hard pixels with Smooth text off, evened strokes with it on.
		vec2 q = UV * vec2(ts);
		vec2 seam = floor(q + 0.5);
		vec2 d = max(fwidth(q), vec2(1e-5));
		q = seam + clamp((q - seam) / d, -0.5, 0.5) - 0.5;
		ivec2 i = ivec2(floor(q));
		vec2 f = q - floor(q);
		ivec2 hi = ts - ivec2(1);
		vec4 a = texelFetch(TEXTURE, clamp(i, ivec2(0), hi), 0);
		vec4 b = texelFetch(TEXTURE, clamp(i + ivec2(1, 0), ivec2(0), hi), 0);
		vec4 c = texelFetch(TEXTURE, clamp(i + ivec2(0, 1), ivec2(0), hi), 0);
		vec4 e = texelFetch(TEXTURE, clamp(i + ivec2(1, 1), ivec2(0), hi), 0);
		vec2 m = 1.0 / d;
		bool hard = !soft && max(d.x, d.y) < 1.01 && abs(m.x - round(m.x)) < 0.03 && abs(m.y - round(m.y)) < 0.03;   // (a whole scale only, as pixel_aa.gd)   // (Smooth text off: the glyph's own pixels, as pixel_aa.gd draws the rest)
		COLOR = (hard ? texelFetch(TEXTURE, clamp(ivec2(floor(UV * vec2(ts))), ivec2(0), hi), 0) : mix(mix(a, b, f.x), mix(c, e, f.x), f.y)) * v_mod;
	}
}

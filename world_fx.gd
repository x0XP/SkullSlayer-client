extends RefCounted












const ATLAS_REGIONS: = 5
const ATLAS_TILES: = ATLAS_REGIONS * 64
const WebColour: = preload("res://web_colour.gd")

const COMMON: = "\r\nvec3 to_linear(vec3 c) {\r\n\treturn mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));\r\n}\r\n\r\n// ---- cloud shadows: the same noise as the cloud dome, slid over the ground\r\nuniform sampler2D cloud_noise : repeat_enable, filter_linear_mipmap;\r\nuniform float cloud_cover = 0.4;\r\nuniform float cloud_drift = 0.0;\r\nuniform float cloud_shadow = 0.3;\r\n\r\nfloat cloud_shade(vec2 xz) {\r\n\tvec2 uv = xz * 0.0035;\r\n\tvec2 w = vec2(cloud_drift, cloud_drift * 0.35) * 6.0;\r\n\tfloat n = texture(cloud_noise, uv * 1.0 + w).r * 0.60 + texture(cloud_noise, uv * 2.3 + w * 1.6).r * 0.28\r\n\t\t+ texture(cloud_noise, uv * 5.5 + w * 2.4).r * 0.12;\r\n\tfloat edge = 1.0 - cloud_cover * 0.78;\r\n\treturn 1.0 - smoothstep(edge - 0.06, edge + 0.16, n) * cloud_shadow;\r\n}\r\n\r\n// Faces that lie on top of another surface (wall decorations, ground decor, window glass) carry a vertex alpha mark (0.6 - 0.9, see\r\n// instanced.gd): they are pulled a hair toward the eye so they win the depth test instead of flickering against the wall behind them.\r\n// (the meshes sit in world space, only translated, so the offset can be applied in model space)\r\nvec3 decal_offset(vec3 world_pos, vec3 cam_pos, float mark, float strength) {\r\n\tif (mark < 0.6 || mark > 0.9) {\r\n\t\treturn vec3(0.0);\r\n\t}\r\n\tvec3 to_cam = cam_pos - world_pos;\r\n\tfloat dd = length(to_cam);\r\n\treturn to_cam / max(dd, 0.001) * (strength + 0.0008 * dd);\r\n}\r\n\r\n// instanced.gd: these faces already have a modeled opposite side. Single shells keep their interior back faces.\r\nbool paired_face(float mark) {\r\n\treturn (mark > 0.92 && mark < 0.98) || (mark > 0.82 && mark < 0.88);\r\n}\r\n\r\n// ---- rain: how soaked everything is (rain.gd drives both) and the rings the drops leave on wet ground\r\nglobal uniform float rain_wet;\r\nglobal uniform float rain_time;\r\nglobal uniform float light_glow;                // 0..1: how much lamps and flames glow (lights.gd)\r\n\r\n// ---- winter snow (render_quality.gd: December to February): how thick it lies on everything that faces up (0 none .. 1 a full cover)\r\nglobal uniform float snow_cover;\r\n// the roofed tiles near the camera (rain.gd): r = the height under which a surface is indoors, so it gets no snow\r\nglobal uniform sampler2D snow_shelter;\r\nglobal uniform vec4 snow_shelter_rect;           // xy: the mask's corner in the world (x, z), z: its size in tiles (0: no mask)\r\n// Shared indoor shelter for wet surfaces. Roof tops keep weather; surfaces below them stay dry.\r\nfloat weather_exposure(vec3 w) {\r\n\tint n = int(snow_shelter_rect.z);\r\n\tivec2 t = ivec2(floor(w.xz - snow_shelter_rect.xy));\r\n\tfor (int x = -1; x <= 1; x++) {\r\n\t\tfor (int z = -1; z <= 1; z++) {\r\n\t\t\tivec2 q = t + ivec2(x, z);\r\n\t\t\tif (q.x >= 0 && q.y >= 0 && q.x < n && q.y < n) {\r\n\t\t\t\tfloat top = texelFetch(snow_shelter, q, 0).r - (x == 0 && z == 0 ? 0.25 : 1.0);\r\n\t\t\t\tif (w.y < top) { return 0.0; }\r\n\t\t\t}\r\n\t\t}\r\n\t}\r\n\treturn 1.0;\r\n}\r\nconst vec3 SNOW_COL = vec3(0.66, 0.70, 0.76);\r\nfloat snow_hash(vec2 p) {\r\n\tp = mod(p, 256.0);                         // (world coordinates are large: kept small so the hash keeps its precision)\r\n\tvec3 p3 = fract(vec3(p.xyx) * 0.1031);\r\n\tp3 += dot(p3, p3.yzx + 33.33);\r\n\treturn fract((p3.x + p3.y) * p3.z);\r\n}\r\n// smooth noise, about one bump per unit of p: one fetch of the cloud noise (a seamless fractal texture), far cheaper than computing it\r\nfloat snow_noise(vec2 p) {\r\n\treturn texture(cloud_noise, p * 0.16).r;\r\n}\r\n// up: the world normal's y (flat ground 1, a wall 0); w: the world position (tiles). Patchy at a light cover, closed at a full one.\r\n// Nothing indoors: a surface under a roof (below the shelter height, a little lower so the roof itself still gets its snow).\r\nfloat snow_amount(float up, vec3 w) {\r\n\tif (snow_cover <= 0.001) {\r\n\t\treturn 0.0;\r\n\t}\r\n\tvec2 p = w.xz;\r\n\tfloat n = snow_noise(p * 0.45) * 0.6 + snow_noise(p * 2.3) * 0.4;    // (read before the shelter test: textures want uniform control flow)\r\n\t// Steep faces have zero slope weight. Keep the mipmapped noise reads above\r\n\t// uniform, then skip the 16 shelter fetches on walls and undersides.\r\n\tif (up <= 0.45) {\r\n\t\treturn 0.0;\r\n\t}\r\n\t// A tile is sheltered when it or one of its eight neighbours is roofed above this height (as the rain's sheltered(): ground under a\r\n\t// roof's overhang stays clear, the Grand Exchange's arches). That is decided at the four nearest tile centres and blended between them,\r\n\t// so the snow's edge runs smoothly along a diagonal wall instead of stepping tile by tile (player report 2026-11-29). The 4 x 4 tiles\r\n\t// round the point give all four tiles' eight neighbours: 16 reads.\r\n\tint sz = int(snow_shelter_rect.z);\r\n\tvec2 g = vec2(w.x - snow_shelter_rect.x, w.z - snow_shelter_rect.y) - 0.5;\r\n\tivec2 b = ivec2(floor(g));\r\n\tvec2 f = fract(g);\r\n\tfloat hv[16];\r\n\tfor (int i = 0; i < 4; i++) {\r\n\t\tfor (int j = 0; j < 4; j++) {\r\n\t\t\tivec2 q = b + ivec2(i - 1, j - 1);\r\n\t\t\thv[i * 4 + j] = (q.x >= 0 && q.y >= 0 && q.x < sz && q.y < sz) ? texelFetch(snow_shelter, q, 0).r : -1.0e9;\r\n\t\t}\r\n\t}\r\n\t// (the tile's own roof shelters up to just under it, so the roof keeps its snow; a neighbour's only what lies well below it, the ground\r\n\t// under the overhang, never the roof's own sloping edge, which came out as a row of snow triangles)\r\n\tfloat s[4];\r\n\tfor (int a = 0; a < 2; a++) {\r\n\t\tfor (int c = 0; c < 2; c++) {\r\n\t\t\tfloat top = hv[(a + 1) * 4 + c + 1] - 0.25;\r\n\t\t\tfor (int i = a; i < a + 3; i++) {\r\n\t\t\t\tfor (int j = c; j < c + 3; j++) {\r\n\t\t\t\t\ttop = max(top, hv[i * 4 + j] - 1.0);\r\n\t\t\t\t}\r\n\t\t\t}\r\n\t\t\ts[a * 2 + c] = w.y < top ? 1.0 : 0.0;\r\n\t\t}\r\n\t}\r\n\tfloat sheltered = mix(mix(s[0], s[2], f.x), mix(s[1], s[3], f.x), f.y);\r\n\t// a soft, uneven edge where the snow meets a sheltered stretch, never a ruled tile line (user, 2026-12-08); the noise is nothing where\r\n\t// the shelter is whole or absent, so no snow creeps indoors\r\n\tsheltered = clamp(sheltered + (n - 0.5) * 1.6 * sheltered * (1.0 - sheltered), 0.0, 1.0);\r\n\tfloat slope = smoothstep(0.45, 0.8, up);\r\n\treturn slope * smoothstep(0.0, 0.2, snow_cover * 1.3 + n * 0.5 - 0.62) * (1.0 - smoothstep(0.2, 0.8, sheltered));\r\n}\r\n// footprints in the snow (snow_prints.gd): each texel holds the time its print was made, on the prints' own clock `snow_time`\r\nglobal uniform sampler2D snow_prints;\r\nglobal uniform vec4 snow_prints_rect;            // xy: the texture's corner in the world (x, z), z: its size in tiles, w: texels a tile\r\nglobal uniform float snow_time;\r\nfloat snow_print_at(ivec2 i) {\r\n\tfloat age = snow_time - texelFetch(snow_prints, i, 0).r;\r\n\treturn 1.0 - smoothstep(30.0, 120.0, age);    // fresh for half a minute, gone after two (sooner while it snows)\r\n}\r\n// how deep a print is here (0..1), smoothed between texels; fades out toward the texture's edge\r\nfloat snow_print(vec3 w) {\r\n\tif (snow_prints_rect.z < 0.5 || snow_cover <= 0.001) {\r\n\t\treturn 0.0;\r\n\t}\r\n\tfloat n = snow_prints_rect.z * snow_prints_rect.w;\r\n\tvec2 q = (w.xz - snow_prints_rect.xy) * snow_prints_rect.w - 0.5;\r\n\tif (q.x < 0.0 || q.y < 0.0 || q.x >= n - 1.0 || q.y >= n - 1.0) {\r\n\t\treturn 0.0;\r\n\t}\r\n\tivec2 i = ivec2(floor(q));\r\n\tvec2 f = q - floor(q);\r\n\tfloat a = mix(snow_print_at(i), snow_print_at(i + ivec2(1, 0)), f.x);\r\n\tfloat b = mix(snow_print_at(i + ivec2(0, 1)), snow_print_at(i + ivec2(1, 1)), f.x);\r\n\tvec2 edge = min(q, vec2(n - 1.0) - q) / snow_prints_rect.w;          // tiles to the nearest edge\r\n\treturn mix(a, b, f.y) * smoothstep(0.5, 3.0, min(edge.x, edge.y));\r\n}\r\n// the snow's own relief: broad drifts and soft lumps (height in 0..1). Kept to low rates: the noise is a 512 px texture, so faster\r\n// reads (a \"fine crust\" at p * 6.5) repeated every tile or so and stepped in its 8-bit values, a blotchy grain (player report 2026-12-01)\r\nfloat snow_height(vec2 p) {\r\n\treturn snow_noise(p * 0.12) * 0.6 + snow_noise(p * 0.37 + 3.1) * 0.4;\r\n}\r\n// the lit surface of the snow: the view-space normal bent by the relief, as far as the snow covers (sn)\r\nvec3 snow_bend(vec3 view_normal, vec2 p, float sn, mat4 view) {\r\n\tif (snow_cover <= 0.001) {                     // (a uniform test: the texture reads below need the whole pixel quad)\r\n\t\treturn view_normal;\r\n\t}\r\n\tfloat e = 0.25;                                // (wide enough to step over the texture's 8-bit levels)\r\n\tfloat h = snow_height(p);\r\n\tvec2 g = vec2(snow_height(p + vec2(e, 0.0)) - h, snow_height(p + vec2(0.0, e)) - h) / e;\r\n\tvec3 wn_snow = normalize(vec3(-g.x * 0.3, 1.0, -g.y * 0.3));    // (gentle: under the low winter moon a small tilt is a big change in light)\r\n\treturn normalize(mix(view_normal, (view * vec4(wn_snow, 0.0)).xyz, sn));\r\n}\r\n// the odd crystal that catches the sun\r\nfloat snow_glint(vec2 p) {\r\n\tvec2 q = floor(p * 14.0);\r\n\treturn step(0.985, snow_hash(q + 0.37));\r\n}\r\n\r\n// rings spreading from random points of a world grid (two layers at different scales, so no grid shows): xy = slope of the water\r\n// surface, z = ring height\r\nvec3 rain_rings(vec2 p) {\r\n\tvec3 acc = vec3(0.0);\r\n\tfor (int i = 0; i < 2; i++) {\r\n\t\tvec2 q = p * (1.55 + float(i) * 0.95) + vec2(float(i) * 17.3, float(i) * 9.1);\r\n\t\tvec2 cell = floor(q);\r\n\t\tvec2 f = fract(q) - 0.5;\r\n\t\tfloat h = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);\r\n\t\tfloat h2 = fract(sin(dot(cell, vec2(269.5, 183.3))) * 43758.5453);\r\n\t\tvec2 d = f - (vec2(h, h2) - 0.5) * 0.45;\r\n\t\tfloat t = fract(rain_time * (0.55 + 0.45 * h) + h2 * 7.0);\r\n\t\tfloat r = length(d);\r\n\t\tfloat x = r - t * 0.5;\r\n\t\tfloat fade = (1.0 - t) * (1.0 - t);\r\n\t\tfloat g = exp(-x * x * 150.0);\r\n\t\tfloat a = x * 46.0;\r\n\t\tfloat height = cos(a) * g * fade;\r\n\t\tfloat slope = (-46.0 * sin(a) * g - 300.0 * x * cos(a) * g) * fade;\r\n\t\tacc += vec3(d / max(r, 0.001) * slope * 0.016, height);\r\n\t}\r\n\treturn acc;\r\n}\r\n"

































































































































































































const ATLAS_UNIFORMS: = "\r\nuniform sampler2D ground_tex : filter_linear, repeat_disable;     // rgb = ground colour (sRGB), a = ground height; 1 texel / tile corner\r\nuniform sampler2D grass_mask : filter_linear, repeat_disable;     // r: 1 where grass grows, g: 1 in towns (near roofs); 2 texels / tile\r\nuniform vec2 atlas_origin = vec2(0.0);                             // (east, north) of the window's south-west corner\r\nuniform float atlas_tiles = 320.0;\r\n"






const TERRAIN_SHADER: = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float variation = 1.0;
uniform float grass_on = 1.0;
// detail for the ground OSRS leaves as flat colour: cache textures used as brightness only, so the map's colours are kept
uniform sampler2D path_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;    // grey ground: roads, paths, yards
uniform sampler2D rock_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;    // grey ground on slopes: cliffs
uniform sampler2D cobble_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;  // grey flat ground in towns
uniform sampler2D dirt_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;    // brown ground: soil, mud, tracks
uniform vec4 detail_mean = vec4(0.5);         // average brightness of path, rock, dirt, cobble (the detail neither darkens nor lightens)
uniform float detail = 1.0;
varying vec3 wp;
varying vec3 wn;
""" + ATLAS_UNIFORMS + COMMON + "\r\nvoid vertex() {\r\n\twp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\r\n\twn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);\r\n}\r\n\r\nfloat lum(vec3 c) {\r\n\treturn dot(c, vec3(0.34, 0.45, 0.21));\r\n}\r\n\r\n// two rotated scales of a texture, so the repeat is hard to spot on a long road\r\nfloat detail_of(sampler2D t, vec2 uv, float mean) {\r\n\tfloat a = lum(texture(t, uv).rgb);\r\n\tfloat b = lum(texture(t, vec2(uv.y, -uv.x) * 0.37 + 0.31).rgb);\r\n\treturn (a * 0.7 + b * 0.3) / max(mean, 0.05);\r\n}\r\n\r\nvoid fragment() {\r\n\tfloat wet = rain_wet * (rain_wet > 0.001 && FRONT_FACING ? weather_exposure(wp) : 0.0);\r\n\tvec3 c = to_linear(COLOR.rgb);\r\n\tif (!FRONT_FACING) { NORMAL = -NORMAL; }\r\n\tfloat big = texture(noise, wp.xz * 0.017).r - 0.5;          // meadow-sized patches\r\n\tfloat mid = texture(noise, wp.xz * 0.11 + 0.37).r - 0.5;    // a few tiles\r\n\tfloat fine = texture(noise, wp.xz * 0.83 + 0.71).r - 0.5;   // grain\r\n\tfloat grassy = smoothstep(0.01, 0.07, c.g - max(c.r, c.b));\r\n\tfloat v = big * 0.20 + mid * 0.13 + fine * (0.05 + 0.07 * grassy);\r\n\tc *= 1.0 + v * variation * (0.5 + 0.5 * grassy);\r\n\t// grass leans a little yellow in the bright patches and a little blue-green in the dark ones\r\n\tc = mix(c, c * vec3(1.10, 1.02, 0.80), grassy * clamp(big * 2.2, 0.0, 1.0) * 0.5 * variation);\r\n\tc = mix(c, c * vec3(0.88, 1.0, 1.06), grassy * clamp(-big * 2.2, 0.0, 1.0) * 0.5 * variation);\r\n\t// the soil between the blades is darker than the lawn seen from above\r\n\tvec2 mk = texture(grass_mask, (vec2(wp.x, -wp.z) - atlas_origin) / atlas_tiles).rg;\r\n\tfloat m = mk.r;\r\n\tc *= 1.0 - 0.30 * smoothstep(0.45, 0.8, m) * grass_on;\r\n\t// which kind of bare ground is this? grey = stone (paths when flat, rock when steep), brown = soil\r\n\tfloat mx = max(COLOR.r, max(COLOR.g, COLOR.b));\r\n\tfloat mn = min(COLOR.r, min(COLOR.g, COLOR.b));\r\n\tfloat sat = (mx - mn) / max(mx, 0.001);\r\n\tfloat grey = 1.0 - smoothstep(0.12, 0.26, sat);\r\n\tfloat brown = smoothstep(0.22, 0.42, sat) * step(COLOR.g, COLOR.r) * step(COLOR.b, COLOR.g) * (1.0 - grassy);\r\n#ifdef PHONE\r\n\t// (a phone: one look-up for roads and one for town cobbles; no rock or soil detail, relief, snow or puddles)\r\n\tfloat d_p = lum(texture(path_tex, wp.xz * 0.45).rgb) / max(detail_mean.x, 0.05);\r\n\tfloat d_c = mix(1.0, lum(texture(cobble_tex, wp.xz * 0.7).rgb) / max(detail_mean.w, 0.05), 0.62);\r\n\tfloat near = 1.0 - smoothstep(40.0, 90.0, -VERTEX.z);\r\n\tc *= mix(1.0, mix(d_p, d_c, smoothstep(0.35, 0.65, mk.g)), 0.85 * detail * near * grey);\r\n\tALBEDO = c * cloud_shade(wp.xz) * mix(1.0, 0.62, wet);\r\n\tROUGHNESS = 0.96;\r\n\tSPECULAR = 0.25;\r\n#else\r\n\tfloat steep = 1.0 - smoothstep(0.80, 0.93, abs(wn.y));\r\n\tfloat d_path = detail_of(path_tex, wp.xz * 0.45, detail_mean.x);\r\n\t// town streets and yards are cobbled; out in the country the same grey ground stays a gravel road\r\n\tfloat town = smoothstep(0.35, 0.65, mk.g);\r\n\tfloat d_cobble = mix(1.0, lum(texture(cobble_tex, wp.xz * 0.7).rgb) / max(detail_mean.w, 0.05), 0.62);   // softened: gaps not black\r\n\td_path = mix(d_path, d_cobble, town);\r\n\tfloat d_rock = detail_of(rock_tex, vec2(wp.x + wp.z, wp.y * 1.4) * 0.3, detail_mean.y);\r\n\tfloat d_dirt = detail_of(dirt_tex, wp.xz * 0.38, detail_mean.z);\r\n\tfloat d = mix(1.0, mix(d_path, d_rock, steep), grey);\r\n\td = mix(d, d_dirt, brown);\r\n\tfloat near = 1.0 - smoothstep(40.0, 90.0, -VERTEX.z);      // fades out in the distance (no shimmer, no visible tiling)\r\n\tfloat k = detail * near;\r\n\tc *= mix(1.0, d, 0.85 * k);\r\n\t// relief from the same brightness (see SURFACE_SHADER): stones stand proud of the gaps between them\r\n\tvec3 sp = dFdx(VERTEX);\r\n\tvec3 tp = dFdy(VERTEX);\r\n\tvec3 n = normalize(NORMAL);\r\n\tvec3 r1 = cross(tp, n);\r\n\tvec3 r2 = cross(n, sp);\r\n\tfloat det = dot(sp, r1);\r\n\tvec3 grad = sign(det) * (dFdx(d) * r1 + dFdy(d) * r2);\r\n\tNORMAL = normalize(abs(det) * n - grad * 0.012 * k * max(grey, brown));\r\n\tfloat sn = snow_amount(wn.y * (FRONT_FACING ? 1.0 : -1.0), wp);\r\n\tc = mix(c, SNOW_COL * (0.95 + 0.06 * snow_height(wp.xz)), sn);\r\n\tNORMAL = snow_bend(NORMAL, wp.xz, sn, VIEW_MATRIX);\r\n\tfloat pk = snow_print(wp) * sn;                                // footprints: a shaded hollow pressed into the snow\r\n\tc *= mix(vec3(1.0), vec3(0.72, 0.77, 0.90), pk);\r\n\tNORMAL = normalize(NORMAL * abs(det) + sign(det) * (dFdx(pk) * r1 + dFdy(pk) * r2) * 0.035);\r\n\tfloat gl = snow_glint(wp.xz) * sn * (1.0 - pk);\r\n\tALBEDO = c * cloud_shade(wp.xz);\r\n\tROUGHNESS = mix(mix(0.96, 0.75, sn), 0.12, gl);\r\n\tSPECULAR = mix(mix(0.25, 0.4, sn), 1.0, gl);\r\n\t// rain: wet ground is darker and glossy; flat ground collects puddles that mirror the sky and ring where the drops land\r\n\tif (wet > 0.01) {\r\n\t\tfloat flat_k = smoothstep(0.88, 0.97, wn.y);\r\n\t\tfloat pn = texture(noise, wp.xz * 0.05 + 0.13).r * 0.7 + texture(noise, wp.xz * 0.21 + 0.5).r * 0.3;\r\n\t\tfloat puddle = smoothstep(0.52, 0.60, pn + (wet - 0.6) * 0.10) * flat_k * (1.0 - 0.85 * smoothstep(0.35, 0.8, m))\r\n\t\t\t* smoothstep(0.35, 0.9, wet);\r\n\t\tfloat nearr = 1.0 - smoothstep(25.0, 55.0, -VERTEX.z);\r\n\t\tvec3 rr = rain_rings(wp.xz);\r\n\t\tNORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(rr.x, 0.0, rr.y, 0.0)).xyz * (0.3 + 0.7 * puddle) * nearr * flat_k * wet);\r\n\t\tALBEDO *= mix(1.0, 0.62, wet) * mix(1.0, 0.62, puddle);\r\n\t\tROUGHNESS = mix(mix(ROUGHNESS, 0.45, wet * 0.6), 0.05, puddle);\r\n\t\tSPECULAR = mix(mix(SPECULAR, 0.45, wet * 0.5), 1.0, puddle);\r\n\t\tMETALLIC = puddle * 0.5;\r\n\t}\r\n#endif\r\n}\r\n"



































































































const GRASS_SHADER: = """
shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float wind = 1.0;
uniform float spacing = 0.25;
uniform float inner = 0.0;                    // tufts closer than this are left to the denser grid
uniform float outer = 16.0;                   // tufts shrink away toward this distance
uniform float blade_scale = 1.0;
uniform vec3 centre = vec3(0.0);              // the player (the grids are centred here)
varying float hgt;
varying vec3 ground;
varying vec2 rnd;
varying vec3 wpos;
""" + ATLAS_UNIFORMS + COMMON + "\r\nvec2 hash22(vec2 p) {\r\n\tvec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));\r\n\tq += dot(q, q.yzx + 33.33);\r\n\treturn fract((q.xx + q.yz) * q.zy);\r\n}\r\n\r\nvoid vertex() {\r\n\thgt = UV.y;\r\n\tvec3 inst = MODEL_MATRIX[3].xyz;                      // where this tuft sits on its grid\r\n\tvec3 local = VERTEX - inst;\r\n\t// the grid slides with the player in whole cells; each world cell always grows the same tuft\r\n\tvec2 cell = floor(inst.xz / spacing + 0.5);\r\n\trnd = hash22(cell);\r\n\tvec2 xz = (cell + rnd - 0.5) * spacing;\r\n\tvec2 en = vec2(xz.x, -xz.y);\r\n\tvec4 g = texture(ground_tex, (en - atlas_origin + 0.5) / atlas_tiles);\r\n\tfloat m = texture(grass_mask, (en - atlas_origin) / atlas_tiles).r;\r\n\tground = g.rgb;\r\n\tfloat dist = distance(xz, centre.xz);\r\n\tfloat fade = 1.0 - smoothstep(outer * 0.72, outer, dist);\r\n\tif (inner > 0.0) { fade *= smoothstep(inner - 3.0, inner, dist); }\r\n\t// taller in some patches, shorter in others; never onto paths, floors, sand\r\n\tfloat patch = texture(noise, xz * 0.045).r;\r\n\tfloat tall = (0.6 + patch * 0.7) * (0.8 + rnd.y * 0.4);\r\n\tfloat s = smoothstep(0.55, 0.85, m) * fade;\r\n\tfloat ang = rnd.x * 6.2832;\r\n\tfloat ca = cos(ang);\r\n\tfloat sa = sin(ang);\r\n\tlocal.xz = vec2(local.x * ca - local.z * sa, local.x * sa + local.z * ca);\r\n\tlocal *= vec3(blade_scale, blade_scale * tall, blade_scale) * step(0.02, s) * mix(0.5, 1.0, s);\r\n\t// wind: slow sway plus gusts rolling across the lawn\r\n\tfloat ph = xz.x * 0.35 + xz.y * 0.27;\r\n\tfloat gust = texture(noise, xz * 0.012 + vec2(TIME * 0.035, TIME * 0.02)).r;\r\n\tfloat sway = sin(TIME * 1.5 + ph) * 0.6 + sin(TIME * 2.7 + ph * 1.7) * 0.25;\r\n\tfloat bend = (0.3 + gust * 1.4) * wind * hgt * hgt * local.y / max(hgt, 0.05);\r\n\tlocal.x += (sway * 0.22 + 0.16) * bend;\r\n\tlocal.z += cos(TIME * 1.2 + ph * 0.8) * 0.12 * bend;\r\n\t// the grass parts around the player's feet\r\n\tvec2 away = xz - centre.xz;\r\n\tfloat near = 1.0 - smoothstep(0.2, 0.9, length(away));\r\n\tlocal.xz += normalize(away + vec2(0.001)) * near * 0.35 * local.y / max(hgt, 0.05);\r\n\tlocal.y *= 1.0 - near * 0.45;\r\n\tlocal.y *= 1.0 - snow_print(vec3(xz.x, 0.0, xz.y)) * 0.85;     // (winter: trodden flat in a footprint, so the print shows)\r\n\twpos = vec3(xz.x, g.a - 0.015, xz.y) + local;\r\n\tVERTEX = wpos;\r\n\tNORMAL = vec3(0.0, 1.0, 0.0);\r\n}\r\n\r\nvoid fragment() {\r\n\tvec3 base = to_linear(ground);\r\n\t// the same patchiness as the terrain shader so the carpet and the bare ground agree\r\n\tfloat big = texture(noise, wpos.xz * 0.017).r - 0.5;\r\n\tbase *= 1.0 + big * 0.22;\r\n\tbase = mix(base, base * vec3(1.10, 1.02, 0.80), clamp(big * 2.2, 0.0, 1.0) * 0.5);\r\n\tbase = mix(base, base * vec3(0.88, 1.0, 1.06), clamp(-big * 2.2, 0.0, 1.0) * 0.5);\r\n\tbase *= 0.86 + rnd.x * 0.28;                                   // every tuft a slightly different green\r\n\tvec3 tip = base * vec3(1.42, 1.34, 0.92) + vec3(0.025, 0.035, 0.0);\r\n#if CURRENT_RENDERER == RENDERER_COMPATIBILITY\r\n\tfloat root_k = 0.78;      // (the OpenGL renderer, the browser's: no bounce light lifts the root, half was black between the blades)\r\n#else\r\n\tfloat root_k = 0.50;\r\n#endif\r\n\tvec3 c = mix(base * root_k, tip, smoothstep(0.0, 1.0, hgt));   // dark at the root (self shadow), sunlit at the tip\r\n\t// the odd wild flower\r\n\tif (rnd.y > 0.992 && hgt > 0.72) {\r\n\t\tc = mix(vec3(1.0, 0.95, 0.75), mix(vec3(1.0, 0.8, 0.15), vec3(0.45, 0.55, 1.0), step(0.5, rnd.x)), step(0.996, rnd.y));\r\n\t}\r\n\tc = mix(c, SNOW_COL * mix(0.8, 1.0, hgt), snow_amount(1.0, wpos) * 0.92);\r\n\tALBEDO = c * cloud_shade(wpos.xz);\r\n\tNORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);   // both sides of a blade are lit like the ground\r\n\tBACKLIGHT = c * 0.35 * hgt;                                    // sun shining through the blades\r\n\tROUGHNESS = 0.9;\r\n\tSPECULAR = 0.15;\r\n\t// rain: wet leaves and blades are darker\r\n\tALBEDO *= mix(1.0, 0.72, rain_wet);\r\n\tROUGHNESS = mix(ROUGHNESS, 0.6, rain_wet * 0.5);\r\n}\r\n"



















































































const HIDE: = "\r\nuniform sampler2D hide_mask : filter_nearest, repeat_disable;\r\nuniform bool hide_on = false;\r\nuniform int hide_width = 256;\r\nvec3 hide_apply(vec3 v, float id) {\r\n\tif (hide_on) {\r\n\t\tint i = int(id + 0.5);\r\n\t\tif (texelFetch(hide_mask, ivec2(i % hide_width, i / hide_width), 0).r < 0.5) {\r\n\t\t\treturn vec3(0.0);\r\n\t\t}\r\n\t}\r\n\treturn v;\r\n}\r\n"













const TREE_SHADER: = """
shader_type spatial;
render_mode cull_disabled@EXTRA@;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float wind = 1.0;
uniform sampler2D bark_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float bark_mean = 0.0;                 // 0 = no bark detail (the textured leaf / trunk variants)
instance uniform vec3 pivot = vec3(0.0);       // local position of the trunk base
instance uniform float tree_height = 3.0;
uniform bool tree_vertex = false;              // a batch of trees (map_batch.gd): each vertex carries its tree's pivot and height, CUSTOM1
// Detailed trees (proc_trees.gd): an instance of a generated tree has INSTANCE_CUSTOM = (its number in the hide mask, its height) and
// draws within proc_trees tiles of the camera (its near shape only; the cache tree is drawn past that); a cache tree it stands for has a
// negative height in its batch (world_pack._batch_add_tree) and folds away there. proc_cam: the camera, as the shadow pass sees another.
uniform float sparkle = 0.0;                   // > 0: magic tree sparkles (sparkle_tree_material): the texture scrolls down at this speed and twinkles
uniform bool proc_inst = false;
uniform bool proc_billboard = false;           // the Magic tree's stars (proc_trees._stars): each card turns to face the camera, UV2 = its corner's offset
global uniform float proc_trees;
global uniform vec3 proc_cam;
varying float crown;
varying vec3 op;
""" + COMMON + HIDE + "\r\nvoid vertex() {\r\n\tif (proc_billboard) {\r\n\t\tVERTEX += inverse(mat3(MODEL_MATRIX)) * (mat3(INV_VIEW_MATRIX) * vec3(UV2, 0.0));\r\n\t}\r\n\tvec3 pv = tree_vertex ? CUSTOM1.xyz : pivot;\r\n\tfloat th = tree_vertex ? CUSTOM1.w : tree_height;\r\n\tfloat hid = CUSTOM0.x;\r\n\tif (proc_inst) {\r\n\t\tpv = vec3(0.0);\r\n\t\tth = INSTANCE_CUSTOM.y;\r\n\t\thid = INSTANCE_CUSTOM.x;\r\n\t}\r\n\tbool stood_in = th < 0.0;\r\n\tth = abs(th);\r\n\tfloat h = clamp((VERTEX.y - pv.y) / max(th, 0.1), 0.0, 1.0);\r\n\tcrown = h;\r\n\top = VERTEX - pv;\r\n\tvec3 wpiv = (MODEL_MATRIX * vec4(pv, 1.0)).xyz;\r\n\tfloat ph = wpiv.x * 0.31 + wpiv.z * 0.27;\r\n\tfloat w = wind * h * h;\r\n\t// the crown leans slowly, the leaves shiver a little on top of that\r\n\tVERTEX.x += (sin(TIME * 0.8 + ph) * 0.045 + sin(TIME * 2.6 + VERTEX.z * 2.3 + ph) * 0.012) * w;\r\n\tVERTEX.z += (cos(TIME * 0.65 + ph * 1.3) * 0.035 + cos(TIME * 2.2 + VERTEX.x * 2.1 + ph) * 0.010) * w;\r\n\tfloat cd = length(wpiv - proc_cam);\r\n\tif (stood_in && cd < proc_trees) {\r\n\t\tVERTEX = vec3(0.0);\r\n\t}\r\n\tif (proc_inst && cd >= proc_trees) {\r\n\t\tVERTEX = vec3(0.0);\r\n\t}\r\n\tVERTEX = hide_apply(VERTEX, hid);\r\n}\r\n\r\nvoid fragment() {\r\n\tvec3 c = to_linear(COLOR.rgb);\r\n@TEX@\r\n\tfloat leafy = smoothstep(0.0, 0.06, c.g - max(c.r, c.b));\r\n\tc *= mix(1.0, 0.78 + 0.34 * crown, leafy);                  // crowns are darker underneath, brighter on top\r\n\tif (bark_mean > 0.0) {\r\n\t\t// trunks and branches are flat brown in the cache: wrap bark around them (brightness only, the colour stays)\r\n\t\tvec2 buv = vec2(atan(op.x, op.z) * 0.6, op.y * 0.55);\r\n\t\tfloat b = dot(texture(bark_tex, buv).rgb, vec3(0.34, 0.45, 0.21)) / bark_mean;\r\n\t\tc *= mix(1.0, b, 0.9 * (1.0 - leafy));\r\n\t}\r\n\tvec3 twp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;\r\n\tc = mix(c, SNOW_COL, snow_amount((INV_VIEW_MATRIX * vec4(normalize(NORMAL), 0.0)).y, twp) * 0.9);\r\n\tALBEDO = c;\r\n\tBACKLIGHT = c * 0.30 * leafy * (proc_inst ? 0.0 : 1.0);    // light through the leaves (not on the detailed trees: it flattens their rounded crowns)\r\n\tROUGHNESS = 0.95;\r\n\tSPECULAR = 0.2;\r\n\t// rain: wet leaves and blades are darker\r\n\tALBEDO *= mix(1.0, 0.72, rain_wet);\r\n\tROUGHNESS = mix(ROUGHNESS, 0.6, rain_wet * 0.5);\r\n}\r\n"
























































const PROP_SHADER: = """
shader_type spatial;
render_mode cull_disabled;
uniform float wind = 1.0;
varying float hgt;
varying float part;                           // 0 stem / leaf, 1 petal, 2 flower centre
varying vec3 petal;
varying vec3 wp;
""" + COMMON + "\r\nvoid vertex() {\r\n\thgt = UV.y;\r\n\tpart = UV.x;\r\n\tpetal = INSTANCE_CUSTOM.rgb;\r\n\twp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\r\n\t// shrink away with distance instead of popping\r\n\tfloat k = 1.0 - smoothstep(55.0, 75.0, length(wp - CAMERA_POSITION_WORLD));\r\n\tVERTEX *= k;\r\n\tfloat ph = wp.x * 0.41 + wp.z * 0.33;\r\n\tfloat sway = sin(TIME * 1.3 + ph) * 0.6 + sin(TIME * 2.3 + ph * 1.9) * 0.3;\r\n\tVERTEX.x += sway * 0.05 * wind * hgt * hgt;\r\n\tVERTEX.z += cos(TIME * 1.1 + ph) * 0.03 * wind * hgt * hgt;\r\n\tNORMAL = vec3(0.0, 1.0, 0.0);\r\n}\r\n\r\nvoid fragment() {\r\n\tvec3 green = to_linear(COLOR.rgb) * mix(0.55, 1.2, hgt);\r\n\tvec3 c = green;\r\n\tif (part > 1.5) {\r\n\t\tc = vec3(0.95, 0.62, 0.08);\r\n\t} else if (part > 0.5) {\r\n\t\tc = to_linear(petal);\r\n\t}\r\n\tc = mix(c, SNOW_COL, snow_amount(1.0, wp) * 0.85);\r\n\tALBEDO = c * cloud_shade(wp.xz);\r\n\tNORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);\r\n\tBACKLIGHT = c * 0.3;\r\n\tROUGHNESS = 0.9;\r\n\tSPECULAR = 0.15;\r\n\t// rain: wet leaves and blades are darker\r\n\tALBEDO *= mix(1.0, 0.72, rain_wet);\r\n\tROUGHNESS = mix(ROUGHNESS, 0.6, rain_wet * 0.5);\r\n}\r\n"



































const OBJECT_SHADER: = """
shader_type spatial;
render_mode cull_disabled; // Shell interiors draw both sides; paired faces retain native back-face culling.
// Models the cache leaves untextured (flat vertex colours): statues, rocks, bridges, fences, doors, crates, furniture.
// Their colour stays; a cache texture adds brightness detail, chosen per pixel by that colour: grey -> stone, orange-brown -> wood.
uniform sampler2D stone_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 detail_mean = vec2(0.5);
uniform float detail = 1.0;
uniform bool distance_detail_lod = true;
varying vec3 wp;
varying vec3 wn;
""" + COMMON + HIDE + "\r\nvoid vertex() {\r\n\twp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\r\n\twn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);\r\n\tVERTEX += decal_offset(wp, CAMERA_POSITION_WORLD, COLOR.a, 0.012);\r\n\tif (COLOR.a < 0.4) {\r\n\t\t// a flame (alpha 0.2 - 0.3 = 0.2 + 0.1 x metres above its base, instanced.gd): the tips lean and lick, the foot stays on the logs.\r\n\t\t// Each corner sits on its own phase, so the low-poly flame twists and flares instead of wobbling as one piece.\r\n\t\tfloat h = clamp((COLOR.a - 0.2) * 10.0, 0.0, 1.0);\r\n\t\tfloat ph = wp.x * 2.3 + wp.z * 1.9;\r\n\t\tfloat t = TIME;\r\n\t\tfloat lean = sin(t * 4.1 + ph) + 0.55 * sin(t * 9.3 + ph * 1.7);\r\n\t\tfloat lean2 = cos(t * 3.4 + ph * 1.3) + 0.55 * sin(t * 8.1 + ph * 2.1);\r\n\t\tfloat lick = 0.5 + 0.5 * sin(t * 7.2 + ph * 2.9) * sin(t * 3.1 + ph);\r\n\t\tVERTEX.x += lean * 0.08 * h;\r\n\t\tVERTEX.z += lean2 * 0.08 * h;\r\n\t\tVERTEX.y += (lick - 0.35) * 0.30 * h;\r\n\t}\r\n\tVERTEX = hide_apply(VERTEX, CUSTOM0.x);\r\n}\r\n\r\nfloat lum(vec3 c) {\r\n\treturn dot(c, vec3(0.34, 0.45, 0.21));\r\n}\r\n\r\n// the texture projected along the three world axes and blended by the face direction (the models carry no usable UVs)\r\nfloat triplanar(sampler2D t, vec3 p, vec3 w) {\r\n\treturn lum(texture(t, p.zy).rgb) * w.x + lum(texture(t, p.xz).rgb) * w.y + lum(texture(t, p.xy).rgb) * w.z;\r\n}\r\n\r\nvoid fragment() {\r\n\tfloat wet = rain_wet * (rain_wet > 0.001 && FRONT_FACING ? weather_exposure(wp) : 0.0);\r\n\tvec3 c = to_linear(COLOR.rgb);\r\n\tfloat mx = max(COLOR.r, max(COLOR.g, COLOR.b));\r\n\tif (!FRONT_FACING && paired_face(COLOR.a)) { discard; }\r\n\tif (!FRONT_FACING) { NORMAL = -NORMAL; }\r\n\tfloat mn = min(COLOR.r, min(COLOR.g, COLOR.b));\r\n\tfloat sat = (mx - mn) / max(mx, 0.001);\r\n\tfloat grey = 1.0 - smoothstep(0.12, 0.26, sat);\r\n\t// wood: orange-brown (red > green > blue, green between about half and 0.85 of red): not red cloth, not yellow straw\r\n\tfloat gr = COLOR.g / max(COLOR.r, 0.001);\r\n\tfloat wood = smoothstep(0.25, 0.42, sat) * step(COLOR.b, COLOR.g) * smoothstep(0.42, 0.5, gr) * (1.0 - smoothstep(0.82, 0.9, gr));\r\n#ifdef PHONE\r\n\tfloat sn = 0.0;\r\n#else\r\n\t// The relief is already exactly zero beyond 70 tiles. Keep a quad-sized guard before skipping its texture reads.\r\n\tif (!distance_detail_lod || -VERTEX.z < 74.0) {\r\n\tvec3 w = pow(abs(normalize(wn)), vec3(4.0));\r\n\tw /= (w.x + w.y + w.z);\r\n\tfloat d_stone = triplanar(stone_tex, wp * 0.55, w) / max(detail_mean.x, 0.05);\r\n\tfloat d_wood = triplanar(wood_tex, wp * 0.9, w) / max(detail_mean.y, 0.05);\r\n\tfloat d = mix(1.0, d_stone, grey);\r\n\td = mix(d, d_wood, wood);\r\n\tfloat near = 1.0 - smoothstep(30.0, 70.0, -VERTEX.z);\r\n\tfloat k = detail * near;\r\n\tc *= mix(1.0, d, mix(0.75, 0.45, wood) * k);\r\n\tvec3 sp = dFdx(VERTEX);\r\n\tvec3 tp = dFdy(VERTEX);\r\n\tvec3 n = normalize(NORMAL);\r\n\tvec3 r1 = cross(tp, n);\r\n\tvec3 r2 = cross(n, sp);\r\n\tfloat det = dot(sp, r1);\r\n\tvec3 grad = sign(det) * (dFdx(d) * r1 + dFdy(d) * r2);\r\n\tNORMAL = normalize(abs(det) * n - grad * 0.008 * k * max(grey, wood));\r\n\t}\r\n\tfloat sn = snow_amount(normalize(wn).y * (FRONT_FACING ? 1.0 : -1.0), wp) * step(0.6, COLOR.a); // no snow on undersides, lamp glass or flames\r\n\tc = mix(c, SNOW_COL * (0.95 + 0.06 * snow_height(wp.xz * 2.0)), sn);\r\n\tNORMAL = snow_bend(NORMAL, wp.xz * 2.0, sn * 0.7, VIEW_MATRIX);     // (a finer relief on roofs and ledges)\r\n#endif\r\n\tALBEDO = c;\r\n\tROUGHNESS = mix(0.93, 0.75, sn);\r\n\tSPECULAR = 0.35;\r\n\t// rain: soaked surfaces are darker and a little glossy\r\n\tALBEDO *= mix(1.0, 0.66, wet);\r\n\tROUGHNESS = mix(ROUGHNESS, 0.42, wet * 0.55);\r\n\tSPECULAR = mix(SPECULAR, 0.55, wet * 0.6);\r\n\t// lamp glass and flames (their vertex alpha marks them, see instanced.gd) glow, the more so the gloomier the weather\r\n\tif (COLOR.a < 0.6) {\r\n\t\tfloat flick = 1.0;\r\n\t\tif (COLOR.a < 0.4) {\r\n\t\t\tflick = 0.8 + 0.2 * sin(TIME * 11.0 + wp.x * 3.1 + wp.z * 2.3) * sin(TIME * 7.3 + wp.z * 1.7);\r\n\t\t}\r\n\t\t// a soft globe, not a flat disc: brightest where it faces the eye, a little dimmer and warmer toward the rim\r\n\t\tfloat facing = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);\r\n\t\tvec3 gc = to_linear(COLOR.rgb);\r\n\t\tgc = mix(gc * vec3(1.0, 0.78, 0.50), gc, pow(facing, 0.7));\r\n\t\tEMISSION = gc * (0.5 + 1.7 * light_glow) * mix(0.40, 1.0, pow(facing, 1.2)) * flick;\r\n\t\tALBEDO *= 0.35;\r\n\t}\r\n}\r\n"



























































































const SURFACE_SHADER: = """
shader_type spatial;
render_mode cull_disabled@EXTRA@;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float bump = 1.0;
uniform bool distance_detail_lod = true;
""" + COMMON + HIDE + "\r\nvarying vec3 surf_wn;                            // the face's own world normal: what faces up, whichever side the camera sees (the snow)\r\nvoid vertex() {\r\n\tsurf_wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;\r\n\tVERTEX += decal_offset((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD, COLOR.a, 0.012);\r\n\tVERTEX = hide_apply(VERTEX, CUSTOM0.x);\r\n}\r\n\r\nfloat height_of(vec2 uv) {\r\n\treturn dot(texture(tex, uv).rgb, vec3(0.34, 0.45, 0.21));\r\n}\r\n\r\nvoid fragment() {\r\n\tfloat wet = rain_wet * (rain_wet > 0.001 && FRONT_FACING ? weather_exposure((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz) : 0.0);\r\n\tvec4 t = texture(tex, UV);\r\n\tvec3 c = t.rgb * to_linear(COLOR.rgb);\r\n\tif (!FRONT_FACING && paired_face(COLOR.a)) { discard; }\r\n\tif (!FRONT_FACING) { NORMAL = -NORMAL; }\r\n@CUT@\r\n#ifdef PHONE\r\n\tALBEDO = c;\r\n\tROUGHNESS = 0.95;\r\n\tSPECULAR = 0.35;\r\n\tALBEDO *= mix(1.0, 0.66, wet);\r\n#else\r\n\t// relief from the texture itself: bright texels stand proud of dark ones (mortar lines, plank gaps, roof tile edges).\r\n\t// The meshes carry no tangents, so the normal is bent with screen-space derivatives instead of a tangent-space normal map\r\n\tvec3 n = normalize(NORMAL);\r\n\tfloat h0 = dot(t.rgb, vec3(0.34, 0.45, 0.21)); // reuse the base sample; its height also controls colour/roughness at distance\r\n\tvec3 sp = dFdx(VERTEX);\r\n\tvec3 tp = dFdy(VERTEX);\r\n\tvec3 r1 = cross(tp, n);\r\n\tvec3 r2 = cross(n, sp);\r\n\tfloat det = dot(sp, r1);\r\n\tif (!distance_detail_lod || -VERTEX.z < 49.0) { // existing relief fades fully out at 45; retain a derivative guard\r\n\tfloat hx = height_of(UV + dFdx(UV));\r\n\tfloat hy = height_of(UV + dFdy(UV));\r\n\tvec3 grad = sign(det) * ((hx - h0) * r1 + (hy - h0) * r2);\r\n\tfloat near = 1.0 - smoothstep(18.0, 45.0, -VERTEX.z);       // relief fades with distance (no shimmer far away)\r\n\tNORMAL = normalize(abs(det) * n - grad * 0.085 * bump * near);\r\n\t}\r\n\tvec3 swp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;\r\n\t// (as the objects' shader: the face's own normal, turned over for its back. The normal flipped above came out facing up on a textured\r\n\t// roof seen from inside, which was snowed on, player report 2026-12-05)\r\n\tfloat ssn = snow_amount(normalize(surf_wn).y * (FRONT_FACING ? 1.0 : -1.0), swp);\r\n\tc = mix(c, SNOW_COL * (0.95 + 0.06 * snow_height(swp.xz)), ssn);\r\n\tNORMAL = snow_bend(NORMAL, swp.xz, ssn, VIEW_MATRIX);\r\n\tfloat pk = snow_print(swp) * ssn;                              // footprints (as on the terrain)\r\n\tc *= mix(vec3(1.0), vec3(0.72, 0.77, 0.90), pk);\r\n\tNORMAL = normalize(NORMAL * abs(det) + sign(det) * (dFdx(pk) * r1 + dFdy(pk) * r2) * 0.035);\r\n\tALBEDO = c * mix(0.90 + 0.20 * h0, 1.0, ssn);              // a touch of depth in the crevices (snow fills them)\r\n\tROUGHNESS = mix(0.97, 0.80, h0);\r\n\tSPECULAR = 0.35;\r\n\t// rain: soaked surfaces are darker and a little glossy\r\n\tALBEDO *= mix(1.0, 0.66, wet);\r\n\tROUGHNESS = mix(ROUGHNESS, 0.42, wet * 0.55);\r\n\tSPECULAR = mix(SPECULAR, 0.55, wet * 0.6);\r\n#endif\r\n}\r\n"








































































const WATER_SHADER: = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform float wave_speed = 0.5;
uniform vec4 wave_a = vec4(1.0, 1.0, 0.20, 4.6);       // xy = direction, z = steepness, w = length (tiles)
uniform vec4 wave_b = vec4(1.0, 0.6, 0.16, 2.7);
uniform vec4 wave_c = vec4(1.0, 1.3, 0.12, 1.8);
uniform vec2 sampler_scale = vec2(0.22, 0.22);
uniform vec2 sampler_direction = vec2(0.05, 0.04);
uniform sampler2D uv_sampler : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 uv_sampler_scale = vec2(0.25, 0.25);
uniform float uv_sampler_strength = 0.04;
uniform sampler2D normalmap_a_sampler : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normalmap_b_sampler : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D foam_sampler : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float refraction = 0.09;
uniform vec3 color_deep : source_color = vec3(0.05, 0.25, 0.43);
uniform vec3 color_shallow : source_color = vec3(0.16, 0.64, 0.66);
uniform float beers_law = 0.70;
uniform float depth_offset = -0.35;
uniform float min_depth = 0.0;             // water on an object (a well, a trough, a fountain): no bed below, tinted as this deep (tiles)
uniform sampler2DArray caustic_sampler : filter_linear_mipmap, repeat_enable;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap;    // the cache's water colour
uniform vec2 scroll = vec2(0.0);           // the cache's texture animation: also the direction the water flows
uniform float murk = 0.0;                  // 1 = swamp / marsh water: green-brown, dull, hardly reflective
varying vec3 wp;
varying vec2 wuv;
varying vec2 shore_info;                   // x = distance to the bank in tiles, y = 1 when the mesh carries it (terrain water)
varying vec3 vtan;
varying vec3 vbin;
varying vec3 vnor;
""" + COMMON + "\r\nvec3 wave(vec4 parameter, vec2 position, float time, inout vec3 tangent, inout vec3 binormal) {\r\n\tfloat steep = parameter.z;\r\n\tfloat k = 6.28318530718 / parameter.w;\r\n\tfloat c = sqrt(9.8 / k);\r\n\tvec2 d = normalize(parameter.xy);\r\n\tfloat f = k * (dot(d, position) - c * time);\r\n\tfloat a = steep / k;\r\n\ttangent += normalize(vec3(1.0 - d.x * d.x * (steep * sin(f)), d.x * (steep * cos(f)), -d.x * d.y * (steep * sin(f))));\r\n\tbinormal += normalize(vec3(-d.x * d.y * (steep * sin(f)), d.y * (steep * cos(f)), 1.0 - d.y * d.y * (steep * sin(f))));\r\n\treturn vec3(d.x * (a * cos(f)), a * sin(f) * 0.25, d.y * (a * cos(f)));\r\n}\r\n\r\nvoid vertex() {\r\n\tfloat t = TIME * wave_speed;\r\n\tvec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\r\n\tfloat att = mix(0.35, smoothstep(0.0, 2.2, UV2.x), UV2.y);      // calm at the bank\r\n\tvec3 tang = vec3(0.0);\r\n\tvec3 bin = vec3(0.0);\r\n\t// each wave swells and calms on its own slow cycle that also drifts across the sea, so no stretch of water keeps the same sets\r\n\tvec4 pa = wave_a; pa.z *= 0.55 + 0.45 * sin(dot(wpos.xz, vec2(0.037, 0.021)) + t * 0.31);\r\n\tvec4 pb = wave_b; pb.z *= 0.55 + 0.45 * sin(dot(wpos.xz, vec2(-0.029, 0.043)) + t * 0.23 + 2.1);\r\n\tvec4 pc = wave_c; pc.z *= 0.50 + 0.50 * sin(dot(wpos.xz, vec2(0.052, -0.019)) + t * 0.47 + 4.0);\r\n\tvec4 pd = vec4(-0.7, 1.0, 0.10, 9.3); pd.z *= 0.45 + 0.55 * sin(dot(wpos.xz, vec2(0.017, 0.026)) + t * 0.15 + 1.3);\r\n\tvec4 pe = vec4(0.35, -1.0, 0.07, 13.7); pe.z *= 0.45 + 0.55 * sin(dot(wpos.xz, vec2(-0.013, 0.015)) + t * 0.11 + 5.2);\r\n\tvec3 off = wave(pa, wpos.xz, t, tang, bin);\r\n\toff += wave(pb, wpos.xz, t, tang, bin);\r\n\toff += wave(pc, wpos.xz, t, tang, bin);\r\n\toff += wave(pd, wpos.xz, t, tang, bin);\r\n\toff += wave(pe, wpos.xz, t, tang, bin);\r\n\ttang = normalize(mix(vec3(1.0, 0.0, 0.0), normalize(tang), att));\r\n\tbin = normalize(mix(vec3(0.0, 0.0, 1.0), normalize(bin), att));\r\n\tVERTEX += off * att;\r\n\tTANGENT = tang;\r\n\tBINORMAL = bin;\r\n\tNORMAL = normalize(cross(bin, tang));\r\n\tvtan = tang;\r\n\tvbin = bin;\r\n\tvnor = NORMAL;\r\n\twuv = wpos.xz * sampler_scale;\r\n\twp = wpos;\r\n\tshore_info = UV2;\r\n}\r\n\r\nvoid fragment() {\r\n\tvec2 uv_offset = sampler_direction * TIME + scroll * TIME * 1.5;\r\n\tvec2 shift = uv_sampler_strength * (texture(uv_sampler, wuv * uv_sampler_scale + uv_offset).rg * 2.0 - 1.0);\r\n\tvec2 uv = wuv + shift;\r\n\t// Each normal map is read twice at different scales, angles and drift, and the two reads are cross-faded by slow broad patches,\r\n\t// so the texture's repeat never lines up; the slopes then fade with distance instead of striping towards the horizon.\r\n\tvec2 pat = wp.xz * 0.011 + vec2(TIME * 0.0035, -TIME * 0.0025);\r\n\tfloat m1 = smoothstep(0.25, 0.75, texture(uv_sampler, pat).r);\r\n\tfloat m2 = smoothstep(0.25, 0.75, texture(uv_sampler, pat * 1.7 + 0.43).g);\r\n\tvec2 ra = vec2(uv.x * 0.8 + uv.y * 0.6, uv.y * 0.8 - uv.x * 0.6);\r\n\tvec2 rb = vec2(uv.x * 0.92 - uv.y * 0.39, uv.y * 0.92 + uv.x * 0.39);\r\n\tvec3 na = mix(texture(normalmap_a_sampler, uv - uv_offset * 2.0).rgb, texture(normalmap_a_sampler, ra * 0.63 + vec2(0.37, 0.11) + uv_offset * vec2(1.4, -1.1)).rgb, m1) * 2.0 - 1.0;\r\n\tvec3 nb = mix(texture(normalmap_b_sampler, uv + uv_offset).rgb, texture(normalmap_b_sampler, rb * 1.37 + vec2(0.71, 0.29) - uv_offset * vec2(0.8, 1.3)).rgb, m2) * 2.0 - 1.0;\r\n\t// a third, much larger swell read (a 5th of the detail's frequency) and a choppiness field: calm stretches and rough ones,\r\n\t// so the fine ripple no longer covers the sea at one even size and strength\r\n\tvec2 rc = vec2(uv.x * 0.57 + uv.y * 0.82, uv.y * 0.57 - uv.x * 0.82);\r\n\tvec3 nc = texture(normalmap_b_sampler, rc * 0.17 + vec2(TIME * 0.006, TIME * 0.004)).rgb * 2.0 - 1.0;\r\n\tfloat chop = mix(0.25, 1.3, smoothstep(0.30, 0.70, texture(uv_sampler, wp.xz * 0.0063 + vec2(0.17, 0.61) + vec2(-TIME * 0.0021, TIME * 0.0033)).r));\r\n\tvec3 normalmap = normalize(vec3((na.xy * 0.55 + nb.xy * 0.40) * chop + nc.xy * 0.75, na.z)) * 0.5 + 0.5;\r\n\tfloat dist_fade = smoothstep(18.0, 90.0, length(VERTEX));\r\n\r\n\t// refraction: the wave normal bends where the screen is sampled below the surface\r\n\tvec3 rn = normalmap * 2.0 - 1.0;\r\n\trn = normalize(vtan * rn.x + vbin * rn.y + vnor * rn.z);\r\n\tvec3 rv = normalize((VIEW_MATRIX * vec4(rn, 0.0)).xyz);\r\n\tfloat water_z = -VERTEX.z;\r\n\tvec2 ref_uv = SCREEN_UV + rv.xy * refraction * (1.0 - 0.5 * murk) / max(water_z, 1.0);\r\n\r\n\t// what is below: depth behind the surface (bed, bank, posts, hulls) along the refracted ray\r\n\tfloat depth_raw = texture(depth_tex, ref_uv).r;\r\n\tvec4 sv = INV_PROJECTION_MATRIX * vec4(ref_uv * 2.0 - 1.0, depth_raw, 1.0);\r\n\tvec3 spos = sv.xyz / sv.w;\r\n\tif (-spos.z < water_z - 0.02) {                          // something in front of the water: do not refract it in\r\n\t\tref_uv = SCREEN_UV;\r\n\t\tdepth_raw = texture(depth_tex, ref_uv).r;\r\n\t\tsv = INV_PROJECTION_MATRIX * vec4(ref_uv * 2.0 - 1.0, depth_raw, 1.0);\r\n\t\tspos = sv.xyz / sv.w;\r\n\t}\r\n\tfloat scene_z = -spos.z;\r\n\tif (depth_raw < 0.00001) { scene_z = water_z + 14.0; }  // nothing behind it (sky): deep water\r\n\tfloat diff = max(scene_z - water_z, min_depth);\r\n\tfloat depth_blend = clamp(1.0 - exp((diff + depth_offset) * -beers_law), 0.0, 1.0);\r\n\tfloat depth_pow = clamp(pow(depth_blend, 2.5), 0.0, 1.0);\r\n\r\n\tvec3 cache = texture(tex, UV + scroll * TIME).rgb * to_linear(COLOR.rgb);\r\n\tvec3 shallow = mix(color_shallow, cache, 0.25);\r\n\tvec3 deepc = mix(color_deep, cache * 0.3, 0.2);\r\n\tvec3 dye = mix(shallow, deepc, depth_pow);\r\n\tdye = mix(dye, vec3(0.12, 0.16, 0.07) + cache * 0.12, murk * 0.85);\r\n\tvec3 screen_color = textureLod(screen_tex, ref_uv, depth_pow * 2.5).rgb;\r\n\t// A thin layer is clear: multiplying by saturated shallow dye even at zero depth\r\n\t// turned brown hulls/posts green. Absorption increases with the water crossed.\r\n\tvec3 transmission = mix(vec3(1.0), dye, depth_blend);\r\n\tvec3 color = mix(screen_color * transmission, dye * 0.5, depth_pow * (0.5 + 0.4 * murk));\r\n\r\n\t// caustics on whatever lies below, from the 16 frame sprite sheet (a texture array), fading with depth\r\n\tvec3 below = (INV_VIEW_MATRIX * vec4(spos, 1.0)).xyz;\r\n\tfloat fr = mod(TIME * 14.0, 16.0);\r\n\tvec3 cuv = vec3(below.xz * 0.30, floor(fr));\r\n\tvec3 cuv2 = vec3(below.xz * 0.30, mod(floor(fr) + 1.0, 16.0));\r\n\tvec3 caus = mix(texture(caustic_sampler, cuv).rgb, texture(caustic_sampler, cuv2).rgb, fract(fr));\r\n\tcolor *= 1.0 + pow(caus.r, 1.5) * (1.0 - depth_blend) * 5.5 * (1.0 - murk);\r\n\r\n\t// foam: contact with banks / posts / hulls, plus surf lapping the bank\r\n\tfloat fnoise = texture(foam_sampler, uv * 3.0 - uv_offset).r;\r\n\tfloat contact = 1.0 - smoothstep(0.0, 0.30, diff);\r\n\tfloat lap = 0.55 + 0.45 * sin(TIME * 0.85 + fnoise * 7.0 + wp.x * 0.4);\r\n\tfloat surf = (1.0 - smoothstep(0.05, 0.28 + 0.45 * lap, shore_info.x)) * shore_info.y;\r\n\tfloat foam = clamp((contact * 0.40 + surf * 0.65) * clamp(pow(fnoise, 2.5) * 3.0, 0.0, 1.0), 0.0, 1.0) * (1.0 - murk * 0.5);\r\n\tcolor = mix(color, vec3(0.93, 0.97, 1.0), foam * 0.65);\r\n\r\n\tcolor *= 0.93 + 0.14 * m1 * (1.0 - m2 * 0.6) * depth_pow;      // broad lighter / darker patches in the open sea\r\n\tALBEDO = color * mix(1.0, cloud_shade(wp.xz), 0.7);\r\n\tMETALLIC = 0.1;\r\n\tROUGHNESS = 0.10 + murk * 0.45 + dist_fade * 0.12;\r\n\tSPECULAR = (0.30 + depth_pow * 0.55) * (1.0 - murk * 0.7);\r\n\tNORMAL_MAP = normalmap;\r\n\tNORMAL_MAP_DEPTH = 0.95 * (1.0 - 0.5 * murk) * (1.0 - 0.55 * dist_fade);\r\n}\r\n"




























































































































const WATER_SHADER_SIMPLE: = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ripple : repeat_enable, filter_linear_mipmap;      // a height field, sampled several times
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec2 scroll = vec2(0.0);           // the cache's texture animation (uv per second): also the direction the water flows
uniform float detail = 1.0;                // 1 = stylised, 2 = + second ripple layer
uniform float murk = 0.0;                  // 1 = swamp / marsh water: green-brown, dull, hardly reflective
uniform vec3 deep_tint : source_color = vec3(0.015, 0.10, 0.23);
uniform vec3 shallow_tint : source_color = vec3(0.09, 0.50, 0.47);
varying vec3 wp;
varying vec2 shore_info;                   // x = distance to the bank in tiles, y = 1 when the mesh carries it (terrain water)
""" + COMMON + "\r\nvoid vertex() {\r\n\twp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\r\n\tshore_info = UV2;\r\n}\r\n\r\nvec2 flow() {\r\n\treturn scroll * 1.8;\r\n}\r\n\r\nfloat height_at(vec2 q) {\r\n\tvec2 f = flow() * TIME;\r\n\tfloat a = texture(ripple, q * 0.21 + vec2(TIME * 0.018, TIME * 0.011) + f * 0.35).r;\r\n\tfloat b = texture(ripple, q * 0.47 + vec2(-TIME * 0.026, TIME * 0.019) + f * 0.6).r;\r\n\treturn a * 0.65 + b * 0.35 * step(1.5, detail) + a * 0.35 * (1.0 - step(1.5, detail));\r\n}\r\n\r\nvoid fragment() {\r\n\tvec3 base = texture(tex, UV + scroll * TIME).rgb * to_linear(COLOR.rgb);\r\n\r\n\t// how much water the view ray crosses: scene depth behind the surface (the bed, a bank, a post) minus the surface depth\r\n\tfloat sd = texture(depth_tex, SCREEN_UV).r;\r\n\tvec4 sv = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, sd, 1.0);\r\n\tfloat scene_z = -(sv.xyz / sv.w).z;\r\n\tfloat thick = max(scene_z - (-VERTEX.z), 0.0);\r\n\tif (sd < 0.00001) { thick = 9.0; }                       // nothing behind it (sky): treat as deep water\r\n\tfloat deep = smoothstep(0.1, 2.0, thick);\r\n\r\n\t// waves: ripples everywhere, a slow broad swell and stronger slopes where the water is deep\r\n\tfloat e = 0.12;\r\n\tfloat h0 = height_at(wp.xz);\r\n\tfloat hx = height_at(wp.xz + vec2(e, 0.0));\r\n\tfloat hz = height_at(wp.xz + vec2(0.0, e));\r\n\tfloat sw0 = texture(ripple, wp.xz * 0.075 + flow() * TIME * 0.2 + vec2(TIME * 0.006, 0.0)).r;\r\n\tfloat sw1 = texture(ripple, (wp.xz + vec2(e * 3.0, 0.0)) * 0.075 + flow() * TIME * 0.2 + vec2(TIME * 0.006, 0.0)).r;\r\n\tfloat sw2 = texture(ripple, (wp.xz + vec2(0.0, e * 3.0)) * 0.075 + flow() * TIME * 0.2 + vec2(TIME * 0.006, 0.0)).r;\r\n\tfloat k = mix(1.7, 3.0, deep) * (1.0 - 0.6 * murk);\r\n\tvec3 wn = normalize(vec3((h0 - hx) * k + (sw0 - sw1) * 1.6 * deep, 1.0, (h0 - hz) * k + (sw0 - sw2) * 1.6 * deep));\r\n\tNORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);\r\n\tfloat facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);\r\n\tfloat fresnel = pow(1.0 - facing, 4.0);\r\n\r\n\t// colour: clear green-turquoise shallows (the cache's colour shows), dark rich blue in the depths, murky when swampy\r\n\tvec3 shallow = mix(shallow_tint, base, 0.5);\r\n\tvec3 deepc = mix(deep_tint, base * 0.3, 0.3);\r\n\tvec3 c = mix(shallow, deepc, smoothstep(0.05, 1.9, thick));\r\n\tc = mix(c, vec3(0.13, 0.17, 0.07) + base * 0.15, murk * 0.85);\r\n\tc *= 0.85 + 0.30 * h0;                                    // lighter crests, darker troughs\r\n\t// foam: where the water meets a bank or something standing in it, and surf lapping the shore in waves\r\n\tfloat line = 1.0 - smoothstep(0.0, 0.10 + 0.10 * h0, thick);\r\n\tfloat surf_noise = height_at(wp.xz * 2.7 + 3.0);\r\n\tfloat lap = 0.55 + 0.45 * sin(TIME * 0.85 + surf_noise * 7.0 + wp.x * 0.4);\r\n\tfloat surf = (1.0 - smoothstep(0.05, 0.28 + 0.45 * lap, shore_info.x)) * shore_info.y * smoothstep(0.52, 0.80, surf_noise + 0.30 * lap);\r\n\tfloat foam = clamp(line * smoothstep(0.35, 0.8, h0 + 0.35 * surf_noise) * 0.8 + surf * 0.8, 0.0, 1.0) * (1.0 - murk * 0.5);\r\n\tc = mix(c, vec3(0.93, 0.97, 1.0), foam * 0.6);\r\n\tALBEDO = c * cloud_shade(wp.xz);\r\n\t// transparent in the shallows (the bed, caustics, legs, posts show through), nearly opaque in the depths and at a glance\r\n\tALPHA = clamp(mix(0.46, 0.93, deep) + fresnel * 0.30 + foam * 0.35 + murk * 0.35, 0.0, 0.98);\r\n\tROUGHNESS = (0.045 + 0.05 * (1.0 - step(1.5, detail))) + murk * 0.45;       // glassy: sky and sun glints in the waves\r\n\tSPECULAR = 0.8 * (1.0 - murk * 0.75);\r\n\tMETALLIC = 0.0;\r\n\tRIM = 0.0;\r\n}\r\n"


































































const WATER_BED_SHADER: = "\r\nshader_type spatial;\r\nrender_mode cull_disabled;\r\nuniform sampler2D ripple : repeat_enable, filter_linear_mipmap;\r\nvarying vec3 wp;\r\nvarying float shore;\r\nvoid vertex() {\r\n\twp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\r\n\tshore = UV2.x;\r\n}\r\nvoid fragment() {\r\n\tfloat dep = smoothstep(0.0, 5.0, shore);\r\n\tvec3 sand = vec3(0.36, 0.33, 0.24);\r\n\tvec3 silt = vec3(0.04, 0.10, 0.11);\r\n\tfloat mott = texture(ripple, wp.xz * 0.33).r;\r\n\tvec3 c = mix(sand, silt, dep) * (0.78 + 0.5 * mott);\r\n\tfloat c1 = texture(ripple, wp.xz * 0.85 + vec2(TIME * 0.035, TIME * 0.022)).r;\r\n\tfloat c2 = texture(ripple, wp.xz * 1.25 - vec2(TIME * 0.028, -TIME * 0.033)).r;\r\n\tfloat caustic = pow(clamp(1.0 - abs(c1 - c2) * 3.2, 0.0, 1.0), 5.0);\r\n\tEMISSION = vec3(0.70, 1.0, 0.92) * caustic * 0.05;\r\n\tALBEDO = c;\r\n\tROUGHNESS = 1.0;\r\n\tSPECULAR = 0.0;\r\n}\r\n"

























static var gfx
static var _noise: ImageTexture
static var _ripple: ImageTexture
static var _terrain_mat: ShaderMaterial
static var _tree_mats: = {}
static var _surface_mats: = {}
static var _surface_tex: = {}
static var _water_mats: Array = []
static var _tree_later: Array = []
static var _smooth_queue: Array = []


static var flags_for: Callable
static var roofs_for: Callable
static var _prop_queue: Array = []
static var _prop_nodes: Array = []
static var _prop_mat: ShaderMaterial
static var _flower_mesh: ArrayMesh
static var _weed_mesh: ArrayMesh


static var _grass_near: MultiMeshInstance3D
static var _grass_far: MultiMeshInstance3D
static var _grass_key: = ""
static var _blocks: = {}
static var _atlas_region: = Vector2i(-9999, -9999)
static var _atlas_dirty: = false
static var _ground_tex: ImageTexture
static var _mask_tex: ImageTexture






static var _shader_params: = {}

static func copy_material(src: ShaderMaterial) -> ShaderMaterial:
	var m: = ShaderMaterial.new()
	m.shader = src.shader
	m.render_priority = src.render_priority
	m.next_pass = src.next_pass
	if src.shader == null:
		return m
	var names: PackedStringArray = _shader_params.get(src.shader, PackedStringArray())
	if not _shader_params.has(src.shader):
		for u in src.shader.get_shader_uniform_list():
			names.append(String(u["name"]))
		_shader_params[src.shader] = names
	for n in names:
		var v = src.get_shader_parameter(n)
		if v != null:
			m.set_shader_parameter(n, v)
	return m







static var _snowy: = {}

static func snowy(m: Material) -> Material:
	if m == null or _snowy.has(m):
		return _snowy.get(m, m)
	var out: Material = m
	if m is BaseMaterial3D and OS.has_feature("web"):
		pass
	elif m is BaseMaterial3D:
		var b: = m as BaseMaterial3D
		if b.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and not b.emission_enabled and b.next_pass == null\
		and b.transparency in [BaseMaterial3D.TRANSPARENCY_DISABLED, BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR]:
			var c: = b.duplicate() as BaseMaterial3D
			var o: = _register(ShaderMaterial.new())
			o.shader = _shader(SNOW_OVER_SHADER.replace("@COMMON@", snow_common()))
			var cut: = b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and b.albedo_texture != null and not b.uv1_triplanar
			o.set_shader_parameter("cut", cut)
			if cut:
				o.set_shader_parameter("cut_tex", b.albedo_texture)
				o.set_shader_parameter("cut_uv", Vector4(b.uv1_scale.x, b.uv1_scale.y, b.uv1_offset.x, b.uv1_offset.y))
				o.set_shader_parameter("cut_at", b.alpha_scissor_threshold)
			c.next_pass = o
			out = c
	elif m is ShaderMaterial and (m as ShaderMaterial).shader != null:
		var code: = WebColour.code_of((m as ShaderMaterial).shader)
		var snow: = "" if code.contains("unshaded") or code.contains("cloud_noise") else snow_code(code)
		if snow != "" and snow != code:
			var c: = copy_material(m as ShaderMaterial)
			c.shader = _shader(snow)
			out = _register(c)
	_snowy[m] = out
	return out




const SNOW_OVER_SHADER: = "\r\nshader_type spatial;\r\nrender_mode blend_mix, depth_draw_never, cull_disabled;\r\nuniform bool cut = false;\r\nuniform sampler2D cut_tex : filter_linear_mipmap, repeat_enable;\r\nuniform vec4 cut_uv = vec4(1.0, 1.0, 0.0, 0.0);\r\nuniform float cut_at = 0.5;\r\n@COMMON@\r\nvarying vec3 snow_w;\r\nvarying vec3 snow_n;\r\nvoid vertex() {\r\n\tsnow_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\r\n\tsnow_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);\r\n\tvec3 to_cam = CAMERA_POSITION_WORLD - snow_w;\r\n\tfloat d = length(to_cam);\r\n\tVERTEX += inverse(mat3(MODEL_MATRIX)) * (to_cam / max(d, 0.001) * (0.004 + 0.0004 * d));\r\n}\r\nvoid fragment() {\r\n\tvec3 n = FRONT_FACING ? snow_n : -snow_n;\r\n\tfloat k = snow_amount(n.y, snow_w);\r\n\tfloat a = cut ? texture(cut_tex, UV * cut_uv.xy + cut_uv.zw).a : 1.0;\r\n\tALBEDO = SNOW_COL * (0.95 + 0.06 * snow_height(snow_w.xz));\r\n\tNORMAL = snow_bend(NORMAL, snow_w.xz, 1.0, VIEW_MATRIX);\r\n\tROUGHNESS = 0.8;\r\n\tif (k < 0.01 || a < cut_at) {\r\n\t\tdiscard;\r\n\t}\r\n\tALPHA = k;\r\n}\r\n"
































static func snow_code(code: String) -> String:
	var at: = code.find("void fragment() {")
	if at < 0 or code.contains("snow_amount("):
		return code
	var depth: = 0
	for i in range(code.find("{", at), code.length()):
		if code[i] == "{":
			depth += 1
		elif code[i] == "}":
			depth -= 1
			if depth == 0:
				return code.substr(0, at) + snow_common() + code.substr(at, i - at) + SNOW_TAIL + code.substr(i)
	return code



static func snow_common() -> String:
	var a: = COMMON.find("// ---- winter snow")
	return """uniform sampler2D cloud_noise : repeat_enable, filter_linear_mipmap;
""" + COMMON.substr(a, COMMON.find("// footprints") - a) + COMMON.substr(COMMON.find("// the snow's own relief"), COMMON.find("// the odd crystal") - COMMON.find("// the snow's own relief"))


const SNOW_TAIL: = "\r\n\t{\t// winter snow (world_fx.gd snowy): on what faces up, outdoors, as on the world's objects\r\n\t\tvec3 snow_w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;\r\n\t\tfloat snow_k = snow_amount((INV_VIEW_MATRIX * vec4(normalize(NORMAL), 0.0)).y, snow_w);\r\n\t\tALBEDO = mix(ALBEDO, SNOW_COL * (0.95 + 0.06 * snow_height(snow_w.xz)), snow_k);\r\n\t\tNORMAL = snow_bend(NORMAL, snow_w.xz, snow_k, VIEW_MATRIX);\r\n\t\tROUGHNESS = mix(ROUGHNESS, 0.8, snow_k);\r\n\t}\r\n"










static var _shaders: = {}




static func for_device(code: String) -> String:
	if not (OS.has_feature("android") or OS.get_environment("SKULL_PHONE_SHADERS") != "") or not code.contains("shader_type spatial;")\
	or code.contains("#define PHONE"):
		return code
	return code.replace("shader_type spatial;", "shader_type spatial;\n#define PHONE\n")




static func _shader(code: String) -> Shader:
	var s: Shader = _shaders.get(code)
	if s == null:
		s = Shader.new()
		var built: = for_device(code)
		if OS.has_feature("web"):


			built = built.replace("instance uniform", "uniform")
		if WebColour.on():
			built = built.replace("float root_k = 0.78;", "float root_k = 0.50;")
		WebColour.set_code(s, built)
		_shaders[code] = s
	return s


static func noise_tex() -> ImageTexture:
	if _noise == null:
		var n: = FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.02
		n.fractal_octaves = 4
		var img: = n.get_seamless_image(256, 256)
		img.generate_mipmaps()
		_noise = ImageTexture.create_from_image(img)
	return _noise





const ROOF_CUT_SIZE: = 128
const ROOF_CUT_HEAD: = "\r\nuniform sampler2D roof_cut_mask : filter_nearest, repeat_disable;\r\nuniform float roof_floor = 1.0;                  // the floor this copy is on (roof_variant): a setting, so every floor shares one shader\r\nglobal uniform float roof_cut_floor;             // the player's floor: floors above it are cut (huge: nothing is)\r\nglobal uniform vec4 roof_cut_rect;               // xy: the mask's corner in the world (x, z), z: its size in tiles\r\n\r\n"






const ROOF_CUT_TEST: = "\r\n\tbool roof_infill = @INFILL_TEST@;\r\n\t// Internal partitions are absent from every viewpoint; perimeter gables and roof bases keep only their exterior/top face.\r\n\tif (roof_infill && (COLOR.a > 0.915 || !FRONT_FACING)) { discard; }\r\n\tif (roof_floor > roof_cut_floor) {\r\n\t\tvec3 roof_w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;\r\n\t\tivec2 roof_t = ivec2(floor(vec2(roof_w.x - roof_cut_rect.x, roof_w.z - roof_cut_rect.y)));\r\n\t\tif (roof_t.x >= 0 && roof_t.y >= 0 && roof_t.x < int(roof_cut_rect.z) && roof_t.y < int(roof_cut_rect.z) && texelFetch(roof_cut_mask, roof_t, 0).r > 0.5) {\r\n\t\t\tdiscard;\r\n\t\t}\r\n\t}\r\n"











static var _roof_mats: = {}
static var roof_cut_tex: ImageTexture
static var _roof_img: Image
static var _cut_floor: = 1 << 20
static var _cut_origin: = Vector2i.ZERO


static func _roof_texture() -> ImageTexture:
	if roof_cut_tex == null:
		_roof_img = Image.create(ROOF_CUT_SIZE, ROOF_CUT_SIZE, false, Image.FORMAT_R8)
		roof_cut_tex = ImageTexture.create_from_image(_roof_img)
	return roof_cut_tex




static func roof_cut_code(code: String) -> String:

	var infill: = "COLOR.a > 0.901 && COLOR.a < 0.929" if code.contains("vec3 decal_offset(") else "false"
	return code.replace("void fragment() {", ROOF_CUT_HEAD + "void fragment() {" + ROOF_CUT_TEST.replace("@INFILL_TEST@", infill))



static func roof_variant(m: ShaderMaterial, level: int = 1) -> ShaderMaterial:
	var key: = [m, level]
	if _roof_mats.has(key):
		return _roof_mats[key]
	var code: String = WebColour.code_of(m.shader) if m.shader != null else ""
	if not code.contains("void fragment() {"):
		return m
	var v: = copy_material(m)
	v.shader = _shader(roof_cut_code(code))
	v.set_shader_parameter("roof_cut_mask", _roof_texture())
	v.set_shader_parameter("roof_floor", float(level))
	_register(v)
	_roof_mats[key] = v
	return v




static func roof_cut_set(tiles: Dictionary, cx: int, cy: int, y: float, level: int = 0) -> void :
	_roof_texture()
	_roof_img.fill(Color(0, 0, 0))
	var ox: = cx - ROOF_CUT_SIZE / 2
	var oy: = cy - ROOF_CUT_SIZE / 2
	for t in tiles:
		var px: int = (t as Vector2i).x - ox
		var pz: int = oy + ROOF_CUT_SIZE - 1 - (t as Vector2i).y
		if px >= 0 and pz >= 0 and px < ROOF_CUT_SIZE and pz < ROOF_CUT_SIZE:
			_roof_img.set_pixel(px, pz, Color(1, 0, 0))
	roof_cut_tex.update(_roof_img.duplicate())
	RenderingServer.global_shader_parameter_set("roof_cut_rect", Vector4(ox, - (oy + ROOF_CUT_SIZE), ROOF_CUT_SIZE, 0))
	RenderingServer.global_shader_parameter_set("roof_cut_y", y)
	RenderingServer.global_shader_parameter_set("roof_cut_floor", float(level))
	_cut_floor = level
	_cut_origin = Vector2i(ox, oy)


static func roof_cut_off() -> void :
	RenderingServer.global_shader_parameter_set("roof_cut_y", 1000000000.0)
	RenderingServer.global_shader_parameter_set("roof_cut_floor", 1000000000.0)
	_cut_floor = 1 << 20




static func roof_cut_hides(p: Vector3, level: int) -> bool:
	if level <= _cut_floor or _roof_img == null:
		return false
	var c: = int(floor(p.x)) - _cut_origin.x
	var r: = int(floor(p.z)) + _cut_origin.y + ROOF_CUT_SIZE
	return c >= 0 and r >= 0 and c < ROOF_CUT_SIZE and r < ROOF_CUT_SIZE and _roof_img.get_pixel(c, r).r > 0.5



static func _register(m: ShaderMaterial) -> ShaderMaterial:
	if gfx != null:
		gfx.track_clouds(m)
	return m


static func _wind() -> float:
	return float(gfx.p["wind_strength"]) if gfx != null else 1.0



const DETAIL_PATH: = 11
const DETAIL_ROCK: = 10
const DETAIL_DIRT: = 32
const DETAIL_BARK: = 23
const DETAIL_COBBLE: = 46
const DETAIL_STONE: = 11
const DETAIL_WOOD: = 16
const TOWN_RADIUS: = 5

static var _detail_cache: = {}



static func detail_texture(tid: int) -> Array:
	if _detail_cache.has(tid):
		return _detail_cache[tid]
	var pack: String = str(gfx.p.get("tex_pack", "tex_ai")) if gfx != null else "tex"
	var path: = preload("res://asset_path.gd").of("res://assets/%s/%d.png" % [pack, tid])
	if not FileAccess.file_exists(path):
		path = preload("res://asset_path.gd").of("res://assets/tex/%d.png" % tid)
	var out: Array = [null, 0.5]
	if FileAccess.file_exists(path):
		var img: = Image.load_from_file(path)
		var small: = img.duplicate() as Image
		small.resize(16, 16, Image.INTERPOLATE_BILINEAR)
		var total: = 0.0
		for y in 16:
			for x in 16:
				var c: = small.get_pixel(x, y).srgb_to_linear()
				total += c.r * 0.34 + c.g * 0.45 + c.b * 0.21
		img.generate_mipmaps()
		out = [ImageTexture.create_from_image(img), total / 256.0]
	_detail_cache[tid] = out
	return out


static func terrain_material() -> ShaderMaterial:
	if _terrain_mat == null:
		_terrain_mat = _register(ShaderMaterial.new())
		_terrain_mat.shader = _shader(TERRAIN_SHADER)
		_terrain_mat.set_shader_parameter("noise", noise_tex())
		var dp: = detail_texture(DETAIL_PATH)
		var dr: = detail_texture(DETAIL_ROCK)
		var dd: = detail_texture(DETAIL_DIRT)
		var dc: = detail_texture(DETAIL_COBBLE)
		_terrain_mat.set_shader_parameter("cobble_tex", dc[0] if dc[0] != null else dp[0])
		_terrain_mat.set_shader_parameter("path_tex", dp[0])
		_terrain_mat.set_shader_parameter("rock_tex", dr[0])
		_terrain_mat.set_shader_parameter("dirt_tex", dd[0])
		_terrain_mat.set_shader_parameter("detail_mean", Vector4(dp[1], dr[1], dd[1], dc[1] if dc[0] != null else dp[1]))
		_terrain_mat.set_shader_parameter("detail", 1.0 if dp[0] != null and dr[0] != null and dd[0] != null else 0.0)
		_push_atlas(_terrain_mat)
	return _terrain_mat



static var _object_mat: ShaderMaterial


static func object_material() -> ShaderMaterial:
	if _object_mat == null:
		_object_mat = ShaderMaterial.new()
		_object_mat.shader = _shader(OBJECT_SHADER)
		var st: = detail_texture(DETAIL_STONE)
		var wd: = detail_texture(DETAIL_WOOD)
		_object_mat.set_shader_parameter("stone_tex", st[0])
		_object_mat.set_shader_parameter("wood_tex", wd[0])
		_object_mat.set_shader_parameter("detail_mean", Vector2(st[1], wd[1]))
		_object_mat.set_shader_parameter("detail", 1.0 if st[0] != null and wd[0] != null else 0.0)
	return _object_mat






static func surface_code(cutout: bool) -> String:
	var cut: = "\tALPHA = t.a;\r\n\tALPHA_SCISSOR_THRESHOLD = 0.5;\r\n\tALPHA_ANTIALIASING_EDGE = 0.3;\r\n\tALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(tex, 0));"



	return SURFACE_SHADER.replace("@EXTRA@", ", alpha_to_coverage" if cutout else "").replace("@CUT@", cut if cutout else "")


static var _warm_task: = -1
static var _warm_out: Array = []




static func warm_shaders() -> void :
	if _warm_task != -1 or OS.has_feature("nothreads"):
		return
	var codes: Array = []
	for base in [surface_code(false), surface_code(true), OBJECT_SHADER, TERRAIN_SHADER]:
		codes.append(base)
		if String(base).contains("void fragment() {"):
			codes.append(roof_cut_code(base))
	codes = codes.filter( func(c): return not _shaders.has(c))
	_warm_task = WorkerThreadPool.add_task( func():
		for c in codes:
			var s: = Shader.new()
			WebColour.set_code(s, for_device(c))
			var m: = ShaderMaterial.new()
			m.shader = s
			m.get_rid()
			_warm_out.append([c, s, m]), false, "warm map shaders")


static func _warm_collect() -> void :
	if _warm_task < 0 or not WorkerThreadPool.is_task_completed(_warm_task):
		return
	WorkerThreadPool.wait_for_task_completion(_warm_task)
	_warm_task = -2
	for e in _warm_out:
		if not _shaders.has(e[0]):
			_shaders[e[0]] = e[1]


static func surface_material(tex: Texture2D, cutout: bool) -> ShaderMaterial:
	var key: = [tex, cutout]
	if not _surface_mats.has(key):
		var m: = _register(ShaderMaterial.new())
		m.shader = _shader(surface_code(cutout))
		m.set_shader_parameter("tex", tex)
		_surface_mats[key] = m
		_surface_tex[m] = tex
	return _surface_mats[key]


const TRANSLUCENT_SHADER: = """
shader_type spatial;
render_mode cull_back, depth_draw_never;
// A translucent face of an object model (window glass, ghosts ...): vertex colour, one opacity per mesh, lit like the rest. Pulled a hair
// toward the eye so it never flickers against the wall it sits in.
uniform float opacity = 0.5;
// (in a floor's batch, map_batch.gd, a door's or a swapped loc's glass / ice goes with its object through the hide mask, as the opaque
// faces do: without it an opened glass door, the Farming Guild's, or Amoxliatl's ice door kept its closed panes, Felipe 2026-12-09)
""" + COMMON + HIDE + "\r\nvoid vertex() {\r\n\tVERTEX = hide_apply(VERTEX, CUSTOM0.x);\r\n\tVERTEX += decal_offset((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD, 0.75, 0.02);\r\n}\r\n\r\nvoid fragment() {\r\n\tALBEDO = to_linear(COLOR.rgb);\r\n\tALPHA = opacity;\r\n\tROUGHNESS = 0.6;\r\n\tSPECULAR = 0.5;\r\n}\r\n"












static var _translucent: = {}



static func translucent_material(bucket: int) -> Material:
	if not _translucent.has(bucket):
		var m: = _register(ShaderMaterial.new())
		m.shader = _shader(TRANSLUCENT_SHADER)
		m.set_shader_parameter("opacity", 1.0 - float(bucket) / 255.0)
		m.render_priority = 1
		_translucent[bucket] = m
	return _translucent[bucket]



static func texture_of(m: Material) -> Texture2D:
	if m is StandardMaterial3D:
		return (m as StandardMaterial3D).albedo_texture
	return _surface_tex.get(m)








static func make_tree(mi: MeshInstance3D, tex: Texture2D, later: = false) -> void :
	if OS.has_feature("web"):
		if later:
			mi.material_override = tree_material(tex)
			_tree_later.append([weakref(mi), tex])
		else:
			_tree_copy(mi, tex)
	else:
		var box: AABB = mi.mesh.get_aabb()
		var pivot: = Vector3(box.position.x + box.size.x * 0.5, box.position.y, box.position.z + box.size.z * 0.5)
		mi.material_override = tree_material(tex)
		mi.set_instance_shader_parameter("pivot", pivot)
		mi.set_instance_shader_parameter("tree_height", maxf(box.size.y, 0.5))
	_smooth_queue.append(weakref(mi))



static func _tree_copy(mi: MeshInstance3D, tex: Texture2D) -> void :
	var box: AABB = mi.mesh.get_aabb()
	var m: = _register(tree_material(tex).duplicate() as ShaderMaterial)
	m.set_shader_parameter("pivot", Vector3(box.position.x + box.size.x * 0.5, box.position.y, box.position.z + box.size.z * 0.5))
	m.set_shader_parameter("tree_height", maxf(box.size.y, 0.5))
	mi.material_override = m



static func sparkle_tree_material(base: Material) -> ShaderMaterial:
	var m: = copy_material(base as ShaderMaterial)
	m.set_shader_parameter("sparkle", 0.78)
	return m



static func tree_material(tex: Texture2D) -> ShaderMaterial:
	if not _tree_mats.has(tex):
		var m: = _register(ShaderMaterial.new())
		var cut: = "\tvec2 tuv = UV - vec2(0.0, TIME * sparkle);\r\n\tvec4 t = texture(tex, tuv);\r\n\tc *= t.rgb;\r\n\tif (sparkle > 0.0) {\r\n\t\t// each star twinkles on its own beat (magic_tree_fx.gd SPARKLE_SHADER): a hash of its cell in the texture picks speed and phase\r\n\t\tfloat r = fract(sin(dot(floor(tuv * 6.0), vec2(12.9898, 78.233))) * 43758.5453);\r\n\t\tfloat tw = pow(0.5 + 0.5 * sin(TIME * (1.6 + 3.2 * r) + r * 6.2832), 2.0);\r\n\t\tEMISSION = t.rgb * 1.5 * (0.25 + 0.75 * tw);\r\n\t\tc *= 0.3;\r\n\t}\r\n\tALPHA = t.a;\r\n\tALPHA_SCISSOR_THRESHOLD = 0.5;\r\n\tALPHA_ANTIALIASING_EDGE = 0.3;\r\n\tALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(tex, 0));"













		m.shader = _shader(TREE_SHADER.replace("@EXTRA@", ", alpha_to_coverage" if tex != null else "").replace("@TEX@", cut if tex != null else ""))
		if tex != null:
			m.set_shader_parameter("tex", tex)
		else:
			var bark: = detail_texture(DETAIL_BARK)
			if bark[0] != null:
				m.set_shader_parameter("bark_tex", bark[0])
				m.set_shader_parameter("bark_mean", bark[1])
		m.set_shader_parameter("wind", _wind())
		_tree_mats[tex] = m
	return _tree_mats[tex]



static func _smooth(mi: MeshInstance3D) -> void :
	var src: = mi.mesh as ArrayMesh
	if src == null or src.get_meta("smoothed", false):
		return
	var out: = ArrayMesh.new()
	for si in src.get_surface_count():
		var arrays: = src.surface_get_arrays(si)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals = arrays[Mesh.ARRAY_NORMAL]
		if normals != null and (normals as PackedVector3Array).size() == verts.size():
			var sums: = {}
			var nn: PackedVector3Array = normals
			for i in verts.size():
				var key: = (verts[i] * 64.0).round()
				sums[key] = sums.get(key, Vector3.ZERO) + nn[i]
			for i in verts.size():
				var s: Vector3 = sums[(verts[i] * 64.0).round()]

				nn[i] = (s.normalized() * 0.8 + nn[i] * 0.2).normalized() if s.length() > 0.01 else nn[i]
			arrays[Mesh.ARRAY_NORMAL] = nn
		out.add_surface_from_arrays(src.surface_get_primitive_type(si), arrays)
	out.set_meta("smoothed", true)
	mi.mesh = out




static var _water_art: = {}
static var _water_art_tried: = false



static func _load_water_art() -> Dictionary:
	if _water_art_tried:
		return _water_art
	_water_art_tried = true
	var dir: = preload("res://asset_path.gd").of("res://assets/water")
	var imgs: = {}
	for f in ["Water_UV", "Water_N_A", "Water_N_B", "Foam", "Caustic"]:
		var path: String = dir + "/" + String(f) + ".png"
		if not FileAccess.file_exists(path):
			return _water_art
		var img: Image = Image.load_from_file(path)
		if img == null:
			return _water_art
		imgs[f] = img
	var art: = {}
	for k in [["uv", "Water_UV"], ["na", "Water_N_A"], ["nb", "Water_N_B"], ["foam", "Foam"]]:
		var im: Image = imgs[k[1]]
		im.generate_mipmaps()
		art[k[0]] = ImageTexture.create_from_image(im)
	var sheet: Image = imgs["Caustic"]
	sheet.convert(Image.FORMAT_RGB8)
	var cell: = sheet.get_width() / 4
	var layers: Array[Image] = []
	for i in 16:
		var layer: = sheet.get_region(Rect2i((i % 4) * cell, (i / 4) * cell, cell, cell))
		layer.generate_mipmaps()
		layers.append(layer)
	var arr: = Texture2DArray.new()
	if arr.create_from_images(layers) != OK:
		return _water_art
	art["caustic"] = arr
	_water_art = art
	return _water_art



static func water_material(tex: Texture2D, scroll: Vector2, min_depth: = 0.0, src: Image = null) -> ShaderMaterial:
	if _ripple == null:
		var n: = FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.045
		n.fractal_octaves = 3
		var img: = n.get_seamless_image(256, 256)
		img.generate_mipmaps()
		_ripple = ImageTexture.create_from_image(img)
	var art: = _load_water_art()
	var m: = _register(ShaderMaterial.new())
	m.shader = _shader(WATER_SHADER if not art.is_empty() else WATER_SHADER_SIMPLE)
	m.set_shader_parameter("tex", tex)
	m.set_shader_parameter("scroll", scroll)
	if art.is_empty():
		m.set_shader_parameter("ripple", _ripple)
		m.set_shader_parameter("detail", float(gfx.p["water"]) if gfx != null else 1.0)
	else:
		m.set_shader_parameter("uv_sampler", art["uv"])
		m.set_shader_parameter("normalmap_a_sampler", art["na"])
		m.set_shader_parameter("normalmap_b_sampler", art["nb"])
		m.set_shader_parameter("foam_sampler", art["foam"])
		m.set_shader_parameter("caustic_sampler", art["caustic"])
		m.set_shader_parameter("min_depth", min_depth)

	var swamp: = 0.0

	var timg: Image = src if src != null else ((tex as Texture2D).get_image() if tex != null else null)
	if timg != null and not timg.is_empty():
		var small: = timg.duplicate() as Image
		if small.is_compressed():
			small.decompress()
		small.resize(1, 1, Image.INTERPOLATE_BILINEAR)
		var avg: = small.get_pixel(0, 0)
		swamp = smoothstep(0.0, 0.1, avg.r - avg.b) * smoothstep(0.0, 0.08, avg.g - avg.b)
	m.set_shader_parameter("murk", swamp)
	_water_mats.append(m)
	return m


static var _bed_mat: ShaderMaterial


static func is_water_material(m: Material) -> bool:
	return m != null and _water_mats.has(m)






static func add_water_bed(mi: MeshInstance3D) -> void :
	var mesh: = mi.mesh as ArrayMesh
	if mesh == null or mesh.get_surface_count() == 0:
		return
	var bed_mesh: ArrayMesh
	if mi.has_meta("water_bed"):
		bed_mesh = mi.get_meta("water_bed")
	else:
		var arrays: = mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if verts.size() < 3:
			return
		var idx: PackedInt32Array
		if arrays[Mesh.ARRAY_INDEX] != null:
			idx = arrays[Mesh.ARRAY_INDEX]
		else:
			idx = PackedInt32Array()
			idx.resize(verts.size())
			for i in verts.size():
				idx[i] = i
		var data: = water_bed_data(verts, idx)
		arrays[Mesh.ARRAY_TEX_UV2] = data["uv2"]
		mesh.clear_surfaces()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		bed_mesh = bed_mesh_of(data, idx)
	if _bed_mat == null:
		_bed_mat = _register(ShaderMaterial.new())
		_bed_mat.shader = _shader(WATER_BED_SHADER)
		_bed_mat.set_shader_parameter("ripple", _ripple)
	var bed: = MeshInstance3D.new()
	bed.name = "waterbed"
	bed.mesh = bed_mesh
	bed.material_override = _bed_mat
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bed.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	bed.layers = mi.layers
	bed.position = mi.position
	mi.get_parent().add_child(bed)



static func is_water_id(tid: int) -> bool:
	return tid == 1 or (tid >= 130 and tid <= 189) or tid == 208



static func water_bed_data(verts: PackedVector3Array, idx: PackedInt32Array) -> Dictionary:
	var water: = PackedByteArray()
	water.resize(64 * 64)
	for t in range(0, idx.size(), 3):
		var a: = verts[idx[t]]
		var b: = verts[idx[t + 1]]
		var c: = verts[idx[t + 2]]
		var i: = int(floor((a.x + b.x + c.x) / 3.0))
		var j: = int(floor( - (a.z + b.z + c.z) / 3.0))
		if i >= 0 and i < 64 and j >= 0 and j < 64:
			water[j * 64 + i] = 1
	var open: = 99.0
	var dist: = PackedFloat32Array()
	dist.resize(65 * 65)
	for j in 65:
		for i in 65:
			var shore: = false
			for cell in [Vector2i(i - 1, j - 1), Vector2i(i, j - 1), Vector2i(i - 1, j), Vector2i(i, j)]:
				if cell.x >= 0 and cell.x < 64 and cell.y >= 0 and cell.y < 64 and water[cell.y * 64 + cell.x] == 0:
					shore = true
			dist[j * 65 + i] = 0.0 if shore else open
	for j in 65:
		for i in 65:
			var d: = dist[j * 65 + i]
			if i > 0:
				d = minf(d, dist[j * 65 + i - 1] + 1.0)
			if j > 0:
				d = minf(d, dist[(j - 1) * 65 + i] + 1.0)
				if i > 0:
					d = minf(d, dist[(j - 1) * 65 + i - 1] + 1.414)
				if i < 64:
					d = minf(d, dist[(j - 1) * 65 + i + 1] + 1.414)
			dist[j * 65 + i] = d
	for j in range(64, -1, -1):
		for i in range(64, -1, -1):
			var d: = dist[j * 65 + i]
			if i < 64:
				d = minf(d, dist[j * 65 + i + 1] + 1.0)
			if j < 64:
				d = minf(d, dist[(j + 1) * 65 + i] + 1.0)
				if i < 64:
					d = minf(d, dist[(j + 1) * 65 + i + 1] + 1.414)
				if i > 0:
					d = minf(d, dist[(j + 1) * 65 + i - 1] + 1.414)
			dist[j * 65 + i] = d
	var uv2: = PackedVector2Array()
	uv2.resize(verts.size())
	var bed_verts: = PackedVector3Array()
	bed_verts.resize(verts.size())
	var bed_normals: = PackedVector3Array()
	bed_normals.resize(verts.size())
	for v in verts.size():
		var p: = verts[v]
		var d: = minf(dist[clampi(roundi( - p.z), 0, 64) * 65 + clampi(roundi(p.x), 0, 64)], 12.0)
		uv2[v] = Vector2(d, 1.0)
		var depth: = 0.2 + 1.8 * smoothstep(0.0, 4.0, d)
		bed_verts[v] = Vector3(p.x, p.y - depth, p.z)
		bed_normals[v] = Vector3.UP
	return {"uv2": uv2, "bed_verts": bed_verts, "bed_normals": bed_normals}


static func bed_mesh_of(data: Dictionary, idx: PackedInt32Array) -> ArrayMesh:
	var bed_arrays: = []
	bed_arrays.resize(Mesh.ARRAY_MAX)
	bed_arrays[Mesh.ARRAY_VERTEX] = data["bed_verts"]
	bed_arrays[Mesh.ARRAY_NORMAL] = data["bed_normals"]
	bed_arrays[Mesh.ARRAY_TEX_UV2] = data["uv2"]
	bed_arrays[Mesh.ARRAY_INDEX] = idx
	var bed_mesh: = ArrayMesh.new()
	bed_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bed_arrays)
	return bed_mesh






static func add_region(region: Vector2i, terrain: MeshInstance3D) -> void :
	if terrain.mesh == null or terrain.mesh.get_surface_count() == 0:
		return

	var made = terrain.get_meta("fx_block") if terrain.has_meta("fx_block") else region_block(terrain.mesh)
	if made == null:
		return
	_blocks[region] = made
	_atlas_dirty = true
	_prop_queue.append([region, weakref(terrain)])




static func region_block(terrain_mesh: Mesh):
	var arrays: = terrain_mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var cols = arrays[Mesh.ARRAY_COLOR]
	var idx = arrays[Mesh.ARRAY_INDEX]
	if cols == null or (cols as PackedColorArray).size() != verts.size():
		return null
	var colors: PackedColorArray = cols
	var ground: = Image.create(65, 65, false, Image.FORMAT_RGBAF)
	for vi in verts.size():
		var v: = verts[vi]
		if absf(v.x - roundf(v.x)) > 0.01 or absf(v.z - roundf(v.z)) > 0.01:
			continue
		var px: = int(roundf(v.x))
		var py: = int(roundf( - v.z))
		if px < 0 or py < 0 or px > 64 or py > 64:
			continue
		var vc: = colors[vi]
		ground.set_pixel(px, py, Color(vc.r, vc.g, vc.b, v.y))
	var mask: = Image.create(128, 128, false, Image.FORMAT_RG8)
	var n: = (idx as PackedInt32Array).size() if idx != null else verts.size()
	var i: = 0
	while i + 2 < n:
		var a: int = idx[i] if idx != null else i
		var b: int = idx[i + 1] if idx != null else i + 1
		var c: int = idx[i + 2] if idx != null else i + 2
		i += 3
		var col: = (colors[a] + colors[b] + colors[c]) / 3.0
		var pa: = verts[a]
		var pb: = verts[b]
		var pc: = verts[c]
		var x0: = clampi(int(floor(minf(pa.x, minf(pb.x, pc.x)) * 2.0 + 0.01)), 0, 127)
		var x1: = clampi(int(floor(maxf(pa.x, maxf(pb.x, pc.x)) * 2.0 - 0.01)), 0, 127)
		var y0: = clampi(int(floor(minf( - pa.z, minf( - pb.z, - pc.z)) * 2.0 + 0.01)), 0, 127)
		var y1: = clampi(int(floor(maxf( - pa.z, maxf( - pb.z, - pc.z)) * 2.0 - 0.01)), 0, 127)
		var normal: = (pb - pa).cross(pc - pa)
		var green: = col.g >= 0.12 and col.g >= col.r * 1.03 and col.g >= col.b * 1.3 and absf(normal.y) >= normal.length() * 0.55

		var a2: = Vector2(pa.x, - pa.z) * 2.0
		var b2: = Vector2(pb.x, - pb.z) * 2.0
		var c2: = Vector2(pc.x, - pc.z) * 2.0
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				if Geometry2D.point_is_inside_triangle(Vector2(x + 0.5, y + 0.5), a2, b2, c2):
					mask.set_pixel(x, y, Color(1, 0, 0) if green else Color(0, 0, 0))
	return [ground, mask]









const COVER_REACH: = 2.5


static func add_model_grass(tris: PackedVector3Array, colour: Color, cover: = PackedVector3Array()) -> void :
	var made: = {}
	var lawn: = {}
	var i: = 0
	while i + 2 < tris.size():
		var pa: = tris[i]
		var pb: = tris[i + 1]
		var pc: = tris[i + 2]
		i += 3
		var n: = (pb - pa).cross(pc - pa)
		if absf(n.y) < n.length() * 0.55:
			continue
		var a2: = Vector2(pa.x, - pa.z)
		var b2: = Vector2(pb.x, - pb.z)
		var c2: = Vector2(pc.x, - pc.z)
		var lo: = Vector2(minf(a2.x, minf(b2.x, c2.x)), minf(a2.y, minf(b2.y, c2.y)))
		var hi: = Vector2(maxf(a2.x, maxf(b2.x, c2.x)), maxf(a2.y, maxf(b2.y, c2.y)))

		var d: = (b2.x - a2.x) * (c2.y - a2.y) - (c2.x - a2.x) * (b2.y - a2.y)
		if absf(d) < 1e-09:
			continue
		for hy in range(floori(lo.y * 2.0), floori(hi.y * 2.0) + 1):
			for hx in range(floori(lo.x * 2.0), floori(hi.x * 2.0) + 1):
				var p: = Vector2(hx + 0.5, hy + 0.5) * 0.5
				if not Geometry2D.point_is_inside_triangle(p, a2, b2, c2):
					continue
				var region: = Vector2i(floori(p.x / 64.0), floori(p.y / 64.0))
				var blk: Array = made.get(region, [])
				if blk.is_empty():
					blk = [Image.create(65, 65, false, Image.FORMAT_RGBAF), Image.create(128, 128, false, Image.FORMAT_RG8), {}]
					made[region] = blk
				(blk[1] as Image).set_pixel(hx - region.x * 128, hy - region.y * 128, Color(1, 0, 0))
				var hp: float = pa.y + (pb.y - pa.y) * (((p.x - a2.x) * (c2.y - a2.y) - (c2.x - a2.x) * (p.y - a2.y)) / d)\
				+ (pc.y - pa.y) * (((b2.x - a2.x) * (p.y - a2.y) - (p.x - a2.x) * (b2.y - a2.y)) / d)
				var key2: = Vector2i(hx, hy)
				lawn[key2] = maxf(float(lawn.get(key2, -1000000000.0)), hp)

				for cy in [floori(p.y), floori(p.y) + 1]:
					for cx in [floori(p.x), floori(p.x) + 1]:
						var u: float = ((cx - a2.x) * (c2.y - a2.y) - (c2.x - a2.x) * (cy - a2.y)) / d
						var v: float = ((b2.x - a2.x) * (cy - a2.y) - (cx - a2.x) * (b2.y - a2.y)) / d
						var h: float = pa.y + (pb.y - pa.y) * u + (pc.y - pa.y) * v
						var px: int = cx - region.x * 64
						var py: int = cy - region.y * 64
						if px >= 0 and py >= 0 and px <= 64 and py <= 64:
							var key: = Vector2i(px, py)
							var old = blk[2].get(key)
							if old == null or h > float(old):
								blk[2][key] = h
								(blk[0] as Image).set_pixel(px, py, Color(colour.r, colour.g, colour.b, h))

	var cleared: = 0
	var j: = 0
	while j + 2 < cover.size():
		var qa: = cover[j]
		var qb: = cover[j + 1]
		var qc: = cover[j + 2]
		j += 3
		var qn: = (qb - qa).cross(qc - qa)
		if absf(qn.y) < qn.length() * 0.3:
			continue
		var a3: = Vector2(qa.x, - qa.z)
		var b3: = Vector2(qb.x, - qb.z)
		var c3: = Vector2(qc.x, - qc.z)
		var d3: = (b3.x - a3.x) * (c3.y - a3.y) - (c3.x - a3.x) * (b3.y - a3.y)
		if absf(d3) < 1e-09:
			continue
		var lo3: = Vector2(minf(a3.x, minf(b3.x, c3.x)), minf(a3.y, minf(b3.y, c3.y)))
		var hi3: = Vector2(maxf(a3.x, maxf(b3.x, c3.x)), maxf(a3.y, maxf(b3.y, c3.y)))
		for hy in range(floori(lo3.y * 2.0), floori(hi3.y * 2.0) + 1):
			for hx in range(floori(lo3.x * 2.0), floori(hi3.x * 2.0) + 1):
				var key3: = Vector2i(hx, hy)
				if not lawn.has(key3):
					continue
				var p3: = Vector2(hx + 0.5, hy + 0.5) * 0.5
				if not Geometry2D.point_is_inside_triangle(p3, a3, b3, c3):
					continue
				var u3: float = ((p3.x - a3.x) * (c3.y - a3.y) - (c3.x - a3.x) * (p3.y - a3.y)) / d3
				var v3: float = ((b3.x - a3.x) * (p3.y - a3.y) - (p3.x - a3.x) * (b3.y - a3.y)) / d3
				var h3: float = qa.y + (qb.y - qa.y) * u3 + (qc.y - qa.y) * v3
				var above: float = h3 - float(lawn[key3])
				if above > 0.03 and above < COVER_REACH:
					var region3: = Vector2i(floori(p3.x / 64.0), floori(p3.y / 64.0))
					(made[region3][1] as Image).set_pixel(hx - region3.x * 128, hy - region3.y * 128, Color(0, 0, 0))
					lawn.erase(key3)
					cleared += 1
	for region in made:
		_blocks[region] = [made[region][0], made[region][1]]
	if not made.is_empty():
		_atlas_dirty = true


static func remove_region(region: Vector2i) -> void :
	if _blocks.erase(region):
		_atlas_dirty = true



static func _compose(player_region: Vector2i) -> void :
	_atlas_region = player_region
	_atlas_dirty = false
	var ground: = Image.create(ATLAS_TILES, ATLAS_TILES, false, Image.FORMAT_RGBAF)
	var mask: = Image.create(ATLAS_TILES * 2, ATLAS_TILES * 2, false, Image.FORMAT_RG8)
	var origin: = player_region - Vector2i(ATLAS_REGIONS / 2, ATLAS_REGIONS / 2)
	for region in _blocks:
		var rel: Vector2i = region - origin
		if rel.x < 0 or rel.y < 0 or rel.x >= ATLAS_REGIONS or rel.y >= ATLAS_REGIONS:
			continue
		var blk: Array = _blocks[region]

		var w: = mini(65, ATLAS_TILES - rel.x * 64)
		var h: = mini(65, ATLAS_TILES - rel.y * 64)
		ground.blit_rect(blk[0], Rect2i(0, 0, w, h), Vector2i(rel.x * 64, rel.y * 64))
		mask.blit_rect(blk[1], Rect2i(0, 0, 128, 128), Vector2i(rel.x * 128, rel.y * 128))
	_ground_tex = ImageTexture.create_from_image(ground)
	_mask_tex = ImageTexture.create_from_image(mask)
	if OS.has_environment("GRASS_DEBUG"):
		mask.save_png(OS.get_environment("GRASS_DEBUG") + "/mask.png")
		var hv: = Image.create(ATLAS_TILES, ATLAS_TILES, false, Image.FORMAT_RGB8)
		for y in ATLAS_TILES:
			for x in ATLAS_TILES:
				var px: = ground.get_pixel(x, y)
				hv.set_pixel(x, y, Color(px.a / 6.0, px.g, 1.0 if px.a == 0.0 and px.g == 0.0 else 0.0))
		hv.save_png(OS.get_environment("GRASS_DEBUG") + "/ground.png")
	for m in [_terrain_mat, _roof_mats.get(_terrain_mat), _mat_of(_grass_near), _mat_of(_grass_far)]:
		if m != null:
			_push_atlas(m)


static func _mat_of(g: MultiMeshInstance3D) -> ShaderMaterial:
	return g.material_override as ShaderMaterial if g != null and is_instance_valid(g) else null


static func _push_atlas(m: ShaderMaterial) -> void :
	if _ground_tex == null:
		return
	var origin: = _atlas_region - Vector2i(ATLAS_REGIONS / 2, ATLAS_REGIONS / 2)
	m.set_shader_parameter("ground_tex", _ground_tex)
	m.set_shader_parameter("grass_mask", _mask_tex)
	m.set_shader_parameter("atlas_origin", Vector2(origin.x * 64.0, origin.y * 64.0))
	m.set_shader_parameter("atlas_tiles", float(ATLAS_TILES))





static func _make_flower() -> ArrayMesh:
	var verts: = PackedVector3Array()
	var uvs: = PackedVector2Array()
	var rng: = RandomNumberGenerator.new()
	rng.seed = 21
	for i in 3:
		var ang: = TAU * i / 3.0 + rng.randf_range(-0.5, 0.5)
		var out: = Vector3(cos(ang), 0, sin(ang))
		var side: = Vector3( - out.z, 0, out.x)
		var root: = out * rng.randf_range(0.03, 0.1)
		var h: = rng.randf_range(0.2, 0.36)
		var top: = root + out * 0.05 + Vector3(0, h, 0)
		for v in [[root - side * 0.012, 0.0], [root + side * 0.012, 0.0], [top, 1.0]]:
			verts.append(v[0])
			uvs.append(Vector2(0, v[1]))

		var lb: = root + Vector3(0, h * 0.25, 0)
		for v in [[lb, 0.25], [lb + side * 0.07 + Vector3(0, 0.05, 0), 0.4], [lb + side * 0.03 + out * 0.03 + Vector3(0, 0.09, 0), 0.5]]:
			verts.append(v[0])
			uvs.append(Vector2(0, v[1]))

		var up: = (Vector3.UP * 0.8 + out * 0.6).normalized()
		var ax: = up.cross(side).normalized()
		var r: = rng.randf_range(0.045, 0.065)
		for k in 6:
			var a0: = TAU * k / 6.0
			var a1: = TAU * (k + 1) / 6.0
			verts.append(top)
			verts.append(top + (side * cos(a0) + ax * sin(a0)) * r)
			verts.append(top + (side * cos(a1) + ax * sin(a1)) * r)
			for q in 3:
				uvs.append(Vector2(1, 1))
			verts.append(top + up * 0.004)
			verts.append(top + up * 0.004 + (side * cos(a0) + ax * sin(a0)) * r * 0.38)
			verts.append(top + up * 0.004 + (side * cos(a1) + ax * sin(a1)) * r * 0.38)
			for q in 3:
				uvs.append(Vector2(2, 1))
	return _mesh_of(verts, uvs)



static func _make_weed() -> ArrayMesh:
	var verts: = PackedVector3Array()
	var uvs: = PackedVector2Array()
	var rng: = RandomNumberGenerator.new()
	rng.seed = 33
	for i in 7:
		var ang: = TAU * i / 7.0 + rng.randf_range(-0.3, 0.3)
		var out: = Vector3(cos(ang), 0, sin(ang))
		var side: = Vector3( - out.z, 0, out.x)
		var length: = rng.randf_range(0.16, 0.26)
		var rise: = rng.randf_range(0.08, 0.2)
		var mid: = out * length * 0.5 + Vector3(0, rise * 0.8, 0)
		var tip: = out * length + Vector3(0, rise * 0.55, 0)
		var wide: = length * 0.28
		for v in [[Vector3.ZERO, 0.0], [mid - side * wide, 0.6], [mid + side * wide, 0.6], [mid - side * wide, 0.6], [tip, 1.0], [mid + side * wide, 0.6]]:
			verts.append(v[0])
			uvs.append(Vector2(0, v[1]))
	return _mesh_of(verts, uvs)


static func _mesh_of(verts: PackedVector3Array, uvs: PackedVector2Array) -> ArrayMesh:
	var arrays: = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh: = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh



static func _grass_tile(mask: Image, tx: int, ty: int) -> bool:
	return mask.get_pixel(tx * 2, ty * 2).r >= 0.5 and mask.get_pixel(tx * 2 + 1, ty * 2 + 1).r >= 0.5 and \
	mask.get_pixel(tx * 2 + 1, ty * 2).r >= 0.5 and mask.get_pixel(tx * 2, ty * 2 + 1).r >= 0.5



static func _mark_town(mask: Image, roof: PackedByteArray) -> void :
	if roof.size() < 4096:
		return

	var row: = PackedByteArray()
	row.resize(4096)
	for tx in 64:
		for ty in 64:
			if roof[tx * 64 + ty] == 0:
				continue
			for x in range(maxi(tx - TOWN_RADIUS, 0), mini(tx + TOWN_RADIUS, 63) + 1):
				row[x * 64 + ty] = 1
	var town: = PackedByteArray()
	town.resize(4096)
	var any: = false
	for tx in 64:
		for ty in 64:
			if row[tx * 64 + ty] == 0:
				continue
			any = true
			for y in range(maxi(ty - TOWN_RADIUS, 0), mini(ty + TOWN_RADIUS, 63) + 1):
				town[tx * 64 + y] = 1
	if not any:
		return
	for tx in 64:
		for ty in 64:
			if town[tx * 64 + ty] == 0:
				continue
			for px in [tx * 2, tx * 2 + 1]:
				for py in [ty * 2, ty * 2 + 1]:
					mask.set_pixel(px, py, Color(mask.get_pixel(px, py).r, 1.0, 0.0))
	_atlas_dirty = true




static func _build_props(region: Vector2i, terrain: MeshInstance3D) -> void :
	if not _blocks.has(region) or not flags_for.is_valid():
		return
	var lists: Array
	if terrain.has_meta("fx_props"):
		lists = terrain.get_meta("fx_props")
	else:
		var flags: PackedInt32Array = flags_for.call(region)
		if flags.size() < 4096:
			return
		var roof: PackedByteArray = roofs_for.call(region) if roofs_for.is_valid() else PackedByteArray()
		_mark_town(_blocks[region][1], roof)
		_atlas_dirty = true
		lists = props_lists(region, flags, _blocks[region][0], _blocks[region][1])
	if OS.has_environment("GRASS_DEBUG"):
		print("props ", region, " flowers ", lists[0].size(), " weeds ", lists[1].size())
	_props_nodes(terrain, lists)




static func prepare_props(region: Vector2i, terrain: MeshInstance3D, level0: Dictionary) -> void :
	var block = terrain.get_meta("fx_block") if terrain.has_meta("fx_block") else null
	if block == null or not level0.has("flags") or (level0["flags"] as PackedInt32Array).size() < 4096:
		return
	_mark_town(block[1], level0["roof"])
	terrain.set_meta("fx_props", props_lists(region, level0["flags"], block[0], block[1]))



static func props_lists(region: Vector2i, flags: PackedInt32Array, ground: Image, mask: Image) -> Array:
	var rng: = RandomNumberGenerator.new()
	rng.seed = hash(region)
	var petals: = [Color(1.0, 1.0, 0.95), Color(1.0, 0.86, 0.2), Color(0.45, 0.6, 1.0), Color(0.95, 0.35, 0.4), Color(0.75, 0.5, 0.95)]
	var dirs: = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]
	var bits: = [1, 2, 4, 8]
	var lists: = [[], []]
	for tx in 64:
		for ty in 64:
			var f: = flags[tx * 64 + ty]
			if f & 16 != 0 or not _grass_tile(mask, tx, ty):
				continue
			var edges: Array = []
			for d in 4:
				var n: Vector2i = Vector2i(tx, ty) + dirs[d]
				var blocked: bool = n.x >= 0 and n.y >= 0 and n.x < 64 and n.y < 64 and flags[n.x * 64 + n.y] & 16 != 0
				if f & bits[d] != 0 or blocked:
					edges.append(Vector2(dirs[d]))
			if edges.is_empty() or rng.randf() > 0.4:
				continue
			var e: Vector2 = edges[rng.randi() % edges.size()]
			var perp: = Vector2( - e.y, e.x)
			var kind: = 0 if rng.randf() < 0.6 else 1
			var petal: Color = petals[rng.randi() % petals.size()]
			var gc: = ground.get_pixel(tx, ty)
			for k in rng.randi_range(2, 4):
				var pe: = Vector2(tx + 0.5, ty + 0.5) + e * rng.randf_range(0.18, 0.4) + perp * rng.randf_range(-0.42, 0.42)
				var x0: = clampi(int(pe.x), 0, 63)
				var y0: = clampi(int(pe.y), 0, 63)
				var fx: = pe.x - x0
				var fy: = pe.y - y0
				var h: = lerpf(lerpf(ground.get_pixel(x0, y0).a, ground.get_pixel(x0 + 1, y0).a, fx), 
					lerpf(ground.get_pixel(x0, y0 + 1).a, ground.get_pixel(x0 + 1, y0 + 1).a, fx), fy)
				var sc: = rng.randf_range(0.8, 1.3)
				var basis: = Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc, sc))
				var shade: = rng.randf_range(0.8, 1.05)
				lists[kind].append([Transform3D(basis, Vector3(pe.x, h - 0.01, - pe.y)), Color(gc.r * shade, gc.g * shade, gc.b * shade), petal])
	return lists


static func _props_nodes(terrain: MeshInstance3D, lists: Array) -> void :
	if _prop_mat == null:
		_prop_mat = _register(ShaderMaterial.new())
		_prop_mat.shader = _shader(PROP_SHADER)
		_prop_mat.set_shader_parameter("wind", _wind())
		_flower_mesh = _make_flower()
		_weed_mesh = _make_weed()
	for kind in 2:
		var items: Array = lists[kind]
		if items.is_empty():
			continue
		var mm: = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = _flower_mesh if kind == 0 else _weed_mesh
		mm.instance_count = items.size()
		for j in items.size():
			mm.set_instance_transform(j, items[j][0])
			mm.set_instance_color(j, items[j][1])
			mm.set_instance_custom_data(j, items[j][2])
		var node: = MultiMeshInstance3D.new()
		node.name = "props_%d" % kind
		node.multimesh = mm
		node.material_override = _prop_mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		node.layers = gfx.DETAIL_LAYER if gfx != null else 1
		node.custom_aabb = AABB(Vector3(-1, -5, -65), Vector3(66, 40, 66))
		node.visible = int(gfx.p["vegetation"]) > 0
		terrain.add_child(node)
		_prop_nodes.append(weakref(node))
	if terrain.has_meta("fx_props"):
		terrain.remove_meta("fx_props")






static func _tuft_mesh(blades: int, detailed: bool, spread: float) -> ArrayMesh:
	var verts: = PackedVector3Array()
	var uvs: = PackedVector2Array()
	var rng: = RandomNumberGenerator.new()
	rng.seed = 7 + blades
	for i in blades:
		var ang: = TAU * i / float(blades) + rng.randf_range(-0.5, 0.5)
		var out: = Vector3(cos(ang), 0, sin(ang))
		var side: = Vector3( - out.z, 0, out.x)
		var root: = out * rng.randf_range(0.0, spread)
		var h: = rng.randf_range(0.14, 0.24)
		var w: = rng.randf_range(0.018, 0.027)
		var lean: = out * rng.randf_range(0.03, 0.1)
		var tip: = root + lean + Vector3(0, h, 0)
		if detailed:
			var mid: = root + lean * 0.35 + Vector3(0, h * 0.55, 0)
			var quad: = [root - side * w, root + side * w, mid + side * w * 0.6, mid - side * w * 0.6]
			for k in [0, 1, 2, 0, 2, 3]:
				verts.append(quad[k])
				uvs.append(Vector2(0.5, 0.0 if k < 2 else 0.55))
			verts.append(mid - side * w * 0.6)
			verts.append(mid + side * w * 0.6)
			verts.append(tip)
			uvs.append(Vector2(0, 0.55))
			uvs.append(Vector2(1, 0.55))
			uvs.append(Vector2(0.5, 1))
		else:
			verts.append(root - side * w * 1.5)
			verts.append(root + side * w * 1.5)
			verts.append(tip)
			uvs.append(Vector2(0, 0))
			uvs.append(Vector2(1, 0))
			uvs.append(Vector2(0.5, 1))
	var arrays: = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh: = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh



static func _grid(owner: Node, side: int, spacing: float, mesh: ArrayMesh, inner: float, outer: float, blade_scale: float) -> MultiMeshInstance3D:
	var mm: = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = side * side
	var buf: = PackedFloat32Array()
	buf.resize(side * side * 12)
	var half: = side * 0.5
	var j: = 0
	for z in side:
		for x in side:
			buf[j] = 1.0
			buf[j + 3] = (x - half) * spacing
			buf[j + 5] = 1.0
			buf[j + 10] = 1.0
			buf[j + 11] = (z - half) * spacing
			j += 12
	mm.buffer = buf
	var m: = _register(ShaderMaterial.new())
	m.shader = _shader(GRASS_SHADER)
	m.set_shader_parameter("noise", noise_tex())
	m.set_shader_parameter("wind", _wind())
	m.set_shader_parameter("spacing", spacing)
	m.set_shader_parameter("inner", inner)
	m.set_shader_parameter("outer", outer)
	m.set_shader_parameter("blade_scale", blade_scale)
	_push_atlas(m)
	var g: = MultiMeshInstance3D.new()
	g.multimesh = mm
	g.material_override = m
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	g.layers = gfx.DETAIL_LAYER if gfx != null else 1
	g.custom_aabb = AABB(Vector3(-400, -200, -400), Vector3(800, 600, 800))
	g.set_meta("spacing", spacing)
	owner.add_child(g)
	return g



static func _build_grids(owner: Node) -> void :
	for g in [_grass_near, _grass_far]:
		if g != null and is_instance_valid(g):
			g.queue_free()
	_grass_near = null
	_grass_far = null
	var level: = int(gfx.p["vegetation"])
	var dens: = clampf(float(gfx.p["grass_density"]), 0.0, 2.0)
	if level <= 0 or dens <= 0.01:
		return

	var cfg: Array = [[], [0.3, 13.0, 0.0, 0.0], [0.185, 15.0, 0.48, 46.0], [0.15, 18.0, 0.4, 60.0]][level]
	var near_sp: float = float(cfg[0]) / sqrt(dens)
	var near_r: float = cfg[1]
	_grass_near = _grid(owner, int(near_r * 2.0 / near_sp), near_sp, _tuft_mesh(6, true, near_sp * 0.5), 0.0, near_r, 1.0)
	if float(cfg[2]) > 0.0:
		var far_sp: float = float(cfg[2]) / sqrt(dens)
		var far_r: float = cfg[3]
		_grass_far = _grid(owner, int(far_r * 2.0 / far_sp), far_sp, _tuft_mesh(6, false, far_sp * 0.5), near_r - 1.0, far_r, 1.25)






static func step(owner: Node, at: Vector3, outdoors: bool) -> void :
	_warm_collect()

	var t0: = Time.get_ticks_usec()
	while not _smooth_queue.is_empty() and Time.get_ticks_usec() - t0 < 3000:
		var mi = (_smooth_queue.pop_front() as WeakRef).get_ref()
		if mi != null:
			_smooth(mi)
	_cost("smooth", t0)
	t0 = Time.get_ticks_usec()
	while not _tree_later.is_empty() and Time.get_ticks_usec() - t0 < 2000:
		var job: Array = _tree_later.pop_front()
		var tm = (job[0] as WeakRef).get_ref()
		if tm != null and (tm as Node).is_inside_tree():
			_tree_copy(tm, job[1])
	_cost("tree_copy", t0)
	if gfx == null:
		return
	t0 = Time.get_ticks_usec()
	if not _prop_queue.is_empty() and flags_for.is_valid():
		var job: Array = _prop_queue.pop_front()
		var terrain = (job[1] as WeakRef).get_ref()
		if terrain != null:
			_build_props(job[0], terrain)
	_cost("props", t0)
	var key: = "%s/%s" % [gfx.p["vegetation"], gfx.p["grass_density"]]
	if key != _grass_key:
		_grass_key = key
		_build_grids(owner)
	var region: = Vector2i(floori(at.x / 64.0), floori( - at.z / 64.0))
	if region != _atlas_region or _atlas_dirty:
		t0 = Time.get_ticks_usec()
		_compose(region)
		_cost("compose", t0)
	var on_ground: = outdoors and _blocks.has(region)
	for g in [_grass_near, _grass_far]:
		if g == null:
			continue
		g.visible = on_ground
		var sp: float = g.get_meta("spacing")
		g.position = Vector3(roundf(at.x / sp) * sp, 0, roundf(at.z / sp) * sp)
		(g.material_override as ShaderMaterial).set_shader_parameter("centre", at)
	if _terrain_mat != null:
		_terrain_mat.set_shader_parameter("grass_on", 1.0 if (_grass_near != null and on_ground) else 0.0)
		if _roof_mats.has(_terrain_mat):
			(_roof_mats[_terrain_mat] as ShaderMaterial).set_shader_parameter("grass_on", 0.0)


static var cost_max: = {}


static func _cost(part: String, t0: int) -> void :
	cost_max[part] = maxi(int(cost_max.get(part, 0)), Time.get_ticks_usec() - t0)



static func refresh() -> void :
	var w: = _wind()
	for g in [_grass_near, _grass_far]:
		if g != null:
			(g.material_override as ShaderMaterial).set_shader_parameter("wind", w)
	for k in _tree_mats:
		(_tree_mats[k] as ShaderMaterial).set_shader_parameter("wind", w)
	if _prop_mat != null:
		_prop_mat.set_shader_parameter("wind", w)
	for i in range(_prop_nodes.size() - 1, -1, -1):
		var node = (_prop_nodes[i] as WeakRef).get_ref()
		if node == null:
			_prop_nodes.remove_at(i)
		else:
			(node as Node3D).visible = int(gfx.p["vegetation"]) > 0
	for m in _water_mats:
		(m as ShaderMaterial).set_shader_parameter("detail", float(gfx.p["water"]))

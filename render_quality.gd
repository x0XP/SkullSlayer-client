extends RefCounted










signal changed

const WebColour: = preload("res://web_colour.gd")
const QUALITY_NAMES: = ["LOW", "MEDIUM", "HIGH", "ULTRA"]
const CONFIG_PATH: = "user://graphics.cfg"
const MSAA: = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_8X]
const DETAIL_LAYER: = 1 << 19


const PARAM_INFO: = {
	"sun_energy": ["Sun energy", 0.0, 3.0, 0.05], 
	"sun_warmth": ["Sun warmth (white -> warm)", 0.0, 1.0, 0.05], 
	"sun_pitch": ["Sun height (deg above horizon)", 5.0, 85.0, 1.0], 
	"sun_yaw": ["Sun direction (deg)", -180.0, 180.0, 1.0], 
	"sun_angular": ["Sun size (shadow penumbra)", 0.0, 3.0, 0.05], 
	"ambient_energy": ["Sky ambient energy", 0.0, 2.0, 0.05], 
	"view_distance": ["View distance (tiles; haze hides the edge)", 50.0, 600.0, 10.0], 
	"shadow_distance": ["Shadow distance (tiles)", 20.0, 400.0, 5.0], 
	"object_range": ["Map objects shown to (share of the view distance; the ground goes on)", 0.3, 1.0, 0.05], 
	"shadow_blur": ["Shadow softness", 0.0, 4.0, 0.1], 
	"shadow_opacity": ["Shadow strength", 0.0, 1.0, 0.05], 
	"shadow_bias": ["Shadow bias", 0.0, 0.2, 0.005], 
	"shadow_normal_bias": ["Shadow normal bias", 0.0, 6.0, 0.1], 
	"ssao_intensity": ["Ambient occlusion strength", 0.0, 4.0, 0.1], 
	"ssao_radius": ["Ambient occlusion radius", 0.1, 4.0, 0.1], 
	"glow_intensity": ["Bloom", 0.0, 1.5, 0.05], 
	"tonemap_exposure": ["Exposure", 0.4, 2.0, 0.05], 
	"adj_contrast": ["Contrast", 0.7, 1.5, 0.01], 
	"adj_saturation": ["Saturation", 0.5, 1.6, 0.01], 
	"fog_begin": ["Haze start (tiles)", 5.0, 300.0, 5.0], 
	"fog_end": ["Haze end (tiles)", 40.0, 800.0, 5.0], 
	"fog_density": ["Haze strength at the far end", 0.0, 1.0, 0.05], 
	"fog_aerial": ["Aerial perspective (haze takes the sky colour)", 0.0, 1.0, 0.05], 
	"cloud_cover": ["Cloud cover", 0.0, 1.0, 0.05], 
	"cloud_speed": ["Cloud speed", 0.0, 4.0, 0.1], 
	"cloud_shadow": ["Cloud shadow strength", 0.0, 0.8, 0.02], 
	"grass_density": ["Grass detail density", 0.0, 2.0, 0.05], 
	"wind_strength": ["Wind strength", 0.0, 2.0, 0.05], 
	"rain": ["Rain", 0.0, 1.0, 0.05], 
	"snow": ["Snow (falling; any amount also lays it on the ground)", 0.0, 1.0, 0.05], 
	"thunder": ["Thunder and lightning (rare)", 0.0, 1.0, 0.05], 
	"vol_fog": ["Volumetric mist (ULTRA)", 0.0, 0.05, 0.002], 
	"ground_mist": ["Ground mist (low, in hollows; ground_mist.gd)", 0.0, 1.0, 0.01], 
	"light_boost": ["Lamp, torch and fire light", 0.0, 2.0, 0.05], 
}


const WEATHER_DEFAULTS: = {"light_boost": 0.35, "rain": 0.0, "snow": 0.0, "thunder": 0.0, "vol_fog": 0.0, "ground_mist": 0.0, "wind_strength": 1.0, "cloud_speed": 1.0, "glow_intensity": 0.18}











const PRESETS: = [
	{"msaa": 0, "fxaa": false, "smaa": false, "taa": false, "aniso": 2, "shadows": false, "shadow_splits": 2, "shadow_size": 2048, 
		"shadow_filter": 1, "shadow_distance": 60.0, "view_distance": 60.0, "pcss": false, "ssao": false, "ssao_quality": 0, "glow": true, "volumetric": false, 
		"vegetation": 0, "water": 0, "clouds": true, "ssil": false, "lights": 4, "light_shadows": 0, "rain_drops": 0.2, "trees": 0.0}, 
	{"msaa": 0, "fxaa": true, "smaa": false, "taa": false, "aniso": 4, "shadows": true, "shadow_splits": 4, "shadow_size": 4096, 
		"shadow_filter": 2, "shadow_distance": 60.0, "view_distance": 100.0, "pcss": false, "ssao": true, "ssao_quality": 0, "glow": true, "volumetric": false, 
		"vegetation": 1, "water": 1, "clouds": true, "ssil": false, "lights": 8, "light_shadows": 0, "rain_drops": 0.45, "trees": 0.0}, 
	{"msaa": 0, "fxaa": false, "smaa": true, "taa": false, "aniso": 8, "shadows": true, "shadow_splits": 4, "shadow_size": 4096, 
		"shadow_filter": 3, "shadow_distance": 80.0, "view_distance": 120.0, "pcss": true, "ssao": true, "ssao_quality": 1, "glow": true, "volumetric": false, 
		"vegetation": 2, "water": 2, "clouds": true, "ssil": true, "lights": 14, "light_shadows": 2, "rain_drops": 0.7, "trees": 0.0}, 
	{"msaa": 0, "fxaa": false, "smaa": true, "taa": false, "aniso": 16, "shadows": true, "shadow_splits": 4, "shadow_size": 4096, 
		"shadow_filter": 4, "shadow_distance": 120.0, "view_distance": 140.0, "pcss": true, "ssao": true, "ssao_quality": 2, "glow": true, "volumetric": true, 
		"vegetation": 2, "water": 2, "clouds": true, "ssil": true, "lights": 24, "light_shadows": 4, "rain_drops": 1.0, "trees": 0.0}, 
]


const ATMOSPHERE_NAMES: = ["CLEAR_DAY", "OVERCAST", "SUNSET", "FOGGY", "RAIN", "NIGHT", "DUSK", "SNOW", "NIGHT_SNOW", "DAWN"]
const SUNSET: = 2
const NIGHT: = 5
const DUSK: = 6
const SNOW: = 7
const NIGHT_SNOW: = 8
const DAWN: = 9
const ATMOSPHERES: = [
	{
		"sun_energy": 1.75, "sun_warmth": 0.75, "sun_tint": Color(1.0, 0.84, 0.58), "sun_pitch": 42.0, "sun_yaw": -38.0, 
		"ambient_energy": 1.08, "ambient_tint": Color(0.86, 0.92, 1.0), "shadow_opacity": 0.8, 
		"sky_top": Color(0.2, 0.43, 0.82), "sky_horizon": Color(0.68, 0.83, 0.95), "sky_ground": Color(0.5, 0.55, 0.52), 
		"fog_color": Color(0.7, 0.83, 0.95), "fog_begin": 55.0, "fog_end": 520.0, "fog_density": 0.8, "fog_aerial": 0.6, 
		"light_boost": 0.3, "cloud_cover": 0.42, "cloud_shadow": 0.32, "cloud_light": Color(1.0, 0.99, 0.96), "cloud_shade": Color(0.7, 0.78, 0.9), 
		"ground_mist": 0.0, "tonemap_exposure": 1.02, "adj_saturation": 1.2, "adj_contrast": 1.08, 
	}, 
	{
		"sun_energy": 0.42, "sun_warmth": 0.1, "sun_tint": Color(0.92, 0.94, 1.0), "sun_pitch": 60.0, "sun_yaw": -38.0, 
		"ambient_energy": 1.25, "ambient_tint": Color(0.86, 0.9, 0.97), "shadow_opacity": 0.5, 
		"sky_top": Color(0.5, 0.55, 0.62), "sky_horizon": Color(0.72, 0.75, 0.79), "sky_ground": Color(0.46, 0.48, 0.49), 
		"fog_color": Color(0.71, 0.74, 0.78), "fog_begin": 30.0, "fog_end": 330.0, "fog_density": 0.9, "fog_aerial": 0.35, 
		"light_boost": 0.65, "cloud_cover": 0.9, "cloud_shadow": 0.0, "cloud_light": Color(0.8, 0.82, 0.85), "cloud_shade": Color(0.52, 0.55, 0.6), 
		"ground_mist": 0.025, "tonemap_exposure": 0.98, "adj_saturation": 0.98, "adj_contrast": 1.03, 
	}, 
	{
		"sun_energy": 1.45, "sun_warmth": 1.0, "sun_tint": Color(1.0, 0.58, 0.3), "sun_pitch": 12.0, "sun_yaw": -105.0, 
		"ambient_energy": 0.72, "ambient_tint": Color(0.8, 0.76, 1.0), "shadow_opacity": 0.82, 
		"sky_top": Color(0.2, 0.27, 0.56), "sky_horizon": Color(1.0, 0.62, 0.36), "sky_ground": Color(0.42, 0.33, 0.33), 
		"fog_color": Color(0.98, 0.66, 0.45), "fog_begin": 40.0, "fog_end": 420.0, "fog_density": 0.85, "fog_aerial": 0.5, 
		"light_boost": 0.85, "cloud_cover": 0.5, "cloud_shadow": 0.25, "cloud_light": Color(1.0, 0.72, 0.48), "cloud_shade": Color(0.52, 0.4, 0.58), 
		"ground_mist": 0.02, "tonemap_exposure": 1.05, "adj_saturation": 1.16, "adj_contrast": 1.08, 
	}, 
	{
		"sun_energy": 0.55, "sun_warmth": 0.2, "sun_tint": Color(1.0, 0.95, 0.86), "sun_pitch": 40.0, "sun_yaw": -38.0, 
		"ambient_energy": 1.15, "ambient_tint": Color(0.84, 0.89, 0.96), "shadow_opacity": 0.45, 
		"sky_top": Color(0.6, 0.66, 0.72), "sky_horizon": Color(0.76, 0.8, 0.83), "sky_ground": Color(0.55, 0.58, 0.6), 
		"fog_color": Color(0.74, 0.78, 0.82), "fog_begin": 6.0, "fog_end": 95.0, "fog_density": 1.0, "fog_aerial": 0.1, 
		"light_boost": 0.65, "cloud_cover": 1.0, "cloud_shadow": 0.0, "cloud_light": Color(0.8, 0.83, 0.86), "cloud_shade": Color(0.66, 0.7, 0.74), 
		"ground_mist": 0.12, "tonemap_exposure": 1.0, "adj_saturation": 0.9, "adj_contrast": 1.0, 
	}, 
	{
		"sun_energy": 0.22, "sun_warmth": 0.0, "sun_tint": Color(0.78, 0.85, 0.96), "sun_pitch": 55.0, "sun_yaw": -38.0, 
		"ambient_energy": 1.12, "ambient_tint": Color(0.62, 0.72, 0.88), "shadow_opacity": 0.22, 
		"sky_top": Color(0.19, 0.23, 0.29), "sky_horizon": Color(0.45, 0.5, 0.55), "sky_ground": Color(0.2, 0.23, 0.26), 
		"fog_color": Color(0.4, 0.46, 0.52), "fog_begin": 4.0, "fog_end": 115.0, "fog_density": 1.0, "fog_aerial": 0.2, 
		"cloud_cover": 1.0, "cloud_shadow": 0.0, "cloud_light": Color(0.46, 0.51, 0.57), "cloud_shade": Color(0.22, 0.26, 0.32), 
		"ground_mist": 0.08, "tonemap_exposure": 1.0, "adj_saturation": 0.7, "adj_contrast": 1.07, 
		"light_boost": 1.0, "rain": 0.85, "vol_fog": 0.012, "wind_strength": 1.45, "cloud_speed": 1.8, "glow_intensity": 0.3, 
	}, 
	{

		"sun_energy": 0.1, "sun_warmth": 0.0, "sun_tint": Color(0.5, 0.6, 0.95), "sun_pitch": 5.0, "sun_yaw": -141.0, 
		"ambient_energy": 0.35, "ambient_tint": Color(0.42, 0.52, 0.92), "shadow_opacity": 0.45, 
		"sky_top": Color(0.012, 0.018, 0.055), "sky_horizon": Color(0.07, 0.1, 0.2), "sky_ground": Color(0.02, 0.025, 0.04), 
		"fog_color": Color(0.035, 0.05, 0.11), "fog_begin": 10.0, "fog_end": 195.0, "fog_density": 0.9, "fog_aerial": 0.25, 
		"light_boost": 1.85, "wind_strength": 1.25, "cloud_cover": 0.3, "cloud_shadow": 0.0, "cloud_light": Color(0.22, 0.27, 0.42), "cloud_shade": Color(0.04, 0.05, 0.09), 
		"ground_mist": 0.04, "tonemap_exposure": 0.85, "adj_saturation": 0.82, "adj_contrast": 1.0, "glow_intensity": 0.65, 
	}, 
	{

		"sun_energy": 0.85, "sun_warmth": 0.35, "sun_tint": Color(1.0, 0.86, 0.74), "sun_pitch": 22.0, "sun_yaw": -105.0, 
		"ambient_energy": 0.95, "ambient_tint": Color(0.86, 0.84, 0.96), "shadow_opacity": 0.7, 
		"sky_top": Color(0.22, 0.2, 0.38), "sky_horizon": Color(0.66, 0.56, 0.62), "sky_ground": Color(0.36, 0.33, 0.38), 
		"fog_color": Color(0.58, 0.53, 0.6), "fog_begin": 60.0, "fog_end": 480.0, "fog_density": 0.8, "fog_aerial": 0.45, 
		"light_boost": 1.15, "cloud_cover": 0.35, "cloud_shadow": 0.15, "cloud_light": Color(0.78, 0.66, 0.7), "cloud_shade": Color(0.4, 0.36, 0.48), 
		"ground_mist": 0.035, "tonemap_exposure": 1.05, "adj_saturation": 1.0, "adj_contrast": 1.06, 
	}, 
	{


		"sun_energy": 0.6, "sun_warmth": 0.15, "sun_tint": Color(0.95, 0.96, 1.0), "sun_pitch": 35.0, "sun_yaw": -38.0, 
		"ambient_energy": 1.2, "ambient_tint": Color(0.88, 0.92, 1.0), "shadow_opacity": 0.5, 
		"sky_top": Color(0.55, 0.6, 0.68), "sky_horizon": Color(0.82, 0.85, 0.9), "sky_ground": Color(0.6, 0.62, 0.66), 
		"fog_color": Color(0.82, 0.85, 0.9), "fog_begin": 20.0, "fog_end": 260.0, "fog_density": 0.9, "fog_aerial": 0.3, 
		"light_boost": 0.6, "cloud_cover": 0.95, "cloud_shadow": 0.0, "cloud_light": Color(0.9, 0.91, 0.94), "cloud_shade": Color(0.62, 0.65, 0.7), 
		"ground_mist": 0.03, "tonemap_exposure": 1.0, "adj_saturation": 0.92, "adj_contrast": 1.03, 
		"snow": 0.85, "wind_strength": 0.8, "cloud_speed": 0.7, 
	}, 
	{

		"sun_energy": 0.08, "sun_warmth": 0.0, "sun_tint": Color(0.55, 0.64, 0.95), "sun_pitch": 8.0, "sun_yaw": -141.0, 
		"ambient_energy": 0.42, "ambient_tint": Color(0.5, 0.58, 0.9), "shadow_opacity": 0.3, 
		"sky_top": Color(0.03, 0.04, 0.08), "sky_horizon": Color(0.12, 0.15, 0.24), "sky_ground": Color(0.05, 0.06, 0.09), 
		"fog_color": Color(0.09, 0.11, 0.18), "fog_begin": 6.0, "fog_end": 150.0, "fog_density": 0.95, "fog_aerial": 0.2, 
		"light_boost": 1.95, "cloud_cover": 0.9, "cloud_shadow": 0.0, "cloud_light": Color(0.24, 0.28, 0.4), "cloud_shade": Color(0.07, 0.08, 0.12), 
		"ground_mist": 0.04, "tonemap_exposure": 0.88, "adj_saturation": 0.8, "adj_contrast": 1.0, "glow_intensity": 0.65, 
		"snow": 0.85, "wind_strength": 0.8, "cloud_speed": 0.7, 
	}, 
	{
		"sun_energy": 0.95, "sun_warmth": 0.7, "sun_tint": Color(1.0, 0.76, 0.64), "sun_pitch": 10.0, "sun_yaw": 60.0, 
		"ambient_energy": 0.85, "ambient_tint": Color(0.86, 0.84, 0.98), "shadow_opacity": 0.72, 
		"sky_top": Color(0.3, 0.38, 0.64), "sky_horizon": Color(0.98, 0.78, 0.72), "sky_ground": Color(0.42, 0.39, 0.42), 
		"fog_color": Color(0.9, 0.8, 0.8), "fog_begin": 25.0, "fog_end": 380.0, "fog_density": 0.85, "fog_aerial": 0.4, 
		"light_boost": 0.9, "cloud_cover": 0.4, "cloud_shadow": 0.2, "cloud_light": Color(1.0, 0.82, 0.76), "cloud_shade": Color(0.5, 0.47, 0.62), 
		"ground_mist": 0.06, "tonemap_exposure": 1.03, "adj_saturation": 1.05, "adj_contrast": 1.05, 
	}, 
]

const CLOUD_SHADER: = "\r\nshader_type spatial;\r\n// Stylised drifting clouds on a dome around the camera (the sky itself stays static, so its ambient light is cheap).\r\nrender_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;\r\n\r\nuniform sampler2D noise : repeat_enable, filter_linear_mipmap;\r\nuniform float cover = 0.4;\r\nuniform float drift = 0.0;                 // set by the script (clouds keep moving while the game is paused / slowed otherwise)\r\nuniform vec3 light_col : source_color = vec3(1.0);\r\nuniform vec3 shade_col : source_color = vec3(0.7, 0.78, 0.9);\r\nuniform vec3 horizon_col : source_color = vec3(0.7, 0.83, 0.95);\r\nuniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);\r\n\r\nvarying vec3 wdir;\r\n\r\nfloat layers(vec2 uv, vec2 w) {\r\n\treturn texture(noise, uv * 0.10 + w).r * 0.60 + texture(noise, uv * 0.23 + w * 1.6).r * 0.28\r\n\t\t+ texture(noise, uv * 0.55 + w * 2.4).r * 0.12;\r\n}\r\n\r\nvoid vertex() {\r\n\twdir = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz;\r\n}\r\n\r\nvoid fragment() {\r\n\tvec3 d = normalize(wdir);\r\n\tif (d.y < 0.015) { discard; }\r\n\tvec2 uv = d.xz / (d.y + 0.16);                       // a flattened ceiling: clouds bunch up toward the horizon\r\n\tvec2 w = vec2(drift, drift * 0.35);\r\n\tfloat n = layers(uv, w);\r\n\tfloat edge = 1.0 - cover * 0.78;\r\n\tfloat dens = smoothstep(edge - 0.02, edge + 0.10, n);   // fairly crisp, chunky edges\r\n\t// lit from the sun's side: compare with the density a step toward the sun\r\n\tvec2 toward = normalize(sun_dir.xz + vec2(0.0001)) * 0.05;\r\n\tfloat lit = clamp(0.55 + (n - layers(uv + toward, w)) * 5.0, 0.0, 1.0);\r\n\tlit = mix(lit, 1.0, smoothstep(edge + 0.05, edge + 0.25, n) * 0.35);\r\n\tvec3 c = mix(shade_col, light_col, lit);\r\n\tfloat near_horizon = 1.0 - smoothstep(0.02, 0.30, d.y);\r\n\tc = mix(c, horizon_col, near_horizon * 0.75);             // distant clouds fade into the haze\r\n\tALBEDO = c;\r\n\tALPHA = dens * smoothstep(0.015, 0.10, d.y) * (1.0 - near_horizon * 0.35);\r\n}\r\n"











































var quality: = 2
var atmosphere: = 0
var p: = {}
var env: Environment
var sun: DirectionalLight3D
var sky_sun: DirectionalLight3D
var _glide_from: = Quaternion.IDENTITY
var _glide_to: = Quaternion.IDENTITY
var _glide_t: = 1.0
const GLIDE_SECS: = 1.0
var sky_material: ProceduralSkyMaterial
var viewport: Viewport
var cave: = false
var dungeon: = false
var sheltered: = false
var clouds: MeshInstance3D
var cloud_material: ShaderMaterial
var camera: Camera3D
var _tree_cam: = Vector3(1000000000.0, 0, 0)
var cloud_drift: = 0.0
var cloud_noise: ImageTexture
var fog_lift: = 0.0
var far_extra: = 0.0
const AIR_BLUE: = Color(0.58, 0.7, 0.88)
var _shadowed: Array = []
var overrides: = {}

const OPTION_KEYS: = ["aa", "shadow", "ao", "bloom", "haze", "mist", "veg", "trees", "water", "view", "scale"]
const VIEW_CHOICES: = [50.0, 70.0, 90.0, 110.0, 130.0, 150.0]
const SCALE_CHOICES: = [1.0, 0.85, 0.75, 0.67, 0.5]
const WEB_SCALE_LOWEST: = 0.4
var web_sharp: = false
var weather_fx: = true
var tweaks: = {}
var persist: = true
const TWEAK_KEYS: = ["msaa", "smaa", "fxaa", "taa", "pcss", "clouds", "ssil", "shadows", "ssao", "glow"]





const WEATHER_CYCLE: = 1800.0

const SPELL_BUILD: = 75.0
const SPELL_GREY: = 30.0
const SPELL_RAIN_IN: = 25.0
const SPELL_RAIN: = [150.0, 270.0]
const SPELL_RAIN_OUT: = 25.0
const SPELL_LINGER: = 30.0
const SPELL_CLEAR: = 90.0
const OVERCAST: = 1
const RAIN: = 4
var auto_weather: = not OS.has_feature("web_dev")
var _weather_wait: = 0.0
var _weather_last: = []




const DAY_CYCLE: = 3600.0
const PHASE_SECS: = [1680.0, 360.0, 360.0, 720.0, 480.0]
const PHASE_SKY: = [0, SUNSET, DUSK, NIGHT, DAWN]
const PHASE_SKY_WINTER: = [SNOW, SUNSET, DUSK, NIGHT_SNOW, DAWN]
const PHASE_FADE: = 120.0
const WINTER_SNOWFALL: = 0.85
var clock_offset: = 0.0
var cycle_pin: = -1.0
var cycle_speed: = 1.0





const WINTER_MONTHS: = [12, 1, 2]
const SNOW_SETTLE_SECS: = 8.0
var winter: = false
var _snow_force: = float(OS.get_environment("SKULL_SNOW")) if OS.get_environment("SKULL_SNOW") != "" else -1.0
var _snow_now: = 0.0
var _snow_pushed: = -1.0
var _winter_wait: = 0.0
var _shadow_drift_wait: = 0.0




var _web_edges: ColorRect


func _setup_web_edges(owner: Node) -> void :
	var layer: = CanvasLayer.new()
	layer.layer = -128
	owner.add_child(layer)
	_web_edges = ColorRect.new()
	_web_edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_web_edges)
	_web_edges.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shader: = Shader.new()
	shader.code = "\r\nshader_type canvas_item;\r\nrender_mode unshaded, blend_disabled;\r\nuniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;\r\n\r\nfloat luma(vec3 rgb) {\r\n\treturn dot(rgb, vec3(0.299, 0.587, 0.114));\r\n}\r\n\r\nvoid fragment() {\r\n\tvec2 uv = SCREEN_UV;\r\n\tvec2 px = SCREEN_PIXEL_SIZE;\r\n\tvec3 centre = textureLod(scene, uv, 0.0).rgb;\r\n\tfloat nw = luma(textureLod(scene, uv - px, 0.0).rgb);\r\n\tfloat se = luma(textureLod(scene, uv + px, 0.0).rgb);\r\n\tfloat ne = luma(textureLod(scene, uv + vec2(px.x, -px.y), 0.0).rgb);\r\n\tfloat sw = luma(textureLod(scene, uv + vec2(-px.x, px.y), 0.0).rgb);\r\n\tfloat lo = min(min(nw, se), min(ne, sw));\r\n\tfloat hi = max(max(nw, se), max(ne, sw));\r\n\tvec2 tangent = vec2(sw + se - nw - ne, nw + sw - ne - se);\r\n\tfloat extent = max(abs(tangent.x), abs(tangent.y));\r\n\tif (extent > max(0.08, hi * 0.18)) {\r\n\t\tvec2 step_uv = 0.65 * px * tangent / extent;\r\n\t\tvec3 smooth_rgb = (textureLod(scene, uv + step_uv, 0.0).rgb + textureLod(scene, uv - step_uv, 0.0).rgb) * 0.5;\r\n\t\tcentre = mix(centre, smooth_rgb, 0.75 * smoothstep(0.05, 0.25, hi - lo));\r\n\t}\r\n\tCOLOR = vec4(centre, 1.0);\r\n}\r\n"




























	var material: = ShaderMaterial.new()
	material.shader = shader
	_web_edges.material = material


func setup(owner: Node, vp: Viewport) -> void :
	viewport = vp
	if OS.has_feature("web"):
		_setup_web_edges(owner)
	env = Environment.new()
	var sky: = Sky.new()
	sky_material = ProceduralSkyMaterial.new()
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_256


	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.sky = sky
	var we: = WorldEnvironment.new()
	we.environment = env
	owner.add_child(we)
	sun = DirectionalLight3D.new()
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	owner.add_child(sun)

	sky_sun = DirectionalLight3D.new()
	sky_sun.sky_mode = DirectionalLight3D.SKY_MODE_SKY_ONLY
	sky_sun.shadow_enabled = false
	owner.add_child(sky_sun)
	var noise: = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.55
	var img: = noise.get_seamless_image(512, 512)
	img.generate_mipmaps()
	cloud_noise = ImageTexture.create_from_image(img)
	RenderingServer.global_shader_parameter_add("rain_wet", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0)
	RenderingServer.global_shader_parameter_add("rain_time", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0)
	RenderingServer.global_shader_parameter_add("roof_cut_y", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 1000000000.0)
	RenderingServer.global_shader_parameter_add("roof_cut_rect", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO)
	RenderingServer.global_shader_parameter_add("roof_cut_floor", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 1000000000.0)
	RenderingServer.global_shader_parameter_add("light_glow", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.35)

	_defaults()
	_load_quality()
	apply_preset(quality, false)
	_apply_tweaks()
	_apply_atmosphere_values()
	_load_look()
	_update_winter()
	if auto_weather:
		_update_weather(true)
	_snow_now = _snow_target()
	_push_snow()
	apply()



func attach_camera(cam: Camera3D) -> void :
	cloud_material = ShaderMaterial.new()
	var sh: = Shader.new()
	sh.code = CLOUD_SHADER
	cloud_material.shader = sh
	cloud_material.set_shader_parameter("noise", cloud_noise)
	cloud_material.render_priority = -100
	var dome: = SphereMesh.new()
	dome.radius = cam.far * 0.9
	dome.height = cam.far * 1.8
	dome.radial_segments = 32
	dome.rings = 16
	clouds = MeshInstance3D.new()
	clouds.mesh = dome
	clouds.material_override = cloud_material
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	clouds.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	clouds.layers = DETAIL_LAYER
	clouds.extra_cull_margin = 16384.0
	cam.add_child(clouds)
	var mist: = preload("res://ground_mist.gd").new()
	mist.setup(self)
	cam.add_child(mist)
	camera = cam
	_apply_far()
	apply()



func tick(delta: float) -> void :
	if cloud_material == null:
		return
	if _glide_t < 1.0:
		_glide_t = minf(1.0, _glide_t + delta / GLIDE_SECS)
		sun.quaternion = _glide_from.slerp(_glide_to, _glide_t)
	if auto_weather:
		_weather_wait -= delta
		if _weather_wait <= 0.0:
			_weather_wait = 1.0
			_update_weather(false)
	_winter_wait -= delta
	if _winter_wait <= 0.0:
		_winter_wait = 60.0
		_update_winter()
	_snow_now = move_toward(_snow_now, _snow_target(), delta / SNOW_SETTLE_SECS)
	_push_snow()
	if camera != null and float(p.get("trees", 0.0)) > 0.0 and camera.global_position.distance_squared_to(_tree_cam) > 0.25:
		_tree_cam = camera.global_position
		RenderingServer.global_shader_parameter_set("proc_cam", _tree_cam)
	cloud_drift = fmod(cloud_drift + delta * 0.0022 * float(p["cloud_speed"]), 1000.0)
	cloud_material.set_shader_parameter("drift", cloud_drift)


	_shadow_drift_wait -= delta
	if _shadow_drift_wait > 0.0:
		return
	_shadow_drift_wait = 0.1
	for i in range(_shadowed.size() - 1, -1, -1):
		var m = (_shadowed[i] as WeakRef).get_ref()
		if m == null:
			_shadowed.remove_at(i)
		else:
			(m as ShaderMaterial).set_shader_parameter("cloud_drift", cloud_drift)


static func is_winter(unix_time: float) -> bool:
	return int(Time.get_datetime_dict_from_unix_time(int(unix_time))["month"]) in WINTER_MONTHS



func _update_winter() -> void :
	winter = _snow_force > 0.0 if _snow_force >= 0.0 else (auto_weather and is_winter(Time.get_unix_time_from_system()))



func snow_now() -> float:
	return maxf(_snow_pushed, 0.0)


func _snow_target() -> float:
	if _snow_force >= 0.0:
		return _snow_force
	return 1.0 if winter or float(p.get("snow", 0.0)) > 0.01 else 0.0



func _push_snow() -> void :
	var v: = 0.0 if (cave or dungeon or sheltered) else _snow_now
	if v != _snow_pushed:
		_snow_pushed = v
		RenderingServer.global_shader_parameter_set("snow_cover", v)



func track_clouds(m: ShaderMaterial) -> void :
	_shadowed.append(weakref(m))
	_push_cloud_shadow(m)


func _push_cloud_shadow(m: ShaderMaterial) -> void :
	if cloud_noise == null:
		return
	var on: bool = bool(p.get("clouds", true)) and not cave and not dungeon
	m.set_shader_parameter("cloud_noise", cloud_noise)
	m.set_shader_parameter("cloud_cover", float(p["cloud_cover"]))
	m.set_shader_parameter("cloud_shadow", float(p["cloud_shadow"]) if on else 0.0)



func _defaults() -> void :
	p = {
		"sun_angular": 0.9, 
		"shadow_blur": 1.2, "shadow_bias": 0.03, "shadow_normal_bias": 1.6, 
		"ssao_intensity": 1.25, "ssao_radius": 0.9, 
		"glow_intensity": 0.18, 
		"cloud_speed": 1.0, 
		"grass_density": 1.0, "wind_strength": 1.0, 
		"batch_map": true, 
		"merge_objects": true, 
		"object_range": 0.75, 
		"brightness": 1.0, 
	}





static func preset_lights(q: int) -> int:
	if q == 0 and OS.has_feature("android"):
		return 0
	return int(PRESETS[q]["lights"])







static func preset_values(q: int) -> Dictionary:
	var out: Dictionary = (PRESETS[clampi(q, 0, PRESETS.size() - 1)] as Dictionary).duplicate()
	if OS.has_feature("web"):
		out["view_distance"] = [70.0, 90.0, 120.0, 120.0][clampi(q, 0, 3)]
	if OS.has_feature("web") and q >= 1:
		out["shadow_splits"] = 2
		if q == 1:
			out["shadow_size"] = 2048
			out["water"] = 0
	return out


func apply_preset(q: int, push: = true) -> void :
	if push:
		tweaks.clear()
	quality = clampi(q, 0, 2 if OS.has_feature("web") else 3)
	var preset: = preset_values(quality)
	for k in preset:
		p[k] = preset[k]
	p["lights"] = preset_lights(quality)
	_apply_overrides()
	if push:
		apply()
		changed.emit()
		save_choice()


func _apply_tweaks() -> void :
	for k in tweaks:
		p[k] = tweaks[k]



func set_override(name: String, index: int) -> void :
	overrides[name] = index
	apply_preset(quality)


func _apply_overrides() -> void :
	var aa: = int(overrides.get("aa", 0))
	if OS.has_feature("web") and aa >= 2:

		overrides["aa"] = 2
		p["msaa"] = 1
		p["smaa"] = false
		p["fxaa"] = false
		aa = -1
	match aa:
		1:
			p["msaa"] = 0
			p["smaa"] = false
			p["fxaa"] = false
		2, 3, 4, 5:
			p["msaa"] = int(overrides["aa"]) - 2
			p["smaa"] = true
			p["fxaa"] = false
	var sh: = int(overrides.get("shadow", 0))
	if sh == 1:
		p["shadows"] = false
	elif sh >= 2:
		var src: Dictionary = PRESETS[clampi(sh - 2, 0, 3)]
		for k in ["shadow_splits", "shadow_size", "shadow_filter", "shadow_distance", "pcss"]:
			p[k] = src[k]
		p["shadows"] = true
	if int(overrides.get("ao", 0)) > 0:
		p["ssao"] = int(overrides["ao"]) == 2
	if int(overrides.get("bloom", 0)) > 0:
		p["glow"] = int(overrides["bloom"]) == 2
	p["haze"] = int(overrides.get("haze", 0)) == 0
	if int(overrides.get("veg", 0)) > 0:
		p["vegetation"] = int(overrides["veg"]) - 1
	match int(overrides.get("trees", 0)):
		1:
			p["trees"] = 0.0
		2:
			p["trees"] = maxf(float(p["trees"]), 30.0)
	if int(overrides.get("water", 0)) > 0:
		p["water"] = int(overrides["water"]) - 1
	if int(overrides.get("view", 0)) > 0:
		p["view_distance"] = VIEW_CHOICES[clampi(int(overrides["view"]) - 1, 0, VIEW_CHOICES.size() - 1)]
	var sc: = scale_choices()
	p["render_scale"] = sc[clampi(int(overrides.get("scale", 0)), 0, sc.size() - 1)]



static func scale_choices() -> Array:

	var low: = OS.has_feature("web") or phone_lite()
	return SCALE_CHOICES + ([WEB_SCALE_LOWEST, 0.45] if low else []) + [0.55, 0.6, 0.65, 0.7, 0.8, 0.9, 0.95]


static var _lite: = -1
const LITE_RAM_GB: = 4.6
const LITE_FLAG: = "/storage/emulated/0/Android/data/online.skullslayer.client/files/force_lite"



static func phone_lite() -> bool:
	if _lite < 0:
		var ram: = float(memory_mb().get("total", -1))
		_lite = 1 if OS.has_feature("android") and ((ram > 0.0 and ram <= LITE_RAM_GB * 1024.0) or FileAccess.file_exists(LITE_FLAG)) else 0
	return _lite == 1




static func memory_mb() -> Dictionary:
	var m: = OS.get_memory_info()
	var mb: = func(v) -> int: return int(float(v) / 1048576.0) if float(v) > 0.0 else -1
	var out: = {"total": mb.call(m.get("physical", -1)), "available": mb.call(m.get("available", -1)), "free": mb.call(m.get("free", -1))}
	if out["total"] > 0 or not OS.has_feature("android"):
		return out
	var said: = []
	if OS.execute("cat", ["/proc/meminfo"], said, true) != 0 or said.is_empty():
		return out
	for line in str(said[0]).split("\n", false):
		var kv: = line.split(":", false)
		var key: = {"MemTotal": "total", "MemAvailable": "available", "MemFree": "free"}.get(kv[0].strip_edges(), "") as String if kv.size() == 2 else ""
		if key != "":
			out[key] = int(kv[1].strip_edges().split(" ", false)[0]) / 1024
	return out



const LITE_SETTINGS: = {"gq": 0, "g_scale": 5, "g_view": 1, "g_bloom": 1, "weather_fx": false, "enhanced_fx": false}
const LITE_DONE: = "user://phone_lite.txt"




func phone_start(lite: bool) -> void :
	overrides.merge({"scale": int(LITE_SETTINGS["g_scale"]) if lite else 4, "view": 1, "bloom": 1}, true)
	apply_preset(0)


func _apply_atmosphere_values() -> void :
	for k in WEATHER_DEFAULTS:
		p[k] = WEATHER_DEFAULTS[k]
	for k in ATMOSPHERES[atmosphere]:
		p[k] = ATMOSPHERES[atmosphere][k]



func set_atmosphere(index: int) -> void :
	auto_weather = false
	_update_winter()
	atmosphere = clampi(index, 0, ATMOSPHERES.size() - 1)
	_apply_atmosphere_values()
	apply()
	changed.emit()
	save_choice()


func set_auto_weather(on: bool) -> void :
	if on == auto_weather:
		return
	auto_weather = on
	if on:
		_update_winter()
		_update_weather(true)
		_apply_weather()
		changed.emit()
		save_choice()
	else:
		set_atmosphere(atmosphere)



static func weather_at(now: float) -> Array:
	var k: = int(floor(now / WEATHER_CYCLE))
	var r: = RandomNumberGenerator.new()
	r.seed = k * 7919 + 104729
	var rain: = r.randf_range(SPELL_RAIN[0], SPELL_RAIN[1])
	var length: = SPELL_BUILD + SPELL_GREY + SPELL_RAIN_IN + float(SPELL_RAIN[1]) + SPELL_RAIN_OUT + SPELL_LINGER + SPELL_CLEAR
	var start: = r.randf_range(300.0, WEATHER_CYCLE - length - 60.0)
	var s: = now - float(k) * WEATHER_CYCLE - start

	var steps: = [[SPELL_BUILD, 0, OVERCAST], [SPELL_GREY, OVERCAST, OVERCAST], [SPELL_RAIN_IN, OVERCAST, RAIN], [rain, RAIN, RAIN], 
		[SPELL_RAIN_OUT, RAIN, OVERCAST], [SPELL_LINGER, OVERCAST, OVERCAST], [SPELL_CLEAR, OVERCAST, 0]]
	if s < 0.0:
		return [0, 0, 0.0]
	for st in steps:
		if s < float(st[0]):
			return [st[1], st[2], 0.0 if st[1] == st[2] else smoothstep(0.0, 1.0, s / float(st[0]))]
		s -= float(st[0])
	return [0, 0, 0.0]



func clock_now() -> float:
	var now: = (Time.get_unix_time_from_system() + clock_offset) * cycle_speed
	if cycle_pin >= 0.0:
		now = floorf(now / DAY_CYCLE) * DAY_CYCLE + cycle_pin
	return now



static func time_of_day_at(now: float, snowy: bool) -> Array:
	var sky: Array = PHASE_SKY_WINTER if snowy else PHASE_SKY
	var s: = fposmod(now, DAY_CYCLE)
	var i: = 0
	while i < PHASE_SECS.size() - 1 and s >= float(PHASE_SECS[i]):
		s -= float(PHASE_SECS[i])
		i += 1
	var prev: = (i + PHASE_SECS.size() - 1) % PHASE_SECS.size()
	var t: = smoothstep(0.0, 1.0, clampf(s / PHASE_FADE, 0.0, 1.0))
	var day: = (t if i == 0 else 0.0) + (1.0 - t if prev == 0 else 0.0)
	return [sky[prev], sky[i], t, day]



func _update_weather(force: bool) -> void :
	var now: = clock_now()
	var tod: = time_of_day_at(now, winter)
	tod[2] = snappedf(float(tod[2]), 0.002)
	tod[3] = snappedf(float(tod[3]), 0.002)
	var w: = weather_at(now)
	w[2] = snappedf(float(w[2]), 0.002)
	var key: = [tod, w, winter]
	if not force and key == _weather_last:
		return
	_weather_last = key
	var sky: = _mix(_atmos(int(tod[0])), _atmos(int(tod[1])), float(tod[2]))
	if int(w[0]) != 0 or int(w[1]) != 0:
		var spell: = _mix(sky if int(w[0]) == 0 else _atmos(int(w[0])), sky if int(w[1]) == 0 else _atmos(int(w[1])), float(w[2]))
		sky = _mix(sky, spell, float(tod[3]))
	if winter:
		sky["snow"] = maxf(float(sky.get("snow", 0.0)), WINTER_SNOWFALL)
	for k in sky:
		p[k] = sky[k]
	if not force:
		_apply_weather(true)



static func _atmos(i: int) -> Dictionary:
	var d: Dictionary = WEATHER_DEFAULTS.duplicate()
	d.merge(ATMOSPHERES[i], true)
	return d



static func _mix(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out: = {}
	for k in a:
		var va = a[k]
		var vb = b.get(k, va)
		if (va is float or va is int) and (vb is float or vb is int):
			out[k] = lerpf(float(va), float(vb), t)
		elif va is Color and vb is Color:
			out[k] = (va as Color).lerp(vb, t)
		else:
			out[k] = vb if t >= 0.5 else va
	for k in b:
		if not out.has(k):
			out[k] = b[k]
	return out


func set_param(key: String, value) -> void :
	p[key] = value
	if key in TWEAK_KEYS:
		tweaks[key] = value
		save_choice()
	apply()
	if key in ["grass_density", "wind_strength", "vegetation", "water", "view_distance", "object_range"]:
		changed.emit()



func sun_direction() -> Vector3:
	return sun.global_transform.basis.z if sun.is_inside_tree() else Vector3.UP



func apply() -> void :
	RenderingServer.global_shader_parameter_set("proc_trees", float(p.get("trees", 0.0)))
	preload("res://proc_trees.gd").enabled = float(p.get("trees", 0.0)) > 0.0
	preload("res://proc_trees.gd").distance = float(p.get("trees", 0.0))


	var msaa: = int(p["msaa"])
	if _web_edges != null:

		msaa = clampi(msaa, 0, 1)
		p["msaa"] = msaa
		_web_edges.visible = msaa == 0 and (p.get("smaa", false) or p["fxaa"])
		viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	elif RenderingServer.get_current_rendering_method() == "gl_compatibility":

		if p.get("smaa", false):
			msaa = maxi(msaa, 2)
		elif p["fxaa"]:
			msaa = maxi(msaa, 1)
		viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	else:
		viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if p.get("smaa", false) else (
			Viewport.SCREEN_SPACE_AA_FXAA if p["fxaa"] else Viewport.SCREEN_SPACE_AA_DISABLED)
	viewport.msaa_3d = MSAA[msaa]

	var scale: = float(p.get("render_scale", 1.0))
	if OS.has_feature("web") and not web_sharp:


		scale = maxf(0.25, scale / maxf(1.0, float(JavaScriptBridge.eval("window.devicePixelRatio || 1"))))
	viewport.scaling_3d_scale = scale

	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if scale < 0.999 and not OS.has_feature("android") and RenderingServer.get_current_rendering_method() != "gl_compatibility" else Viewport.SCALING_3D_MODE_BILINEAR


	viewport.fsr_sharpness = 1.0
	viewport.use_taa = bool(p["taa"])
	viewport.texture_mipmap_bias = -0.35
	viewport.anisotropic_filtering_level = {1: Viewport.ANISOTROPY_DISABLED, 2: Viewport.ANISOTROPY_2X, 4: Viewport.ANISOTROPY_4X, 
		8: Viewport.ANISOTROPY_8X, 16: Viewport.ANISOTROPY_16X}.get(int(p["aniso"]), Viewport.ANISOTROPY_4X)


	_apply_sun_light()
	sun.light_specular = 0.4
	sun.light_angular_distance = float(p["sun_angular"]) if p.get("pcss", false) else 0.0
	sky_sun.light_angular_distance = sun.light_angular_distance
	sun.shadow_enabled = bool(p["shadows"]) and not dungeon
	sun.shadow_bias = float(p["shadow_bias"])
	sun.shadow_normal_bias = float(p["shadow_normal_bias"])
	sun.shadow_blur = float(p["shadow_blur"])
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if int(p["shadow_splits"]) <= 2\
	else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = minf(float(p["shadow_distance"]), float(p["view_distance"]))
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_split_1 = 0.06
	sun.directional_shadow_split_2 = 0.2
	sun.directional_shadow_split_3 = 0.5
	sun.directional_shadow_fade_start = 0.85
	RenderingServer.directional_shadow_atlas_set_size(int(p["shadow_size"]), true)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		[RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, 
			RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][clampi(int(p["shadow_filter"]), 0, 4)])
	_apply_sky()
	_apply_environment()




func _apply_weather(glide: = false) -> void :
	_apply_sun_light(glide)
	_apply_sky()
	_apply_environment()



func _apply_sun_light(glide: = false) -> void :
	var tint: Color = p["sun_tint"]
	sky_sun.rotation_degrees = Vector3(-34.0, 40.0, 0) if cave else Vector3( - float(p["sun_pitch"]), float(p["sun_yaw"]), 0)
	if glide:
		_glide_from = sun.quaternion
		_glide_to = sky_sun.quaternion
		_glide_t = 0.0
	else:
		sun.rotation_degrees = sky_sun.rotation_degrees
		_glide_t = 1.0
	sun.light_color = Color(1.0, 0.42, 0.14) if cave else Color(1.0, 1.0, 1.0).lerp(tint, float(p["sun_warmth"]))
	sun.light_energy = 0.7 if cave else (0.0 if dungeon else float(p["sun_energy"]))
	sun.shadow_opacity = float(p["shadow_opacity"])
	sky_sun.light_color = sun.light_color
	sky_sun.light_energy = sun.light_energy
	if WebColour.on():
		_web_sun()






func _web_sun() -> void :
	if sun.light_energy <= 0.0 or not bool(p["shadows"]):
		return
	var sky: = _web_sky_light()
	var lin: = sun.light_color.srgb_to_linear()
	var angle: = maxf(sin(deg_to_rad(34.0 if cave else float(p["sun_pitch"]))), 0.5)
	var full: = Vector3.ZERO
	var shade: = Vector3.ZERO
	for i in 3:
		var light: float = lin[i] * sun.light_energy * angle
		full[i] = _web_added(sky[i], light) / angle
		shade[i] = _web_added(sky[i], light * (1.0 - sun.shadow_opacity)) / angle
	var peak: = maxf(full[full.max_axis_index()], 0.0001)
	sun.light_color = Color(full.x / peak, full.y / peak, full.z / peak).linear_to_srgb()
	sun.light_energy = peak
	sun.shadow_opacity = clampf(1.0 - (shade.x + shade.y + shade.z) / maxf(full.x + full.y + full.z, 0.0001), 0.0, 1.0)



func _web_sky_light() -> Vector3:
	if cave:
		var c: = Color(0.7, 0.34, 0.22).srgb_to_linear() * 1.05
		return Vector3(c.r, c.g, c.b)
	var tint: = (p["ambient_tint"] as Color).srgb_to_linear() * (0.25 * float(p["ambient_energy"]) * float(p["brightness"]))
	var top: = (p["sky_horizon"] as Color).srgb_to_linear().lerp((p["sky_top"] as Color).srgb_to_linear(), 0.85) * 0.75
	return Vector3(tint.r + top.r, tint.g + top.g, tint.b + top.b)



static func _web_added(sky: float, light: float) -> float:
	if light <= 0.0:
		return 0.0
	const TONE: = 0.25
	var d: = 1.055 * (pow(TONE * (sky + light), 1.0 / 2.4) - pow(TONE * sky, 1.0 / 2.4))
	return pow((d + 0.055) / 1.055, 2.4) / TONE


func _apply_sky() -> void :

	sky_material.sky_top_color = p["sky_top"]
	sky_material.sky_horizon_color = p["sky_horizon"]
	sky_material.ground_horizon_color = p["sky_horizon"]
	sky_material.ground_bottom_color = p["sky_ground"]
	sky_material.sky_curve = 0.12
	sky_material.ground_curve = 0.05
	sky_material.sky_energy_multiplier = 1.0
	sky_material.sun_angle_max = 18.0
	sky_material.sun_curve = 0.12
	sky_material.use_debanding = true


	if clouds != null:
		clouds.visible = bool(p.get("clouds", true)) and not cave and not dungeon and float(p["cloud_cover"]) > 0.01
		cloud_material.set_shader_parameter("cover", float(p["cloud_cover"]))
		cloud_material.set_shader_parameter("light_col", (p["cloud_light"] as Color).lerp(sun.light_color, 0.25))
		cloud_material.set_shader_parameter("shade_col", p["cloud_shade"])
		cloud_material.set_shader_parameter("horizon_col", p["sky_horizon"])
		cloud_material.set_shader_parameter("sun_dir", sun.basis.z)
	for w in _shadowed:
		var m = (w as WeakRef).get_ref()
		if m != null:
			_push_cloud_shadow(m)






func set_fog_lift(v: float) -> void :
	fog_lift = v
	if env == null or cave or dungeon:
		return
	_haze_range()
	_apply_far()




func _haze_range() -> void :
	var vd: = float(p["view_distance"])
	var up: = clampf(fog_lift / 300.0, 0.0, 1.0)
	env.fog_depth_begin = minf(float(p["fog_begin"]), vd * 0.25) + fog_lift * 0.6
	env.fog_depth_end = minf(maxf(float(p["fog_end"]), float(p["fog_begin"]) + 10.0), vd) + fog_lift * 2.2
	env.fog_light_color = (p["fog_color"] as Color).lerp(AIR_BLUE, up * 0.65)
	env.fog_aerial_perspective = float(p["fog_aerial"]) * (1.0 - minf(up * 4.0, 1.0)) * (0.0 if OS.has_feature("android") else 1.0)



func set_far_extra(v: float) -> void :
	far_extra = v
	_apply_far()


func _apply_far() -> void :
	if camera == null:
		return
	var far: = 140.0 if (cave or dungeon) else float(p["view_distance"]) + 40.0 + maxf(fog_lift * 2.2, far_extra)
	camera.far = far
	if clouds != null and clouds.mesh is SphereMesh:
		(clouds.mesh as SphereMesh).radius = far * 0.9
		(clouds.mesh as SphereMesh).height = far * 1.8


func _apply_environment() -> void :
	if cave:

		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.03, 0.005, 0.0)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.7, 0.34, 0.22)
		env.ambient_light_energy = 1.05
		env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		env.fog_light_color = Color(0.2, 0.045, 0.01)
		env.fog_depth_begin = 8.0
		env.fog_depth_end = 70.0
		env.fog_density = 1.0
		env.fog_aerial_perspective = 0.0
		env.volumetric_fog_enabled = bool(p["volumetric"])
		env.volumetric_fog_density = 0.007
		env.volumetric_fog_albedo = Color(0.35, 0.12, 0.05)
		env.volumetric_fog_emission = Color(1.0, 0.3, 0.05)
		env.volumetric_fog_emission_energy = 0.1
		env.volumetric_fog_length = 80.0
		env.volumetric_fog_ambient_inject = 0.3
		env.volumetric_fog_anisotropy = 0.35
	elif dungeon:
		env.volumetric_fog_enabled = false
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.02, 0.025, 0.03)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.62, 0.66, 0.78)
		env.ambient_light_energy = 0.62
		env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		env.fog_light_color = Color(0.02, 0.025, 0.03)
		env.fog_depth_begin = 6.0
		env.fog_depth_end = 46.0
		env.fog_density = 1.0
		env.fog_aerial_perspective = 0.0
	else:


		var vf: = float(p.get("vol_fog", 0.0))
		env.volumetric_fog_enabled = bool(p.get("volumetric", false)) and vf > 0.0
		env.volumetric_fog_density = vf
		env.volumetric_fog_albedo = p["fog_color"]
		env.volumetric_fog_emission = Color(0, 0, 0)
		env.volumetric_fog_emission_energy = 0.0
		env.volumetric_fog_length = 70.0
		env.volumetric_fog_ambient_inject = 0.5
		env.volumetric_fog_anisotropy = 0.25
		env.background_mode = Environment.BG_SKY
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_color = p["ambient_tint"]
		env.ambient_light_sky_contribution = 0.75
		env.ambient_light_energy = float(p["ambient_energy"]) * float(p["brightness"])
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
		_haze_range()
		env.fog_density = maxf(float(p["fog_density"]), 0.95)
	_apply_far()
	env.fog_enabled = (cave or dungeon or bool(p.get("haze", true))) and (WebColour.on() or RenderingServer.get_current_rendering_method() != "gl_compatibility")
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_curve = 1.4
	env.fog_sun_scatter = 0.0 if (cave or dungeon or OS.has_feature("android")) else 0.12
	if OS.has_feature("android"):
		env.fog_aerial_perspective = 0.0
	env.fog_sky_affect = 1.0 if (cave or dungeon) else 0.0


	env.ssao_enabled = bool(p["ssao"]) and not WebColour.on()
	env.ssao_intensity = float(p["ssao_intensity"])
	env.ssao_radius = float(p["ssao_radius"])
	env.ssao_power = 1.6
	env.ssao_detail = 0.6
	env.ssao_horizon = 0.06
	env.ssao_sharpness = 0.9
	env.ssao_light_affect = 0.15
	RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW, 
		RenderingServer.ENV_SSAO_QUALITY_MEDIUM][clampi(int(p["ssao_quality"]), 0, 2)], true, 0.5, 2, 50.0, 300.0)


	env.ssil_enabled = bool(p.get("ssil", false)) and not cave and not dungeon
	env.ssil_radius = 4.0
	env.ssil_intensity = 1.1
	env.ssil_sharpness = 0.98
	env.ssil_normal_rejection = 1.0


	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC


	var gl: = RenderingServer.get_current_rendering_method() == "gl_compatibility" and not WebColour.on()
	env.tonemap_exposure = float(p["tonemap_exposure"]) * (0.9 if gl else 1.0)
	env.tonemap_white = 5.0
	env.adjustment_enabled = true
	env.adjustment_contrast = lerpf(1.0, float(p["adj_contrast"]), 0.25 if gl else 1.0)
	env.adjustment_saturation = lerpf(1.0, float(p["adj_saturation"]), 0.25 if gl else 1.0)
	env.glow_enabled = bool(p["glow"])
	env.glow_intensity = 0.55 if cave else float(p["glow_intensity"])
	env.glow_strength = 1.15 if cave else 0.9
	env.glow_bloom = 0.12 if cave else 0.0
	env.glow_hdr_threshold = 1.0 if cave else 1.15
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN if cave else Environment.GLOW_BLEND_MODE_SOFTLIGHT


func set_dungeon(inside: bool) -> void :
	if inside == dungeon:
		return
	dungeon = inside
	apply()




func set_sheltered(inside: bool) -> void :
	if inside == sheltered:
		return
	sheltered = inside
	_push_snow()


func set_cave(inside: bool) -> void :
	if inside == cave:
		return
	cave = inside
	apply()




func _load_quality() -> void :
	var cfg: = ConfigFile.new()
	if cfg.load(CONFIG_PATH) == OK:
		quality = int(cfg.get_value("graphics", "quality", quality))
		atmosphere = clampi(int(cfg.get_value("graphics", "atmosphere", 0)), 0, ATMOSPHERES.size() - 1)
		if int(cfg.get_value("graphics", "weather_version", 0)) < 1 and atmosphere == DUSK:
			atmosphere = 0
		auto_weather = bool(cfg.get_value("graphics", "auto_weather", auto_weather))
		for k in OPTION_KEYS:
			if cfg.has_section_key("options", k):
				overrides[k] = int(cfg.get_value("options", k))
		if int(cfg.get_value("graphics", "choice_version", 0)) == 1:
			for k in TWEAK_KEYS:
				if cfg.has_section_key("tweaks", k):
					tweaks[k] = cfg.get_value("tweaks", k)
	elif RenderingServer.get_video_adapter_type() != RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
		quality = 0



static func saved_choices() -> Dictionary:
	var out: = {}
	var cfg: = ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return out
	if cfg.has_section_key("graphics", "quality"):
		out["gq"] = int(cfg.get_value("graphics", "quality"))
	if cfg.has_section_key("graphics", "atmosphere"):
		out["atmos"] = int(cfg.get_value("graphics", "atmosphere"))
		if int(cfg.get_value("graphics", "weather_version", 0)) < 1 and out["atmos"] == DUSK:
			out["atmos"] = 0
	if cfg.has_section_key("graphics", "auto_weather"):
		out["weather_auto"] = bool(cfg.get_value("graphics", "auto_weather"))
	for k in OPTION_KEYS:
		if cfg.has_section_key("options", k):
			out["g_" + k] = int(cfg.get_value("options", k))
	if OS.has_feature("web") and out.has("g_aa"):
		out["g_aa"] = clampi(int(out["g_aa"]), 0, 2)
	return out



func _load_look() -> void :
	var cfg: = ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK or not cfg.has_section("look") or int(cfg.get_value("graphics", "look_version", 0)) != 2:
		return
	if int(cfg.get_value("graphics", "look_atmosphere", 0)) != atmosphere:
		return
	for k in cfg.get_section_keys("look"):
		p[k] = cfg.get_value("look", k)



func save_choice() -> void :
	if not persist:
		return
	var cfg: = ConfigFile.new()
	cfg.load(CONFIG_PATH)
	cfg.set_value("graphics", "quality", quality)
	cfg.set_value("graphics", "atmosphere", atmosphere)
	cfg.set_value("graphics", "auto_weather", auto_weather)
	cfg.set_value("graphics", "weather_version", 1)
	cfg.set_value("graphics", "choice_version", 1)
	for k in overrides:
		cfg.set_value("options", k, int(overrides[k]))
	if cfg.has_section("tweaks"):
		cfg.erase_section("tweaks")
	for k in tweaks:
		cfg.set_value("tweaks", k, tweaks[k])
	cfg.save(CONFIG_PATH)



func save() -> void :
	var cfg: = ConfigFile.new()
	cfg.set_value("graphics", "quality", quality)
	cfg.set_value("graphics", "atmosphere", atmosphere)
	cfg.set_value("graphics", "look_version", 2)
	cfg.set_value("graphics", "look_atmosphere", atmosphere)
	for k in PARAM_INFO:
		cfg.set_value("look", k, p[k])
	cfg.save(CONFIG_PATH)
	save_choice()

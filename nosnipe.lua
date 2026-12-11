-- NoSnipe for OBS: covers the parts of Rocket League that Streamer Mode leaves on screen,
-- and mutes the game on stream while you are in a queue.
-- It only reads the picture OBS already captures. Nothing touches the game.
--
-- Install: Tools > Scripts > + > nosnipe.lua, pick your game capture and game audio,
-- then add the "NoSnipe Mask" source at the TOP of your game scene.

local obs = obslua
local ffi = require("ffi")
local bit = require("bit")

ffi.cdef[[
typedef struct obs_source obs_source_t;
typedef struct gs_texture_render gs_texrender_t;
typedef struct gs_texture gs_texture_t;
typedef struct gs_stage_surface gs_stagesurf_t;
obs_source_t *obs_get_source_by_name(const char *name);
void obs_source_release(obs_source_t *source);
void obs_source_video_render(obs_source_t *source);
uint32_t obs_source_get_width(obs_source_t *source);
uint32_t obs_source_get_height(obs_source_t *source);
gs_texrender_t *gs_texrender_create(int format, int zsformat);
void gs_texrender_destroy(gs_texrender_t *texrender);
bool gs_texrender_begin(gs_texrender_t *texrender, uint32_t cx, uint32_t cy);
void gs_texrender_end(gs_texrender_t *texrender);
void gs_texrender_reset(gs_texrender_t *texrender);
gs_texture_t *gs_texrender_get_texture(const gs_texrender_t *texrender);
gs_stagesurf_t *gs_stagesurface_create(uint32_t width, uint32_t height, int format);
void gs_stagesurface_destroy(gs_stagesurf_t *stagesurf);
void gs_stage_texture(gs_stagesurf_t *dst, gs_texture_t *src);
bool gs_stagesurface_map(gs_stagesurf_t *stagesurf, uint8_t **data, uint32_t *linesize);
void gs_stagesurface_unmap(gs_stagesurf_t *stagesurf);
void gs_ortho(float left, float right, float top, float bottom, float znear, float zfar);
void gs_blend_state_push(void);
void gs_blend_state_pop(void);
void gs_blend_function(int src, int dest);
]]

local lib = ffi.load("obs")
local GS_RGBA, GS_ZS_NONE, GS_BLEND_ZERO, GS_BLEND_ONE = 3, 0, 0, 1

-- Every position below is measured on a 2560x1440 picture and scaled to yours.
local REF_W, REF_H = 2560, 1440

local NAVY = { 0, 15, 29 }
local SIG = {
    panel = { {1128,410,1128,403}, {1137,411,1137,404}, {1260,411,1260,404}, {1131,412,1131,405}, {1235,412,1235,405}, {1387,412,1387,405}, {1273,413,1273,406}, {1322,414,1322,407}, {1340,415,1340,408}, {1396,416,1396,409}, {1142,418,1142,425}, {1199,419,1206,419}, {1272,420,1272,427}, {1358,421,1351,421}, {1219,423,1212,423}, {1358,424,1365,424}, {1200,426,1193,426}, {1251,427,1244,427}, {1238,428,1238,435}, {1157,429,1157,436}, {1321,429,1314,429}, {1289,430,1289,423}, {1223,431,1223,424}, {1221,432,1221,439}, {1155,433,1148,433}, {1186,434,1186,441}, {1188,435,1188,442}, {1154,436,1147,436}, {1141,437,1134,437}, {1283,438,1276,438}, {1371,439,1364,439}, {1152,441,1145,441}, {1234,442,1227,442}, {1305,443,1298,443}, {1356,444,1356,451}, {1136,446,1136,439}, {1333,446,1333,453}, {1170,447,1170,440}, {1377,447,1377,440}, {1172,448,1172,441} },
    ranks = { {2122,146,2122,139}, {2155,146,2155,139}, {2011,147,2011,140}, {2084,147,2084,140}, {2103,147,2103,140}, {2162,147,2162,140}, {2251,147,2251,140}, {2081,148,2081,141}, {2222,148,2222,141}, {2120,149,2120,142}, {2224,149,2224,142}, {2120,150,2120,143}, {2005,151,2005,144}, {2187,151,2187,144}, {2100,152,2093,152}, {2237,152,2237,141}, {2164,153,2157,153}, {2051,154,2058,154}, {2213,154,2206,154}, {2112,155,2105,155}, {2005,156,1998,156}, {2023,157,2030,157}, {2023,158,2030,158}, {2108,158,2108,151}, {2222,158,2229,158}, {2108,159,2108,152}, {2236,159,2229,159}, {2109,160,2109,153}, {2245,160,2252,160}, {2187,161,2180,161}, {2082,162,2075,162}, {2245,162,2252,162}, {2172,163,2172,170}, {2081,164,2081,171}, {2237,164,2237,171}, {2172,165,2172,172}, {2081,166,2081,173}, {2024,167,2024,174}, {2056,167,2056,174}, {2092,167,2092,160} },
    friends = { {2487,1348,2487,1341}, {2491,1349,2491,1342}, {2489,1350,2489,1343}, {2506,1350,2506,1343}, {2493,1351,2493,1344}, {2485,1352,2485,1345}, {2495,1352,2495,1345}, {2487,1353,2480,1353}, {2504,1353,2504,1346}, {2488,1354,2488,1343}, {2504,1354,2511,1354}, {2488,1355,2488,1344}, {2504,1355,2511,1355}, {2488,1356,2488,1345}, {2504,1356,2511,1356}, {2493,1357,2500,1357}, {2484,1358,2477,1358}, {2504,1358,2511,1358}, {2492,1359,2499,1359}, {2491,1360,2498,1360}, {2486,1361,2486,1368}, {2485,1362,2478,1362}, {2485,1363,2478,1363}, {2486,1364,2479,1364}, {2510,1364,2510,1357}, {2512,1365,2512,1358}, {2514,1367,2514,1360}, {2479,1369,2479,1362}, {2479,1370,2479,1363}, {2502,1370,2509,1370}, {2482,1371,2482,1364}, {2502,1371,2502,1378}, {2480,1372,2480,1365}, {2494,1372,2494,1379}, {2504,1372,2504,1379}, {2481,1373,2481,1380}, {2491,1373,2491,1380}, {2501,1373,2501,1380}, {2478,1374,2478,1381}, {2488,1374,2488,1381} },
    score = { {1153,430,1153,441}, {1731,430,1731,437}, {1193,431,1193,424}, {1343,431,1343,424}, {1473,431,1473,424}, {1732,431,1732,438}, {1813,431,1813,424}, {1455,432,1455,425}, {1201,433,1201,426}, {1475,433,1475,426}, {1188,434,1188,427}, {1809,434,1809,427}, {1460,435,1460,428}, {1183,436,1183,429}, {1590,436,1590,447}, {1151,437,1144,437}, {1328,437,1335,437}, {1568,437,1568,448}, {1618,437,1625,437}, {1754,437,1747,437}, {1193,438,1193,445}, {1488,438,1481,438}, {1726,438,1726,445}, {1296,439,1296,446}, {1583,439,1583,450}, {1310,440,1310,447}, {1577,440,1577,447}, {1831,440,1831,433}, {1319,441,1319,448}, {1564,441,1564,448}, {1593,441,1593,448}, {1174,442,1174,449}, {1475,442,1475,449}, {1619,442,1619,449}, {1328,443,1328,450}, {1714,443,1714,450}, {1177,444,1177,437}, {1314,444,1314,451}, {1435,444,1435,451}, {1566,444,1566,451} },
    chat = { {2491,1343,2491,1336}, {2499,1344,2499,1337}, {2481,1355,2474,1355}, {2505,1355,2498,1355}, {2481,1356,2474,1356}, {2504,1356,2497,1356}, {2478,1357,2471,1357}, {2484,1357,2484,1350}, {2507,1357,2514,1357}, {2480,1358,2473,1358}, {2503,1358,2503,1351}, {2509,1358,2516,1358}, {2480,1359,2473,1359}, {2503,1359,2503,1352}, {2509,1359,2516,1359}, {2480,1360,2473,1360}, {2503,1360,2496,1360}, {2509,1360,2516,1360}, {2480,1361,2473,1361}, {2503,1361,2496,1361}, {2509,1361,2516,1361}, {2480,1362,2473,1362}, {2503,1362,2496,1362}, {2509,1362,2516,1362}, {2480,1363,2473,1363}, {2503,1363,2496,1363}, {2509,1363,2516,1363}, {2480,1364,2480,1371}, {2503,1364,2496,1364}, {2509,1364,2509,1371}, {2481,1365,2481,1372}, {2504,1365,2497,1365}, {2510,1365,2510,1372}, {2483,1366,2483,1373}, {2505,1366,2498,1366}, {2480,1367,2480,1374}, {2503,1367,2496,1367}, {2480,1368,2480,1375}, {2504,1368,2497,1368}, {2506,1371,2506,1378} },
    dim = { {2487,1348,2487,1341}, {2491,1349,2491,1342}, {2490,1350,2490,1343}, {2485,1351,2485,1344}, {2503,1351,2503,1344}, {2490,1352,2490,1345}, {2483,1353,2483,1346}, {2494,1353,2494,1346}, {2485,1354,2478,1354}, {2496,1354,2496,1347}, {2487,1355,2480,1355}, {2504,1355,2511,1355}, {2490,1356,2490,1345}, {2507,1356,2500,1356}, {2493,1357,2500,1357}, {2485,1358,2478,1358}, {2504,1358,2511,1358}, {2490,1359,2490,1370}, {2487,1360,2480,1360}, {2485,1361,2485,1368}, {2505,1361,2505,1368}, {2506,1362,2499,1362}, {2507,1363,2514,1363}, {2509,1364,2509,1371}, {2489,1366,2496,1366}, {2514,1367,2514,1360}, {2480,1369,2480,1362}, {2481,1370,2481,1363}, {2476,1371,2476,1364}, {2497,1371,2497,1364}, {2476,1372,2476,1365}, {2487,1372,2487,1379}, {2502,1372,2502,1365}, {2479,1373,2479,1380}, {2490,1373,2490,1380}, {2501,1373,2501,1366}, {2479,1374,2479,1381}, {2490,1374,2490,1381}, {2501,1374,2501,1381}, {2484,1375,2484,1382} },
}

-- Areas read from the game picture: x0, y0, x1, y1
local CROPS = {
    bar = { 390, 0, 1920, 56 },
    panel = { 1100, 390, 1415, 470 },
    ranks = { 1980, 125, 2275, 190 },
    menu = { 2445, 1320, 2540, 1405 },
    score = { 1025, 320, 1875, 560 },
}

-- Areas covered on stream: x, y, width, height
local MASKS = {
    server = { { 0, 18, 450, 40 } },
    bar = { { 0, 0, 2560, 60 } },
    panel = { { 0, 360, 2560, 560 } },
    ranks = { { 150, 185, 1270, 165 }, { 185, 345, 2170, 660 } },
    banner = { { 0, 1250, 610, 190 } },
    score = { { 370, 290, 1570, 870 } },
}

local cfg = { video = "Game Capture", audio = "Game Capture", offset = 200, tail = 4 }
local targets, last_frame = {}, -1
local seen = {}          -- mask name -> frames left to keep it up
local HOLD_FRAMES = 12
local queue_now, queue_seen_at = false, 0
local muted_by_us, was_muted = false, false
local offset_source, offset_before = nil, 0
local color_logged = false

local function log(text) obs.script_log(obs.LOG_INFO, text) end

-- Reading the picture ---------------------------------------------------------

local function read_crop(source, name, sx, sy, test)
    local c = CROPS[name]
    local w, h = c[3] - c[1], c[4] - c[2]
    local t = targets[name]
    if not t then
        t = { render = lib.gs_texrender_create(GS_RGBA, GS_ZS_NONE),
              stage = lib.gs_stagesurface_create(w, h, GS_RGBA) }
        targets[name] = t
    end
    lib.gs_texrender_reset(t.render)
    if not lib.gs_texrender_begin(t.render, w, h) then return false end
    lib.gs_ortho(c[1] * sx, c[3] * sx, c[2] * sy, c[4] * sy, -100, 100)
    lib.gs_blend_state_push()
    lib.gs_blend_function(GS_BLEND_ONE, GS_BLEND_ZERO)
    lib.obs_source_video_render(source)
    lib.gs_blend_state_pop()
    lib.gs_texrender_end(t.render)

    lib.gs_stage_texture(t.stage, lib.gs_texrender_get_texture(t.render))
    local data, line = ffi.new("uint8_t*[1]"), ffi.new("uint32_t[1]")
    if not lib.gs_stagesurface_map(t.stage, data, line) then return false end
    local px, stride, x0, y0 = data[0], line[0], c[1], c[2]
    local function rgb(x, y)
        local i = (y - y0) * stride + (x - x0) * 4
        return px[i], px[i + 1], px[i + 2]
    end
    local result = test(rgb)
    lib.gs_stagesurface_unmap(t.stage)
    return result
end

local function lum(rgb, x, y)
    local r, g, b = rgb(x, y)
    return 0.299 * r + 0.587 * g + 0.114 * b
end

-- True when enough "text pixel is brighter than the pixel beside it" pairs agree.
local function matches(rgb, points, dx, dy, diff, ratio, floor)
    local total, ok, misses = #points, 0, 0
    local allowed = math.floor(total * 0.2)
    for i = 1, total do
        local p = points[i]
        local b = lum(rgb, p[1] + dx, p[2] + dy)
        local d = lum(rgb, p[3] + dx, p[4] + dy)
        if b - d > diff and b > d * ratio and b > floor then
            ok = ok + 1
        else
            misses = misses + 1
            if misses > allowed then return false end
        end
    end
    return ok >= total - allowed
end

-- The top queue bar is a flat navy strip ("Searching", "Joining").
-- Capture cards often get the colour range wrong, so the washed out and darkened
-- versions of the navy count too. They are matched tightly: a dimmed pause screen
-- is close to the washed out one.
local function is_bar(rgb)
    for _, shade in ipairs({ { NAVY, 16 }, { { 16, 29, 41 }, 4 }, { { 0, 0, 15 }, 8 } }) do
        local want, slack, hits = shade[1], shade[2], 0
        for _, x in ipairs({ 400, 600, 800, 1000, 1600, 1750, 1900 }) do
            for _, y in ipairs({ 6, 42 }) do
                local r, g, b = rgb(x, y)
                if math.abs(r - want[1]) < slack and math.abs(g - want[2]) < slack
                    and math.abs(b - want[3]) < slack then
                    hits = hits + 1
                end
            end
        end
        if hits >= 12 then return true end
    end
    return false
end

local function is_score(rgb)
    for _, dx in ipairs({ 0, -101 }) do        -- the board sits in one of two places
        for dy = -90, 90 do                    -- and moves up or down with team size
            if matches(rgb, SIG.score, dx, dy, 18, 1.18, 90) then return true end
        end
    end
    return false
end

local function analyse()
    local source = lib.obs_get_source_by_name(cfg.video)
    if source == nil then return end
    local w, h = lib.obs_source_get_width(source), lib.obs_source_get_height(source)
    if w > 0 and h > 0 then
        local sx, sy = w / REF_W, h / REF_H
        local found = {
            bar = read_crop(source, "bar", sx, sy, is_bar),
            panel = read_crop(source, "panel", sx, sy, function(rgb)
                return matches(rgb, SIG.panel, 0, 0, 25, 1.45, 55) end),
            ranks = read_crop(source, "ranks", sx, sy, function(rgb)
                return matches(rgb, SIG.ranks, 0, 0, 25, 1.45, 55) end),
            banner = read_crop(source, "menu", sx, sy, function(rgb)
                return matches(rgb, SIG.friends, 0, 0, 25, 1.45, 55)
                    or matches(rgb, SIG.dim, 0, 0, 6, 1.3, 14)
                    or matches(rgb, SIG.chat, 0, 0, 25, 1.45, 55) end),
            score = read_crop(source, "score", sx, sy, is_score),
        }
        for name, hit in pairs(found) do
            if hit then
                if not seen[name] then log(name .. " on") end
                seen[name] = HOLD_FRAMES
            elseif seen[name] then
                seen[name] = seen[name] - 1
                if seen[name] <= 0 then seen[name] = nil; log(name .. " off") end
            end
        end
        queue_now = found.bar or found.panel
        if found.bar and not color_logged then
            color_logged = true
            read_crop(source, "bar", sx, sy, function(rgb) log(string.format("bar colour %d %d %d", rgb(600, 6))) end)
        end
    end
    lib.obs_source_release(source)
end

-- Sound -------------------------------------------------------------------------

local function with_audio(fn)
    local source = obs.obs_get_source_by_name(cfg.audio)
    if source ~= nil then
        fn(source)
        obs.obs_source_release(source)
    end
end

local function restore_offset()
    if not offset_source then return end
    local source = obs.obs_get_source_by_name(offset_source)
    if source ~= nil then
        obs.obs_source_set_sync_offset(source, offset_before)
        obs.obs_source_release(source)
    end
    offset_source = nil
end

-- Game audio is held back a little so the mute lands before the queue sound does.
local function apply_offset()
    if offset_source == cfg.audio then
        with_audio(function(s) obs.obs_source_set_sync_offset(s, cfg.offset * 1000000) end)
        return
    end
    restore_offset()
    with_audio(function(s)
        offset_before = obs.obs_source_get_sync_offset(s)
        offset_source = cfg.audio
        obs.obs_source_set_sync_offset(s, cfg.offset * 1000000)
    end)
end

local function unmute()
    if not muted_by_us then return end
    with_audio(function(s) obs.obs_source_set_muted(s, was_muted) end)
    muted_by_us = false
    log("game sound back on")
end

local function tick()
    local now = os.clock()
    if queue_now then
        queue_seen_at = now
        if not muted_by_us then
            with_audio(function(s)
                was_muted = obs.obs_source_muted(s)
                obs.obs_source_set_muted(s, true)
                muted_by_us = true
                log("game sound muted")
            end)
        end
    elseif muted_by_us and now - queue_seen_at > cfg.tail then
        unmute()
    end
    if offset_source ~= cfg.audio then apply_offset() end
end

-- The mask source ---------------------------------------------------------------

local function draw(rect, effect, kx, ky)
    -- OBS forgets the colour after every draw, so set it each time.
    local colour = obs.vec4()
    obs.vec4_from_rgba(colour, 0xFF1D0F00)     -- the game's own dark navy (ABGR)
    obs.gs_effect_set_vec4(obs.gs_effect_get_param_by_name(effect, "color"), colour)
    while obs.gs_effect_loop(effect, "Solid") do
        obs.gs_matrix_push()
        obs.gs_matrix_translate3f(rect[1] * kx, rect[2] * ky, 0)
        obs.gs_draw_sprite(nil, 0, rect[3] * kx, rect[4] * ky)
        obs.gs_matrix_pop()
    end
end

local function canvas()
    local info = obs.obs_video_info()
    if obs.obs_get_video_info(info) then return info.base_width, info.base_height end
    return REF_W, REF_H
end

local mask_source = {}
mask_source.id = "nosnipe_mask"
mask_source.type = obs.OBS_SOURCE_TYPE_INPUT
mask_source.output_flags = bit.bor(obs.OBS_SOURCE_VIDEO, obs.OBS_SOURCE_CUSTOM_DRAW)
mask_source.get_name = function() return "NoSnipe Mask" end
mask_source.create = function() return {} end
mask_source.destroy = function() end
mask_source.get_width = function() local w = canvas(); return w end
mask_source.get_height = function() local _, h = canvas(); return h end
mask_source.video_render = function()
    local frame = obs.obs_get_video_frame_time()
    if frame ~= last_frame then
        last_frame = frame
        analyse()
    end
    local w, h = canvas()
    local effect = obs.obs_get_base_effect(obs.OBS_EFFECT_SOLID)
    for name, rects in pairs(MASKS) do
        if name == "server" or seen[name] then
            for _, rect in ipairs(rects) do draw(rect, effect, w / REF_W, h / REF_H) end
        end
    end
end

-- Script settings ----------------------------------------------------------------

function script_description()
    return "Covers the queue bar, ranks, your name banner, server ID and scoreboard on stream, " ..
           "and mutes game sound while you queue.\nAdd the \"NoSnipe Mask\" source at the top of your game scene."
end

function script_properties()
    local props = obs.obs_properties_create()
    local video = obs.obs_properties_add_list(props, "video", "Game capture",
        obs.OBS_COMBO_TYPE_EDITABLE, obs.OBS_COMBO_FORMAT_STRING)
    local audio = obs.obs_properties_add_list(props, "audio", "Game audio (muted in queue)",
        obs.OBS_COMBO_TYPE_EDITABLE, obs.OBS_COMBO_FORMAT_STRING)
    local sources = obs.obs_enum_sources()
    if sources ~= nil then
        for _, s in ipairs(sources) do
            local name = obs.obs_source_get_name(s)
            local flags = obs.obs_source_get_output_flags(s)
            if bit.band(flags, obs.OBS_SOURCE_VIDEO) ~= 0 then obs.obs_property_list_add_string(video, name, name) end
            if bit.band(flags, obs.OBS_SOURCE_AUDIO) ~= 0 then obs.obs_property_list_add_string(audio, name, name) end
        end
        obs.source_list_release(sources)
    end
    obs.obs_properties_add_int(props, "offset", "Hold game audio back (ms)", 0, 950, 10)
    obs.obs_properties_add_int(props, "tail", "Stay muted after the queue ends (s)", 0, 15, 1)
    return props
end

function script_defaults(settings)
    obs.obs_data_set_default_string(settings, "video", "Game Capture")
    obs.obs_data_set_default_string(settings, "audio", "Game Capture")
    obs.obs_data_set_default_int(settings, "offset", 200)
    obs.obs_data_set_default_int(settings, "tail", 4)
end

function script_update(settings)
    unmute()
    cfg.video = obs.obs_data_get_string(settings, "video")
    cfg.audio = obs.obs_data_get_string(settings, "audio")
    cfg.offset = obs.obs_data_get_int(settings, "offset")
    cfg.tail = obs.obs_data_get_int(settings, "tail")
    apply_offset()
end

function script_load(settings)
    obs.obs_register_source(mask_source)
    obs.timer_add(tick, 10)
end

function script_unload()
    unmute()
    restore_offset()
end

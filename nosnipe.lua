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
-- Points on each screen's own lettering: { x, y, bx, by } says the pixel at x,y
-- (text) is much brighter than the one at bx,by (background).
local SIG = {
    panel = { {1128,410,1128,403}, {1137,411,1137,404}, {1260,411,1260,404}, {1131,412,1131,405}, {1235,412,1235,405}, {1387,412,1387,405}, {1273,413,1273,406}, {1322,414,1322,407}, {1340,415,1340,408}, {1396,416,1396,409}, {1142,418,1142,425}, {1199,419,1206,419}, {1272,420,1272,427}, {1358,421,1351,421}, {1219,423,1212,423}, {1358,424,1365,424}, {1200,426,1193,426}, {1251,427,1244,427}, {1238,428,1238,435}, {1157,429,1157,436}, {1321,429,1314,429}, {1289,430,1289,423}, {1223,431,1223,424}, {1221,432,1221,439}, {1155,433,1148,433}, {1186,434,1186,441}, {1188,435,1188,442}, {1154,436,1147,436}, {1141,437,1134,437}, {1283,438,1276,438}, {1371,439,1364,439}, {1152,441,1145,441}, {1234,442,1227,442}, {1305,443,1298,443}, {1356,444,1356,451}, {1136,446,1136,439}, {1333,446,1333,453}, {1170,447,1170,440}, {1377,447,1377,440}, {1172,448,1172,441} },
    wait = { {1155,859,1155,852}, {1159,877,1159,884}, {1166,865,1166,858}, {1168,876,1168,883}, {1184,872,1177,872}, {1185,869,1178,869}, {1193,868,1193,861}, {1199,872,1192,872}, {1207,874,1207,881}, {1209,861,1209,854}, {1216,873,1223,873}, {1217,866,1224,866}, {1226,878,1226,871}, {1234,872,1227,872}, {1235,867,1228,867}, {1238,878,1238,871}, {1242,868,1242,861}, {1261,859,1261,852}, {1265,877,1265,884}, {1279,871,1272,871}, {1280,865,1273,865}, {1284,858,1284,851}, {1287,879,1287,872}, {1292,858,1292,851}, {1295,859,1295,852}, {1296,861,1296,854}, {1302,877,1302,884}, {1304,860,1304,853}, {1313,878,1313,871}, {1317,868,1310,868}, {1333,862,1333,855}, {1337,877,1337,884}, {1343,866,1350,866}, {1345,874,1345,881}, {1362,873,1362,866}, {1368,872,1368,879}, {1371,861,1371,854}, {1374,871,1374,860}, {1384,863,1377,863}, {1391,858,1391,851} },
    ranks = { {2122,146,2122,139}, {2155,146,2155,139}, {2011,147,2011,140}, {2084,147,2084,140}, {2103,147,2103,140}, {2162,147,2162,140}, {2251,147,2251,140}, {2081,148,2081,141}, {2222,148,2222,141}, {2120,149,2120,142}, {2224,149,2224,142}, {2120,150,2120,143}, {2005,151,2005,144}, {2187,151,2187,144}, {2100,152,2093,152}, {2237,152,2237,141}, {2164,153,2157,153}, {2051,154,2058,154}, {2213,154,2206,154}, {2112,155,2105,155}, {2005,156,1998,156}, {2023,157,2030,157}, {2023,158,2030,158}, {2108,158,2108,151}, {2222,158,2229,158}, {2108,159,2108,152}, {2236,159,2229,159}, {2109,160,2109,153}, {2245,160,2252,160}, {2187,161,2180,161}, {2082,162,2075,162}, {2245,162,2252,162}, {2172,163,2172,170}, {2081,164,2081,171}, {2237,164,2237,171}, {2172,165,2172,172}, {2081,166,2081,173}, {2024,167,2024,174}, {2056,167,2056,174}, {2092,167,2092,160} },
    notice = { {701,1081,701,1074}, {740,1091,740,1098}, {774,1092,774,1099}, {806,1090,799,1090}, {829,1095,829,1102}, {873,1090,873,1101}, {897,1078,897,1071}, {918,1097,918,1104}, {949,1079,949,1072}, {984,1081,984,1074}, {1017,1093,1017,1100}, {1046,1089,1046,1078}, {1068,1093,1068,1100}, {1095,1081,1095,1074}, {1112,1093,1112,1100}, {1152,1091,1145,1091}, {1173,1093,1173,1100}, {1204,1078,1204,1071}, {1232,1093,1232,1100}, {1253,1089,1246,1089}, {1276,1097,1276,1090}, {1301,1089,1308,1089}, {1337,1078,1337,1071}, {1364,1078,1364,1071}, {1384,1092,1377,1092}, {1415,1089,1415,1100}, {1432,1079,1432,1072}, {1460,1078,1460,1071}, {1476,1095,1476,1102}, {1512,1083,1512,1076}, {1530,1089,1537,1089}, {1549,1092,1556,1092}, {1578,1079,1578,1072}, {1599,1096,1599,1103}, {1640,1091,1633,1091}, {1661,1086,1668,1086}, {1686,1094,1686,1101}, {1707,1093,1707,1100}, {1758,1084,1751,1084}, {1806,1089,1799,1089} },
    loading = { {2153,1308,2153,1301}, {2154,1314,2147,1314}, {2155,1320,2148,1320}, {2162,1338,2162,1331}, {2180,1314,2173,1314}, {2181,1326,2174,1326}, {2182,1335,2175,1335}, {2189,1339,2189,1332}, {2197,1309,2197,1302}, {2203,1318,2196,1318}, {2204,1326,2197,1326}, {2213,1339,2213,1346}, {2219,1330,2219,1337}, {2224,1312,2224,1305}, {2229,1310,2229,1303}, {2233,1320,2226,1320}, {2238,1334,2231,1334}, {2248,1334,2255,1334}, {2249,1340,2249,1347}, {2252,1308,2252,1301}, {2259,1340,2259,1333}, {2267,1339,2267,1332}, {2271,1329,2264,1329}, {2273,1313,2273,1306}, {2283,1323,2276,1323}, {2284,1330,2277,1330}, {2285,1336,2285,1343}, {2296,1324,2289,1324}, {2297,1337,2297,1344}, {2299,1311,2299,1304}, {2302,1314,2302,1307}, {2310,1322,2310,1329}, {2319,1310,2319,1303}, {2321,1312,2321,1305}, {2332,1331,2339,1331}, {2334,1310,2334,1303}, {2337,1309,2337,1302}, {2345,1308,2345,1301}, {2350,1327,2350,1320}, {2353,1334,2346,1334} },
    friends = { {2083,285,2083,278}, {2089,291,2089,298}, {2106,291,2099,291}, {2135,286,2128,286}, {2136,301,2129,301}, {2138,268,2131,268}, {2139,283,2132,283}, {2146,264,2146,257}, {2152,282,2159,282}, {2154,303,2154,296}, {2157,264,2157,257}, {2160,304,2160,297}, {2164,308,2164,297}, {2169,266,2169,255}, {2172,280,2165,280}, {2175,306,2175,295}, {2181,264,2181,257}, {2184,277,2177,277}, {2189,290,2182,290}, {2196,286,2203,286}, {2197,302,2204,302}, {2199,269,2206,269}, {2200,285,2207,285}, {2228,294,2228,301}, {2232,296,2232,303}, {2236,281,2243,281}, {2241,296,2241,289}, {2250,288,2243,288}, {2304,289,2304,282}, {2312,281,2312,288}, {2324,278,2324,271}, {2370,284,2363,284}, {2373,294,2373,305}, {2378,295,2378,306}, {2383,286,2390,286}, {2386,293,2386,300}, {2433,291,2426,291}, {2440,293,2440,286}, {2447,302,2447,295}, {2455,274,2455,267} },
    winner = { {143,1278,143,1271}, {143,1286,136,1286}, {143,1294,136,1294}, {146,1278,146,1271}, {150,1278,150,1271}, {159,1282,152,1282}, {160,1281,153,1281}, {163,1289,163,1282}, {167,1289,167,1282}, {169,1291,176,1291}, {172,1281,165,1281}, {180,1282,187,1282}, {180,1297,180,1304}, {184,1278,184,1285}, {186,1298,186,1291}, {189,1298,189,1291}, {199,1280,199,1273}, {199,1291,192,1291}, {200,1278,200,1271}, {202,1298,202,1291}, {205,1288,205,1281}, {208,1278,208,1271}, {211,1298,211,1291}, {225,1285,218,1285}, {225,1293,218,1293}, {226,1281,226,1274}, {226,1289,219,1289}, {226,1297,219,1297}, {230,1278,230,1285}, {234,1278,234,1285}, {238,1281,238,1274}, {244,1289,251,1289}, {244,1297,237,1297}, {250,1298,250,1291}, {261,1295,261,1302}, {266,1291,266,1298}, {269,1279,269,1272}, {273,1289,280,1289}, {282,1278,282,1271}, {289,1290,289,1283} },
    endmenu = { {69,1074,69,1067}, {69,1084,62,1084}, {70,1091,70,1098}, {75,1082,75,1089}, {91,1083,91,1076}, {105,1076,105,1069}, {105,1086,98,1086}, {115,1073,115,1066}, {124,1073,124,1066}, {142,1075,142,1068}, {142,1085,135,1085}, {147,1073,147,1066}, {154,1083,147,1083}, {158,1073,158,1066}, {182,1074,182,1067}, {182,1084,175,1084}, {183,1078,183,1071}, {198,1077,198,1070}, {199,1081,192,1081}, {199,1091,199,1098}, {217,1084,217,1091}, {226,1080,219,1080}, {226,1090,226,1097}, {234,1082,234,1071}, {235,1075,235,1068}, {247,1078,247,1071}, {247,1088,247,1095}, {263,1077,263,1070}, {278,1078,278,1071}, {279,1082,272,1082}, {287,1073,287,1066}, {287,1083,287,1094}, {288,1082,288,1071}, {295,1073,295,1066}, {304,1082,304,1071}, {305,1075,305,1068}, {317,1078,317,1071}, {317,1088,317,1095}, {324,1080,331,1080}, {331,1092,331,1085} },
}

-- The playlist and search screens are covered whole, so viewers cannot tell browsing
-- from searching: a cover that appeared on "Find Match" would give the queue away.
local FULL = { { 0, 0, 2560, 1440 } }
local MASKS = {
    server = { { 0, 18, 450, 40 } },          -- always on
    bar = { { 0, 0, 2560, 120 } },            -- queue bar and the glow under its icon
    ranks = FULL,                             -- casual and competitive playlists
    panel = FULL,                             -- the big "Searching" panel
    wait = FULL,                              -- the same panel once it says "Joining"
    notice = FULL,                            -- "Search in progress" message
    loading = FULL,                           -- map and mode
    friends = { { 1990, 100, 540, 1160 } },
    winner = FULL,                            -- name cards of everyone in the lobby
    endmenu = FULL,                           -- real names and the next match countdown
}

-- Only a found match mutes the game: "Joining" on the search panel or in the top bar.
-- Searching sounds like any other time, so silence never says that a queue is running.
local MUTE = { "joining" }

-- The part of the picture each check has to read.
local CROPS = { bar = { 390, 0, 1920, 80 } }
for name, points in pairs(SIG) do
    local x0, y0, x1, y1 = REF_W, REF_H, 0, 0
    for _, p in ipairs(points) do
        x0, y0 = math.min(x0, p[1], p[3]), math.min(y0, p[2], p[4])
        x1, y1 = math.max(x1, p[1] + 1, p[3] + 1), math.max(y1, p[2] + 1, p[4] + 1)
    end
    CROPS[name] = { x0, y0, x1, y1 }
end

local cfg = { video = "Game Capture", audio = "Game Capture", offset = 200, tail = 4, outside = false }
CROPS.friends[3] = CROPS.friends[3] + 300
CROPS.match = { 1040, 0, 1520, 120 }
CROPS.icon = { 1370, 390, 1460, 470 } -- the bars beside the search panel's wording
local targets, last_frame = {}, -1
local seen = {}          -- mask name -> frames left to keep it up
local HOLD_FRAMES = 12
-- friends closes fast, so its cover should too; match rides out flashes and replays
local HOLD = { friends = 4, match = 60 }
local queue_now, queue_seen_at = false, 0
local queue_frames = 0
-- Set from the winner screen until the game moves on, so the XP, reward and
-- scoreboard screens in between are covered too. The limit stops it sticking.
local post_match_until = nil
local POST_MATCH_LIMIT = 180
-- After loading into a queued match the game lists who is ready, with names and the server
-- ID, down the right side. That strip stays covered until the match clock shows.
-- The limit lifts it where no clock ever comes, as in freeplay.
local ready_until = nil
local joined_at = nil -- when "Joining" was last on screen; menus load without it
local READY_LIMIT = 20
local READY = { { 1800, 120, 760, 1100 } }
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
local function matches(rgb, points, dx, allow)
    dx = dx or 0
    local allowed, misses = math.floor(#points * (allow or 0.2)), 0
    for _, p in ipairs(points) do
        local b = lum(rgb, p[1] + dx, p[2])
        local d = lum(rgb, p[3] + dx, p[4])
        if not (b - d > 25 and b > d * 1.45 and b > 55) then
            misses = misses + 1
            if misses > allowed then return false end
        end
    end
    return true
end

-- The friends panel slides in from the right and can be read on the way, so it is
-- looked for anywhere along that path, and a little more loosely.
local SLIDE = 300
local function sliding_in(rgb)
    for dx = 0, SLIDE, 2 do
        if matches(rgb, SIG.friends, dx, 0.3) then return true end
    end
    return false
end

-- The top queue bar is a flat navy strip with a lighter line under it.
-- Capture cards often get the colour range wrong, so the washed out and darkened
-- versions of the navy count too. A fade to black has no line and is navy-ish
-- below the strip as well, which is how it is told apart from the bar.
local BAR_X = { 400, 600, 800, 1000, 1600, 1750, 1900 }
local function is_bar(rgb)
    for _, shade in ipairs({ { NAVY, 10 }, { { 16, 29, 41 }, 4 }, { { 0, 0, 15 }, 8 } }) do
        local want, slack = shade[1], shade[2]
        local function near(x, y)
            local r, g, b = rgb(x, y)
            return math.abs(r - want[1]) < slack and math.abs(g - want[2]) < slack
                and math.abs(b - want[3]) < slack
        end
        local flat, line, below = 0, 0, 0
        for _, x in ipairs(BAR_X) do
            if near(x, 6) then flat = flat + 1 end
            if near(x, 42) then flat = flat + 1 end
            if near(x, 70) then below = below + 1 end
            local _, _, strip = rgb(x, 42)
            for y = 46, 52 do
                local _, _, b = rgb(x, y)
                if b - strip >= 8 then line = line + 1 break end
            end
        end
        if flat >= 12 and (line >= 5 or below <= 3) then return true end
    end
    return false
end

-- In a match the orange and blue score boxes sit either side of the clock.
local function is_match(rgb)
    local hits = 0
    for _, y in ipairs({ 25, 100 }) do
        for _, x in ipairs({ 1052, 1140 }) do
            local r, g, b = rgb(x, y)
            if r > 140 and r - b > 60 and r > g then hits = hits + 1 end
        end
        for _, x in ipairs({ 1418, 1500 }) do
            local r, g, b = rgb(x, y)
            if b > 140 and b - r > 60 and b > g then hits = hits + 1 end
        end
    end
    return hits >= 7
end

-- The bars beside "Searching" are blue and turn amber at "Joining", both in the top
-- bar and on the search panel. The panel's "While you wait" shows in both states.
local function amber(rgb, x0, y0, x1, y1)
    local hits, total = 0, 0
    for y = y0, y1, 3 do
        for x = x0, x1, 3 do
            local r, g, b = rgb(x, y)
            total = total + 1
            if r > 180 and g > 110 and b < 110 and r - b > 110 then hits = hits + 1 end
        end
    end
    return hits >= total * 0.3
end

local function is_joining(rgb) return amber(rgb, 1318, 24, 1362, 40) end
local function is_panel_joining(rgb) return amber(rgb, 1385, 400, 1440, 458) end

local function analyse()
    local source = lib.obs_get_source_by_name(cfg.video)
    if source == nil then return end
    local w, h = lib.obs_source_get_width(source), lib.obs_source_get_height(source)
    if w > 0 and h > 0 then
        local sx, sy = w / REF_W, h / REF_H
        local found = { bar = read_crop(source, "bar", sx, sy, is_bar),
                        match = read_crop(source, "match", sx, sy, is_match) }
        for name, points in pairs(SIG) do
            local test = name == "friends" and sliding_in or function(rgb) return matches(rgb, points) end
            found[name] = read_crop(source, name, sx, sy, test)
        end
        found.joining = (found.bar and read_crop(source, "bar", sx, sy, is_joining))
            or (found.wait and read_crop(source, "icon", sx, sy, is_panel_joining)) or false
        if found.winner or found.endmenu then
            if not post_match_until then log("post match on") end
            post_match_until = os.clock() + POST_MATCH_LIMIT
        elseif post_match_until and (found.match or found.loading or found.ranks
                or os.clock() > post_match_until) then
            post_match_until = nil
            log("post match off")
        end
        if found.joining then joined_at = os.clock() end
        if found.loading and joined_at and os.clock() - joined_at < 30 then
            ready_until = os.clock() + READY_LIMIT
        elseif ready_until and (found.match or os.clock() > ready_until) then
            ready_until, joined_at = nil, nil
        end
        for name, hit in pairs(found) do
            if hit then
                if not seen[name] then log(name .. " on") end
                seen[name] = HOLD[name] or HOLD_FRAMES
            elseif seen[name] then
                seen[name] = seen[name] - 1
                if seen[name] <= 0 then seen[name] = nil; log(name .. " off") end
            end
        end
        -- The mute waits for three frames in a row, so a single odd frame cannot cut the
        -- sound. The audio is held back far longer than that.
        local queued = false
        for _, name in ipairs(MUTE) do queued = queued or found[name] end
        queue_frames = queued and queue_frames + 1 or 0
        queue_now = queue_frames >= 3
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
    if ready_until then
        for _, rect in ipairs(READY) do draw(rect, effect, w / REF_W, h / REF_H) end
    end
    if post_match_until then
        for _, rect in ipairs(FULL) do draw(rect, effect, w / REF_W, h / REF_H) end
    end
    for name, rects in pairs(MASKS) do
        -- A queue cannot start inside a match, so the bar cover never shows while the
        -- score boxes are up, whatever the picture there happens to look like.
        local in_match = name == "bar" and seen.match
        if name == "server" or (not in_match and (seen[name] or (name == "bar" and cfg.outside))) then
            for _, rect in ipairs(rects) do draw(rect, effect, w / REF_W, h / REF_H) end
        end
    end
end

-- Script settings ----------------------------------------------------------------

function script_description()
    return "Covers the queue bar, ranks, server ID, friends list, loading and end screens on stream, " ..
           "and mutes game sound when a match is found.\nAdd the \"NoSnipe Mask\" source at the top of your game scene."
end

function script_properties()
    local props = obs.obs_properties_create()
    local video = obs.obs_properties_add_list(props, "video", "Game capture",
        obs.OBS_COMBO_TYPE_EDITABLE, obs.OBS_COMBO_FORMAT_STRING)
    local audio = obs.obs_properties_add_list(props, "audio", "Game audio (muted when a match is found)",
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
    obs.obs_properties_add_bool(props, "outside", "Cover the top strip outside matches")
    obs.obs_properties_add_int(props, "offset", "Hold game audio back (ms)", 0, 950, 10)
    obs.obs_properties_add_int(props, "tail", "Stay muted after a match is found (s)", 0, 15, 1)
    return props
end

function script_defaults(settings)
    obs.obs_data_set_default_string(settings, "video", "Game Capture")
    obs.obs_data_set_default_string(settings, "audio", "Game Capture")
    obs.obs_data_set_default_bool(settings, "outside", false)
    obs.obs_data_set_default_int(settings, "offset", 200)
    obs.obs_data_set_default_int(settings, "tail", 4)
end

function script_update(settings)
    unmute()
    cfg.video = obs.obs_data_get_string(settings, "video")
    cfg.audio = obs.obs_data_get_string(settings, "audio")
    cfg.outside = obs.obs_data_get_bool(settings, "outside")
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

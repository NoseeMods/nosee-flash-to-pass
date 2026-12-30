-- Nosee Flash to Pass 6.10 (nosee_flash_to_pass.luau): flash the headlights with B, or D-pad down on a controller, while driving.
--
-- * The car ahead in your lane moves over without stopping and without leaving its route; if the lane beside it is
--   taken it speeds up, passes the car there and takes the first gap, and with no such lane it keeps a little to the right.
--   The lane is written into the car's own plan, so the game drives it there and it stays. Needs plugins\nosee_flash_to_pass.asi 2.2.
-- * Flashing again while a car is making way does not start it over: it only stays aside longer.
-- * The faster you come, the farther ahead you are noticed. Above 72 km/h some move over without being flashed at.
-- * A driver behind you who wants to go clearly faster than you flashes, then honks, then says something. Nobody does
--   when you are stuck behind someone yourself. Once you make room they pass.
-- * No flash while the phone is out, or in a mod shop or showroom: the same button scrolls there.
-- * The headlight stalk clicks (our own sound file: the name of the game's is not known).
-- * People on the road ahead step back to the nearer side.
-- * Flash the same person three times and they answer with the game's own lines: they like it, snub you or get
--   annoyed and walk off. What they say leans on the car's kind and state. A fight is rare.
--
-- * Who gives way does it to the right only: the left lane is the fast one. And who gave way does not honk at you after it.
-- * A police car answers with two short bursts of its siren and moves over, or shows you with lights and siren who it is.
--   One that comes up fast behind you flashes, honks and puts its siren on.
-- * Half of the drivers of sports cars floor it when flashed at. They give way when the road ahead is taken or you keep up.
-- * A driver who cannot or will not move over still answers: lights, horn, or a short siren from the police.
-- * Drivers stuck behind a slower one now and then flash or honk at each other too.
-- * Now and then a driver will not give way: they try to be faster than you, and make room once you keep up.
--
-- The lines are the game's: a ped is asked for a kind of line ("context"). A voice that lacks it stays silent,
-- so a short list is tried in order. Mission characters, police, the dead and the fighting are left alone.
-- Settings: Nosee Mod Menu (scripts\nosee_mod_menu.luau), if installed. Without it the defaults below are used.
--
-- Written in the subset shared by Luau and plain Lua, so it can be tested outside the game.

---------------------------------------------------------------------------
-- YOUR KEYS: they can be changed in Nosee Mod Menu (Flash to Pass) or here. Change the text between the quotes, save, start the game again.
-- What was changed last counts.
-- Keyboard and mouse: "B", "7", "F6", "DELETE", "CAPSLOCK", "LSHIFT", "NUMPAD5", "MOUSE4", ...
-- Controller: "A" "B" "X" "Y" "LB" "RB" "LT" "RT" "LS" "RS" (the sticks pressed in) "VIEW" "DPAD_UP" "DPAD_DOWN" "DPAD_LEFT" "DPAD_RIGHT".
-- On PlayStation A is Cross, B Circle, X Square, Y Triangle. Two together: "RB+DPAD_LEFT". No key: "NONE".
-- The button still does what it does in the game. D-pad down only shows the HUD for a moment, so it is free for this.
local KEY = "B"
local CONTROLLER = "DPAD_DOWN"
---------------------------------------------------------------------------

local FIRST_KEY, FIRST_PAD = "B", "DPAD_DOWN" -- what stands above in a fresh file
local BUTTONS = { "A", "B", "X", "Y", "LB", "RB", "LT", "RT", "LS", "RS", "VIEW", "DPAD_UP", "DPAD_DOWN", "DPAD_LEFT", "DPAD_RIGHT" }

-- A key as written by hand: small letters and spaces do not matter. nil when it is no text.
local function tidy(k)
    k = type(k) == "string" and string.upper((string.gsub(k, "%s", ""))) or ""
    return k ~= "" and k or nil
end

-- The same for the controller, or nil when it is not one or two known buttons.
local function tidy_pad(v)
    v = tidy(v)
    local n = 0
    for b in string.gmatch(v or "", "[^+]+") do
        local known = v == "NONE"
        for _, name in ipairs(BUTTONS) do
            known = known or name == b
        end
        n = known and n + 1 or 9
    end
    return (n == 1 or n == 2) and v or nil
end

-- The controller. VISE does not see every one (a PlayStation controller only from VISE 0.9.5 on), the game itself does:
-- so the game's own controls are asked too. Keys and the mouse move those controls as well: a control that goes on
-- while one of them is down is not the controller.
local CONTROLS = {
    A = { 0x37933367, 0xC7B5340A, 0x43DBF61F }, -- SCRIPT_RDOWN, FRONTEND_ACCEPT, GAME_MENU_ACCEPT
    B = { 0x22A3B800, 0x156F7119, 0x308588E6 }, -- SCRIPT_RRIGHT, FRONTEND_CANCEL, GAME_MENU_CANCEL
    X = { 0xA4DB0458, 0x6DB8C62F }, -- SCRIPT_RLEFT, FRONTEND_X
    Y = { 0x771D6E13, 0x7C0162C0 }, -- SCRIPT_RUP, FRONTEND_Y
    LB = { 0xE624C062, 0xE885EF16 }, -- SCRIPT_LB, FRONTEND_LB
    RB = { 0x91E9231C, 0x17BEC168 }, -- SCRIPT_RB, FRONTEND_RB
    LT = { 0x2B314A1E, 0x51104035 }, -- SCRIPT_LT, FRONTEND_LT
    RT = { 0x26E9CD17, 0x6FED71BC }, -- SCRIPT_RT, FRONTEND_RT
    LS = { 0xAADDC975, 0x43CDA5B0 }, -- SCRIPT_LS, FRONTEND_LS
    RS = { 0xD04E9FE2, 0x7DA48D2A, 0x9959A6F0 }, -- SCRIPT_RS, FRONTEND_RS, LOOK_BEHIND
    VIEW = { 0xC8722109, 0x171910DC }, -- SCRIPT_SELECT, FRONTEND_SELECT
    DPAD_UP = { 0x0DC15ADD, 0x911CB09E, 0x4CF871D0 }, -- SCRIPT_PAD_UP, GAME_MENU_UP, PHONE
    DPAD_DOWN = { 0xB1DA5574, 0x4403F97F, 0xCF8A4ECA }, -- SCRIPT_PAD_DOWN, GAME_MENU_DOWN, REVEAL_HUD
    DPAD_LEFT = { 0x1AF81D9E, 0xAD7FCC5B, 0xA65EBAB4 }, -- SCRIPT_PAD_LEFT, GAME_MENU_LEFT, FRONTEND_LEFT
    DPAD_RIGHT = { 0x82A9B758, 0x65F9EC5B, 0xDEB34313 }, -- SCRIPT_PAD_RIGHT, GAME_MENU_RIGHT, FRONTEND_RIGHT
}
local KEYBOARD = { "UP", "DOWN", "LEFT", "RIGHT", "RETURN", "BACK", "ESCAPE", "SPACE", "TAB", "CAPSLOCK", "LSHIFT", "RSHIFT", "LCTRL", "RCTRL", "LALT",
    "RALT", "INSERT", "DELETE", "HOME", "END", "PAGEUP", "PAGEDOWN", "COMMA", "PERIOD", "MINUS", "EQUALS", "SLASH", "GRAVE", "SEMICOLON",
    "APOSTROPHE", "LBRACKET", "RBRACKET", "BACKSLASH", "MOUSE1", "MOUSE2", "MOUSE3", "MOUSE4", "MOUSE5" }
for i = 0, 25 do
    KEYBOARD[#KEYBOARD + 1] = string.char(65 + i)
end
for i = 0, 9 do
    KEYBOARD[#KEYBOARD + 1] = tostring(i)
    KEYBOARD[#KEYBOARD + 1] = "NUMPAD" .. i
end
-- ViceHook knows these keys by their number only (VISE knows both).
local CODES = { CAPSLOCK = 0x14, PAUSE = 0x13, LSHIFT = 0xA0, RSHIFT = 0xA1, LCTRL = 0xA2, RCTRL = 0xA3, LALT = 0xA4, RALT = 0xA5,
    SEMICOLON = 0xBA, EQUALS = 0xBB, COMMA = 0xBC, MINUS = 0xBD, PERIOD = 0xBE, SLASH = 0xBF, GRAVE = 0xC0, LBRACKET = 0xDB,
    BACKSLASH = 0xDC, RBRACKET = 0xDD, APOSTROPHE = 0xDE }

local EITHER = { LSHIFT = 0x10, RSHIFT = 0x10, LCTRL = 0x11, RCTRL = 0x11, LALT = 0x12, RALT = 0x12 } -- it does not say the side

local function key_down(k)
    local ok, on = pcall(vise.input.is_down, k)
    if ok and on == true then
        return true
    end
    if CODES[k] ~= nil then
        ok, on = pcall(vise.input.is_down, CODES[k])
        if EITHER[k] ~= nil and not (ok and on == true) then
            ok, on = pcall(vise.input.is_down, EITHER[k])
        end
    end
    return ok and on == true
end

local pad_frame = 0 -- counts the ticks
local pad_on = {} -- button -> { the last tick its control was on, whether it is the controller }

local function control_on(h)
    local ok, on = pcall(vise.native.call, "PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, h)
    return ok and on == true
end

-- plugins\nosee_flash_to_pass.asi reads controllers itself as well and sends the buttons that are down, one bit for each.
local BITS = { A = 1, B = 2, X = 4, Y = 8, LB = 16, RB = 32, LS = 64, RS = 128, DPAD_UP = 256, DPAD_DOWN = 512, DPAD_LEFT = 1024, DPAD_RIGHT = 2048,
    LT = 4096, RT = 8192, VIEW = 16384 }
local own = { b = 0, k = 0, left = 0 } -- k: 1 Xbox, 2 PlayStation; left: ticks it still counts, it is said again twice a second
vise.events.on("nosee_flash:pad", function(e)
    if type(e) == "table" then
        own.b, own.k, own.left = tonumber(e.b) or 0, tonumber(e.k) or 0, 600
    end
end)
local function own_down(b)
    return own.left > 0 and BITS[b] ~= nil and math.floor(own.b / BITS[b]) % 2 == 1
end

local function button_down(b)
    local ok, on = pcall(vise.input.pad_is_down, b)
    if ok and on == true or own_down(b) then
        return true
    end
    on = false
    for _, h in ipairs(CONTROLS[b] or {}) do
        on = on or control_on(h)
    end
    if not on then
        pad_on[b] = nil
        return false
    end
    local was = pad_on[b]
    if was == nil or was[1] < pad_frame - 1 then -- it goes on now: by whom?
        was = { pad_frame, true }
        pad_on[b] = was
        for _, k in ipairs(KEYBOARD) do
            if key_down(k) then
                was[2] = false
                break
            end
        end
    end
    was[1] = pad_frame
    return was[2]
end

local function pad_down(v)
    if v == "NONE" then
        return false
    end
    for b in string.gmatch(v, "[^+]+") do
        if not button_down(b) then
            return false
        end
    end
    return true
end

KEY = tidy(KEY) or FIRST_KEY
CONTROLLER = tidy_pad(CONTROLLER) or FIRST_PAD

-- Every setting: what it is without Nosee Mod Menu, and how the menu shows it. `page` is the part of the menu it is on.
-- `needs` is the setting that switches it off as well. To change one by hand, change its `value`.
local SETTINGS = {
    { id = "on", type = "toggle", value = true, label = { en = "Headlight flash", tr = "Selektör" },
        help = { en = "Press the key: cars make way, people step back.", tr = "Tuşa basınca öndeki araç yol verir, yaya çekilir." } },
    { id = "key", type = "key", value = KEY, label = { en = "Key", tr = "Tuş" },
        help = { en = "Press Enter, then the key you want to flash with.", tr = "Enter'a bas, sonra selektör için istediğin tuşa bas." } },
    { id = "pad", type = "pad", value = CONTROLLER, label = { en = "Controller button", tr = "Kumanda tuşu" },
        help = { en = "Select it, then hold one or two controller buttons and let go.", tr = "Seç, sonra kumandada bir ya da iki tuşu basılı tutup bırak." } },

    { page = "way", id = "way", type = "toggle", value = true, label = { en = "Cars make way", tr = "Araçlar yol verir" },
        help = { en = "Off: nobody moves over for you, flash or no flash.", tr = "Kapalı: selektör yapsan da kimse çekilmez." } },
    { page = "way", id = "auto", needs = "way", type = "toggle", value = true, label = { en = "Make way by themselves", tr = "Kendiliğinden yol verme" },
        help = { en = "Some move over when you come up fast.", tr = "Hızlı gelince selektörsüz de çekilirler." } },
    { page = "way", id = "auto_speed", needs = "auto", type = "slider", value = 72, min = 40, max = 200, step = 4, unit = " km/h", label = { en = "From this speed", tr = "Şu hızdan sonra" },
        help = { en = "Your speed from which they move over without a flash.", tr = "Selektörsüz çekilmeleri için senin hızın." } },
    { page = "way", id = "auto_chance", needs = "auto", type = "slider", value = 90, min = 5, max = 100, step = 5, unit = "%", label = { en = "How many do", tr = "Kaçı çekilir" },
        help = { en = "Share of drivers who move over without a flash.", tr = "Selektörsüz çekilen sürücülerin oranı." } },
    { page = "way", id = "reach", needs = "way", type = "slider", value = 260, min = 80, max = 260, step = 10, unit = " m", label = { en = "Farthest car", tr = "En uzak araç" },
        help = { en = "How far ahead you are noticed at high speed.", tr = "Yüksek hızda ne kadar uzaktan fark edilirsin." } },
    { page = "way", id = "cars", needs = "way", type = "slider", value = 2, min = 1, max = 6, step = 1, label = { en = "Cars per flash", tr = "Selektör başına araç" },
        help = { en = "How many cars in your lane move over. One more at high speed.", tr = "Şeridindeki kaç araç çekilir. Yüksek hızda bir fazla." } },
    { page = "way", id = "keep", needs = "way", type = "slider", value = 25, min = 5, max = 60, step = 5, unit = " s", label = { en = "Stay out of your lane", tr = "Şeridine dönmeme" },
        help = { en = "Seconds they do not come back in front of you.", tr = "Kaç saniye önüne geri girmezler." } },
    { page = "way", id = "move", needs = "way", type = "slider", value = 2.4, min = 1.8, max = 3.6, step = 0.2, unit = " s", label = { en = "Lane change time", tr = "Şerit değiştirme süresi" },
        help = { en = "Less is quicker, more is smoother.", tr = "Az olursa çabuk, çok olursa yumuşak geçerler." } },
    { page = "way", id = "edge", needs = "way", type = "toggle", value = true, label = { en = "Keep right on one lane", tr = "Tek şeritte sağa yanaşma" },
        help = { en = "On a road with one lane they drift a little to the side.", tr = "Tek şeritli yolda biraz kenara yanaşırlar." } },

    { page = "drivers", id = "races", type = "toggle", value = true, label = { en = "Drivers who race you", tr = "Yarışan sürücüler" },
        help = { en = "Off: everyone gives way politely, nobody floors it.", tr = "Kapalı: herkes uysalca yol verir, kimse gaza basmaz." } },
    { page = "drivers", id = "sport", needs = "races", type = "slider", value = 50, min = 0, max = 100, step = 5, unit = "%", label = { en = "Fast cars that race", tr = "Yarışan hızlı araç" },
        help = { en = "They race you first and give way when you keep up.", tr = "Önce yarışırlar, ayak uydurursan yol verirler." } },
    { page = "drivers", id = "stubborn", needs = "races", type = "slider", value = 3, min = 0, max = 50, step = 1, unit = "%", label = { en = "Stubborn drivers", tr = "İnatçı sürücü" },
        help = { en = "They do not want to give way and try to outrun you.", tr = "Yol vermek istemez, senden hızlı gitmeye çalışırlar." } },
    { page = "drivers", id = "angry", needs = "races", type = "slider", value = 3, min = 0, max = 50, step = 1, unit = "%", label = { en = "Angry drivers", tr = "Kızan sürücü" },
        help = { en = "Like the stubborn ones, and they shout at you.", tr = "İnatçı gibi davranır, bir de söylenirler." } },
    { page = "drivers", id = "race", needs = "races", type = "slider", value = 10, min = 4, max = 30, step = 1, unit = " s", label = { en = "How long they race", tr = "Yarışma süresi" },
        help = { en = "After that they make room, or sooner when you keep up.", tr = "Sonra yol verirler, ayak uydurursan daha erken." } },
    { page = "drivers", id = "reply", type = "toggle", value = true, label = { en = "Answer with lights or horn", tr = "Far veya kornayla cevap" },
        help = { en = "Drivers who cannot move over still answer your flash.", tr = "Çekilemeyen sürücü de selektörüne cevap verir." } },
    { page = "drivers", id = "each", type = "toggle", value = true, label = { en = "Drivers among themselves", tr = "NPC'ler birbirine de" },
        help = { en = "Who is stuck behind a slow car flashes and honks at it.", tr = "Yavaşa takılan NPC öndekine selektör ve korna yapar." } },
    { page = "drivers", id = "often", needs = "each", type = "choice", value = 2, options = { { en = "Rarely", tr = "Seyrek" }, { en = "Normal", tr = "Normal" }, { en = "Often", tr = "Sık" } },
        label = { en = "How often they do", tr = "Ne sıklıkla" }, help = { en = "How often drivers flash at each other.", tr = "NPC'lerin birbirine selektör sıklığı." } },

    { page = "behind", id = "tail", type = "toggle", value = true, label = { en = "Impatient drivers behind", tr = "Arkadaki aceleci sürücü" },
        help = { en = "Who wants to go faster flashes at you.", tr = "Senden hızlı gitmek isteyen selektör yapar." } },
    { page = "behind", id = "tail_diff", needs = "tail", type = "slider", value = 11, min = 4, max = 60, step = 1, unit = " km/h", label = { en = "How much faster", tr = "Ne kadar hızlıysa" },
        help = { en = "They only bother you when they want to go this much faster.", tr = "Senden bu kadar hızlı gitmek isteyen rahatsız eder." } },
    { page = "behind", id = "tail_wait", needs = "tail", type = "slider", value = 2, min = 0.5, max = 10, step = 0.5, unit = " s", label = { en = "Patience", tr = "Sabır" },
        help = { en = "Seconds behind you before the first flash.", tr = "İlk selektöre kadar arkanda bekledikleri süre." } },
    { page = "behind", id = "tail_horn", needs = "tail", type = "toggle", value = true, label = { en = "They honk", tr = "Korna çalarlar" },
        help = { en = "When flashing does not help.", tr = "Selektör işe yaramayınca." } },
    { page = "behind", id = "tail_talk", needs = "tail", type = "toggle", value = true, label = { en = "They shout at you", tr = "Cam açıp söylenirler" },
        help = { en = "Window down and a few words, when nothing else helped.", tr = "Hiçbiri işe yaramazsa camı açıp söz atarlar." } },

    { page = "police", id = "police", type = "toggle", value = true, label = { en = "Police interaction", tr = "Polis etkileşimi" },
        help = { en = "Off: the mod leaves the police alone altogether.", tr = "Kapalı: mod polislere hiç karışmaz." } },
    { page = "police", id = "cop", needs = "police", type = "toggle", value = true, label = { en = "Police answer", tr = "Polis cevap verir" },
        help = { en = "Off: the police do not react to your flash.", tr = "Kapalı: polis selektörüne tepki vermez." } },
    { page = "police", id = "cop_show", needs = "cop", type = "slider", value = 40, min = 0, max = 100, step = 5, unit = "%", label = { en = "Show who they are", tr = "Gözdağı verme" },
        help = { en = "Lights and siren first. They move over at the next flash.", tr = "Önce ışık ve siren. Sonraki selektörde çekilirler." } },
    { page = "police", id = "cop_tail", needs = "police", type = "toggle", value = true, label = { en = "Police behind you", tr = "Arkandan gelen polis" },
        help = { en = "Coming up fast they flash, honk and use the siren.", tr = "Hızlı gelirse selektör, korna ve siren kullanır." } },

    { page = "people", id = "people", type = "toggle", value = true, label = { en = "People react", tr = "İnsanlar tepki verir" },
        help = { en = "Off: nobody steps aside, talks or fights.", tr = "Kapalı: kimse çekilmez, laf atmaz, kavga etmez." } },
    { page = "people", id = "step", needs = "people", type = "toggle", value = true, label = { en = "People step aside", tr = "Yaya kenara çekilir" },
        help = { en = "People on the road ahead walk to the side.", tr = "Yolda önündeki yayalar kenara gider." } },
    { page = "people", id = "talk", needs = "people", type = "toggle", value = true, label = { en = "People talk back", tr = "İnsanlar laf atar" },
        help = { en = "Flash the same person again and again and they answer.", tr = "Aynı kişiye üst üste selektör yapınca cevap verir." } },
    { page = "people", id = "react", needs = "talk", type = "slider", value = 3, min = 1, max = 10, step = 1, label = { en = "Flashes until they do", tr = "Kaç selektörde" },
        help = { en = "Flashes before someone says something.", tr = "Biri konuşana kadar gereken selektör sayısı." } },
    { page = "people", id = "fight", needs = "talk", type = "slider", value = 4, min = 0, max = 50, step = 1, unit = "%", label = { en = "Chance of a fight", tr = "Kavga ihtimali" },
        help = { en = "From the second answer on. 0: nobody starts a fight.", tr = "İkinci cevaptan sonra. 0: kimse kavga etmez." } },

    { page = "light", id = "flashes", type = "slider", value = 2, min = 1, max = 5, step = 1, label = { en = "Blinks per press", tr = "Basışta yanıp sönme" },
        help = { en = "How often the headlights blink when you press the key.", tr = "Tuşa basınca farlar kaç kez yanar." } },
    { page = "light", id = "flash_ms", type = "slider", value = 120, min = 60, max = 300, step = 20, unit = " ms", label = { en = "Length of a blink", tr = "Yanma süresi" },
        help = { en = "Less is faster.", tr = "Az olursa daha hızlı yanıp söner." } },
    { page = "light", id = "click", type = "toggle", value = true, label = { en = "Click sound", tr = "Far sesi" },
        help = { en = "The sound of the headlight stalk.", tr = "Selektör kolunun sesi." } },
}
local PARTS = { -- the pages below the mod's own page, in this order
    { id = "way", title = { en = "Making way", tr = "Yol verme" }, help = { en = "Who moves over, how far ahead and how.", tr = "Kim, ne kadar uzakta ve nasıl çekilir." } },
    { id = "drivers", title = { en = "Drivers", tr = "Sürücüler" }, help = { en = "Racers, stubborn and angry ones, answers.", tr = "Yarışan, inatçı ve kızan sürücüler, cevaplar." } },
    { id = "behind", title = { en = "Behind you", tr = "Arkandakiler" }, help = { en = "Drivers who want to pass you.", tr = "Seni geçmek isteyen sürücüler." } },
    { id = "police", title = { en = "Police", tr = "Polis" }, help = { en = "How the police react.", tr = "Polisin tepkisi." } },
    { id = "people", title = { en = "People", tr = "Yayalar" }, help = { en = "People on foot and what they say.", tr = "Yayalar ve söyledikleri." } },
    { id = "light", title = { en = "Lights and sound", tr = "Far ve ses" }, help = { en = "The flash itself.", tr = "Selektörün kendisi." } },
}
local OLD_KEYS = { "B", "V", "X", "K", "J", "L", "CAPSLOCK", "MOUSE5" } -- up to 6.3 the key was kept as a number
local YOURS = {} -- your own blinks in seconds: on, off, on, ... see apply_settings
local BLINKS = { 0.12, 0.09, 0.12 } -- the same for everyone else
local PRESS_GAP = 0.4 -- seconds between two flashes
local FULLBEAM, LOWBEAM = 0xE3A0BAC9, 0xC6A2C4F2 -- the game's light groups

local CAR_MIN = 4 -- metres ahead
local REACH_MIN, REACH_TIME = 70, 7.0 -- metres, and seconds at your speed
local LANE_HALF = 1.9 -- metres beside our line that still count as our lane
local LANE = 3.6 -- metres to the next lane
local EDGE, EDGE_FOR = 0.8, 6.0 -- no next lane: at most this far to the right, for this many seconds
local HOLD_MAX = 12.0 -- seconds a flash keeps a car looking for a gap
local RACE_MIN = 3.0 -- seconds a driver who will not give way is faster than you at least
local YIELD_MAX = 14.0 -- seconds a car looks for a gap
local YIELD_AGAIN = 6.0
local YIELD_EVERY = 0.25 -- seconds between two looks at the traffic
local CLICK = "nosee_flash_to_pass/click.wav" -- below scripts\

local WARBLE, SHOW = { 0.4, 0.22, 0.4 }, { 1.7 } -- siren: seconds on, off, on
local GAVE_WAY = 60.0 -- seconds without honking at you for making room

local PED_MAX = 32 -- metres ahead
local PED_LANE = 2.8 -- metres beside our line: in our way
local PED_EDGE = 5.5 -- and this far when walking toward it
local PED_SIDE = 5.0 -- they stop this far from our line
local STEP_FOR = 4.0 -- seconds until they walk on

local REPLY_MAX, REPLY_AGAIN = 70, 4.0 -- metres, seconds
local TARGET_MAX = 30 -- metres: who can feel flashed at
local REACT_NEXT = 2 -- flashes for each further answer
local FORGET = 15.0 -- seconds
local REACT_GAP = 5.0 -- seconds between two answers of one person
local FAST = { [6] = true, [7] = true } -- sports, super
-- The game's vehicle classes. Its price list wants a short model name hash that cannot be read from a car.
local RICH = { [5] = true, [6] = true, [7] = true } -- sports classic, sports, super
local POOR = { [0] = true, [10] = true, [11] = true, [12] = true, [13] = true, [23] = true } -- compact, industrial, utility, van, cycle, cart
local VOICE_WAIT = 0.45 -- seconds to see whether a line started

local enabled = true
local clock = 0.0
local blinks = {} -- vehicle -> { i, t, was }
local next_press = 0.0
local yielding = {} -- vehicle -> what it is doing, see yield_step
local noticed = {} -- vehicle -> clock: has already decided whether to move over by itself
local scan_wait, scan_n = 0.0, 0
local my_way = { at = -100 } -- which way you have been going
local tail = nil -- who is stuck behind you, see tail_tick
local tired = {} -- vehicle -> clock until which it leaves you alone
local peaks = {} -- vehicle behind you -> { v, at }: how fast it came
local wishes = {} -- vehicle -> { v, at }: how fast its route lets it go
local shut = {} -- vehicle -> clock when its window goes up again
local by_key = {} -- the plugin's name for a vehicle -> vehicle
local yield_wait = 0.0
local yielded = {} -- vehicle -> clock
local gave = {} -- vehicle -> clock until which it has no reason to honk at you
local hushed = {} -- vehicle -> true: its horn is off
local sirens = {} -- vehicle -> { seq, i, t }
local pairs_seen = {} -- vehicle -> { of = the slower one ahead, at = since when }
local next_pair = 20.0
local stepping = {} -- ped -> clock when it walks on
local flashed = {} -- ped -> { n, last, answers, next_at, ready }
local talks = {} -- running answers
local tempers = {} -- driver -> what they are like, and since when
local was_down = false
local pad_was, pad_wait = false, 0
local said = {}

-- Settings, kept between sessions.
local set = {}
local menu_open = false -- Nosee Mod Menu is on the screen: the key is not for us

local function fits(d, v)
    if type(v) ~= type(d.value) then
        return false
    end
    return d.type == "slider" and v >= d.min and v <= d.max or d.type == "choice" and d.options[v] ~= nil or d.type == "toggle"
        or d.type == "key" and v ~= "" or d.type == "pad" and tidy_pad(v) ~= nil
end

local act = {} -- toggle id -> it is on, and so is what it needs

local function apply_settings()
    enabled = set.on
    for _, d in ipairs(SETTINGS) do -- what is needed stands above what needs it
        if d.type == "toggle" then
            act[d.id] = set[d.id] and (d.needs == nil or act[d.needs])
        end
    end
    local on = set.flash_ms / 1000
    YOURS = {}
    for i = 1, set.flashes * 2 - 1 do
        YOURS[i] = i % 2 == 1 and on or on * 0.75
    end
end

local function keep_settings() -- the loader answers false when it did not keep them (its file is full or cannot be written)
    local ok, done = pcall(vise.storage.set, "settings", set)
    if not ok or done == false then
        vise.log("[flash_to_pass] settings could not be saved: " .. tostring(done))
    end
end

do
    local ok, v = pcall(vise.storage.get, "settings")
    v = ok and type(v) == "table" and v or {}
    if type(v.key) == "number" then
        v.key = OLD_KEYS[v.key]
    end
    for _, d in ipairs(SETTINGS) do
        set[d.id] = d.value
        if fits(d, v[d.id]) then
            set[d.id] = v[d.id]
        end
    end
    -- A key changed in this file since the last time counts more than the one kept.
    if (v.file_key or FIRST_KEY) ~= KEY then
        set.key = KEY
    end
    if (v.file_pad or FIRST_PAD) ~= CONTROLLER then
        set.pad = CONTROLLER
    end
    set.file_key, set.file_pad = KEY, CONTROLLER
    keep_settings()
    apply_settings()
end

local function log(s)
    vise.log("[flash_to_pass] " .. s)
end

-- ViceHook has these natives without a name. They are asked by name first, as VISE knows them.
local BY_HASH = {
    ["ANIMSCENE::_IS_CUTSCENE_PLAYING"] = "0x5729033625EDA6F2",
    ["CAMERA::IS_CINEMATIC_CAM_RENDERING"] = "0xCE552407408387F8",
    ["CAMERA::IS_GAMEPLAY_CAM_RENDERING"] = "0xB7CB1BED799F158E",
    ["ENTITY::GET_ENTITY_VELOCITY"] = "0x27306B56B7FA2D4E",
    ["PATH::IS_POINT_ON_ROAD"] = "0x03AC94F6EDA40B54",
    ["PED::_IS_PED_A_COP"] = "0xCC532654BF7AE433",
    ["VEHICLE::GET_VEHICLE_CLASS"] = "0xB9A1D69F41F0839E",
    ["VEHICLE::GET_VEHICLE_DIRT_LEVEL"] = "0x08DEC77710F86AAA",
    ["VEHICLE::_GET_LIGHTS_STATE"] = "0x67AB7A0838693A63",
    ["VEHICLE::_IS_LAW_ENFORCEMENT_VEHICLE"] = "0x1A222320871FDED3",
    ["VEHICLE::_PLAY_VEHICLE_HORN_FOR_DURATION"] = "0x73018455AC002583",
    ["VEHICLE::_SET_EMERGENCY_VEHICLE_SIREN_STATE"] = "0x23E82748BCEE97B8",
    ["VEHICLE::_SET_LIGHTS_STATE"] = "0x322DBCF7D628E999",
    ["VEHICLE::_SET_LIGHTS_TO_CONTROL_INPUT_STATE"] = "0xE4DD7ADCA161102B",
}
local id = {} -- name -> what it is called by here

-- The native's results, or nil when the call failed.
local broken = false -- a fault inside the game: nothing more is called until the script starts anew
local function call(name, sig, ...)
    if broken then
        return nil
    end
    local ok, a, b, c = pcall(vise.native.call, id[name] or name, sig, ...)
    if not ok and id[name] == nil and BY_HASH[name] ~= nil and tostring(a):find("no native", 1, true) ~= nil then
        id[name] = BY_HASH[name]
        ok, a, b, c = pcall(vise.native.call, id[name], sig, ...)
    end
    if not ok then
        if not said[name] then
            said[name] = true
            log(name .. ": " .. tostring(a))
        end
        if tostring(a):find("internal", 1, true) ~= nil then
            broken = true
            log("switched itself off after a fault in " .. name)
        end
        return nil
    end
    return a, b, c
end

local function valid(h)
    return h ~= nil and vise.native.handle_valid(h) and call("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true
end

local function coords(h)
    return call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
end

local function forward(h)
    local x, y, z = call("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", h)
    if x == nil then
        return nil
    end
    local n = math.sqrt(x * x + y * y)
    if n < 0.2 then
        return nil
    end
    return x / n, y / n, (z or 0) / n
end

-- The game's own list around a ped: 16-byte references from +0x28. Read in the same tick.
local function nearby(name, sig, ped, ...)
    local list = {}
    local buf = buffer.create(64)
    if not pcall(vise.native.call, name, sig, ped, buf, ...) then
        return list
    end
    local arr = buffer.readu32(buf, 0) + buffer.readu32(buf, 4) * 4294967296
    if arr < 65536 then
        return list
    end
    -- It never holds more than 32, and an empty slot is no valid handle.
    local n = 32
    local refs = vise.memory.read(string.format("0x%X", arr + 0x28), n * 16)
    if refs == nil then
        n = 16
        refs = vise.memory.read(string.format("0x%X", arr + 0x28), n * 16)
    end
    if refs == nil then
        return list
    end
    local seen = {}
    for i = 0, n - 1 do
        local h = buffer.readstring(refs, i * 16, 16)
        if not seen[h] and valid(h) then
            seen[h] = true
            list[#list + 1] = h
        end
    end
    return list
end

local function driver_of(veh)
    local d = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", veh, -1)
    if valid(d) then
        return d
    end
    return nil
end

-- Someone we may order around: an ordinary person, not part of a mission.
local function ordinary(ped)
    return call("PED::IS_PED_HUMAN", "h->b", ped) == true
        and call("PED::IS_PED_A_PLAYER", "h->b", ped) == false
        and call("PED::IS_PED_DEAD_OR_DYING", "h,b->b", ped, true) == false
        and call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", ped) == false
        and call("PED::_IS_PED_A_COP", "h->b", ped) == false
        and call("PED::IS_PED_FLEEING", "h->b", ped) == false
end

-- A police officer on an ordinary drive: you are not wanted, and they are on no call.
local function calm_cop(ped, me_ped, veh)
    return (act.cop or act.cop_tail) and call("PED::_IS_PED_A_COP", "h->b", ped) == true
        and call("PED::IS_PED_DEAD_OR_DYING", "h,b->b", ped, true) == false
        and call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", ped) == false
        and call("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", me_ped) == 0
        and (sirens[veh] ~= nil or call("VEHICLE::IS_VEHICLE_SIREN_AUDIO_ON", "h->b", veh) == false) -- lights alone are no call
end

-- Any force counts: the officer or the car says so.
local function police(ped, veh)
    return call("PED::_IS_PED_A_COP", "h->b", ped) == true or call("VEHICLE::_IS_LAW_ENFORCEMENT_VEHICLE", "h->b", veh) == true
end

local function fighting(ped, me)
    return call("PED::IS_PED_IN_COMBAT", "h,h->b", ped, me) == true
end

-- Roads do not move: each spot of a metre and a half is asked about once in 20 seconds.
local road_seen, road_n, road_at = {}, 0, 0
local function on_road(x, y, z)
    local key = math.floor(x / 1.5) * 16777216 + math.floor(y / 1.5) * 512 + math.floor(z / 4) % 512
    if clock - road_at > 20 or road_n > 6000 then -- far roads may not have been loaded yet
        road_seen, road_n, road_at = {}, 0, clock
    end
    local known = road_seen[key]
    if known == nil then
        known = call("PATH::IS_POINT_ON_ROAD", "v3->b", x, y, z) == true
        road_seen[key], road_n = known, road_n + 1
    end
    return known
end

-- What this script costs. When it is ever too much it looks less far and less often by itself.
local slow = false
local cost = { sum = 0, n = 0, top = 0, at = 0, bad = 0 }
local function count_cost(ms)
    cost.sum, cost.n, cost.top = cost.sum + ms, cost.n + 1, math.max(cost.top, ms)
    if clock - cost.at < 10 then
        return
    end
    local mean = cost.sum / cost.n
    if mean > 0.05 then
        log(string.format("cost: %.2f ms a frame on average, %.1f ms at most", mean, cost.top))
    end
    if mean > 2 and not slow then
        slow = true
        log("too slow: far cars are no longer looked for")
    elseif mean > 4 then
        cost.bad = cost.bad + 1
        if cost.bad >= 2 then
            broken = true
            log("too slow: switched itself off")
        end
    end
    cost.sum, cost.n, cost.top, cost.at = 0, 0, 0, clock
end

---------------------------------------------------------------------------
-- The flash
---------------------------------------------------------------------------

-- By day the headlights are off, and then the main beam alone shows nothing: the low beam blinks with it.
-- The lights are held against the game's own light switch while blinking and given back to it after that.
local function beam(veh, on, b)
    if valid(veh) then
        call("VEHICLE::_SET_LIGHTS_STATE", "h,u32,b,i32,i32->", veh, LOWBEAM, on or b.low, 0, 0)
        call("VEHICLE::_SET_LIGHTS_STATE", "h,u32,b,i32,i32->", veh, FULLBEAM, on, 0, 0)
    end
end

local function beam_end(veh, b)
    if valid(veh) then
        beam(veh, b.was, b)
        call("VEHICLE::_SET_LIGHTS_STATE", "h,u32,b,i32,i32->", veh, LOWBEAM, b.low, 0, 0)
        call("VEHICLE::_SET_LIGHTS_TO_CONTROL_INPUT_STATE", "h,u32,b,i32,i32->", veh, FULLBEAM, false, 0, 0)
        call("VEHICLE::_SET_LIGHTS_TO_CONTROL_INPUT_STATE", "h,u32,b,i32,i32->", veh, LOWBEAM, false, 0, 0)
    end
end

local function blink_tick(dt)
    for veh, b in pairs(blinks) do
        b.t = b.t - dt
        if b.t <= 0 then
            b.i = b.i + 1
            b.t = b.seq[b.i] or 0
        end
        if b.i > #b.seq then
            blinks[veh] = nil
            beam_end(veh, b)
        else
            beam(veh, b.i % 2 == 1, b) -- every frame: the game may set it back
        end
    end
end

local function blink_start(veh, seq)
    local b = blinks[veh]
    if b == nil then
        b = { was = call("VEHICLE::_GET_LIGHTS_STATE", "h,u32->b", veh, FULLBEAM) == true,
            low = call("VEHICLE::_GET_LIGHTS_STATE", "h,u32->b", veh, LOWBEAM) == true }
        log("flash: low beam " .. (b.low and "on" or "off") .. ", main beam " .. (b.was and "on" or "off"))
        blinks[veh] = b
    end
    b.seq = seq or BLINKS
    b.i, b.t = 1, b.seq[1]
    beam(veh, true, b)
end

local function horn(veh, ms)
    call("VEHICLE::_PLAY_VEHICLE_HORN_FOR_DURATION", "h,i32->", veh, ms)
end

-- The siren with its lights for a moment. Held every frame, and only ever on a car whose siren was off.
-- One that already drives with its lights on uses headlights and horn: its own lights stay as they are.
local function siren(veh, seq)
    if sirens[veh] == nil and call("VEHICLE::IS_VEHICLE_SIREN_ON", "h->b", veh) ~= false then
        blink_start(veh)
        horn(veh, 350)
        return
    end
    sirens[veh] = { seq = seq, i = 1, t = seq[1] }
end

local function siren_tick(dt)
    for veh, b in pairs(sirens) do
        b.t = b.t - dt
        if b.t <= 0 then
            if not said.siren and b.i == 1 and valid(veh) then
                said.siren = true
                log("siren: lights " .. tostring(call("VEHICLE::IS_VEHICLE_SIREN_ON", "h->b", veh)) .. ", sound " .. tostring(call("VEHICLE::IS_VEHICLE_SIREN_AUDIO_ON", "h->b", veh)))
            end
            b.i = b.i + 1
            b.t = b.seq[b.i] or 0
        end
        local on = b.i % 2 == 1 and b.i <= #b.seq
        if valid(veh) then
            call("VEHICLE::_SET_EMERGENCY_VEHICLE_SIREN_STATE", "h,i32,i32,i32->", veh, on and 1 or 0, 0, 0)
        end
        if b.i > #b.seq then
            sirens[veh] = nil
        end
    end
end

-- It makes room for you of its own will: the game's driver must not honk when you then pass close by.
local function no_grudge(veh)
    gave[veh] = clock + GAVE_WAY
    if not hushed[veh] then
        hushed[veh] = clock
        call("AUDIO::SET_HORN_ENABLED", "h,b->", veh, false)
    end
end

local function click()
    local a = vise.audio
    local ok, played = pcall(function()
        return a.play(CLICK)
    end)
    if (not ok or played ~= true) and not said.click then
        said.click = true
        log("no click: " .. tostring(played))
    end
end

-- "%" becomes male or female: who is spoken to, so the player.
local LINES = {
    rich = { "compliment_nice_vehicle_%", "compliment_nice_car", "amb_exterior_expensive_car", "generic_impressed" },
    flirt = { "catcall_comment_%_looks_good", "compliment_looking_good_%", "harassed_encourage", "greet_%_engaged", "generic_interested" },
    like = { "greet_friendly_%", "greet_friendly", "whats_up", "generic_impressed" },
    snub = { "harassed_discourage", "generic_not_impressed", "insult_response_dismissive", "whatever", "greet_dismissive" },
    what = { "whats_your_problem", "can_i_help_you", "what_the_hell", "staring" },
    annoyed = { "had_enough", "just_leave_me", "quit_it", "whatever_agitated", "im_leaving_wary" },
    traffic = { "generic_outrage_driving", "callout_blocked_vehicle_pedestrian", "what_the_hell", "whats_your_problem" },
    stubborn = { "whatever", "generic_not_impressed", "insult_response_dismissive" },
    angry = { "generic_outrage_driving", "insult_response_agitated", "what_the_hell", "whats_your_problem" },
    behind = { "generic_outrage_driving", "what_the_hell", "whats_your_problem", "insult_response_agitated" },
    fight = { "challenge_threaten_staring", "challenge_threaten", "generic_snap_fight" },
}

---------------------------------------------------------------------------
-- Cars make way
--
-- Nobody gets a driving order: that wipes the route a driver has planned, and they turn off somewhere else after it.
-- plugins\nosee_flash_to_pass.asi writes another lane into that route. From there on it is the driver's own plan: the game steers
-- the car over in one bend, keeps its distance there and brakes for others as for any other lane. Nothing is held or taken
-- back. A taken lane is waited for: the car speeds up to go in ahead of the car there, never in behind it.
--
-- "The route" below is the plugin's list of points along the middle of the car's lane. Others are seen along it:
-- metres ahead, and metres to the right of that middle.
---------------------------------------------------------------------------

-- Where a thing is, seen from a car: metres ahead and metres to the right.
local function rel(o, me)
    local dx, dy = o.x - me.x, o.y - me.y
    return dx * me.fx + dy * me.fy, dx * me.fy - dy * me.fx
end

local function clamp(v, lo, hi)
    return math.max(lo, math.min(hi, v))
end

-- How far car o is beside the lane that car c is in, and how far ahead. Also round a bend: on the same arc the bearing
-- to a car is half of what it has turned. c.dx, c.dy is a steadier direction than the nose's, where known.
local function lane_err(o, c)
    local fx, fy = c.dx or c.fx, c.dy or c.fy
    local dx, dy = o.x - c.x, o.y - c.y
    local a, r = dx * fx + dy * fy, dx * fy - dy * fx
    local turned = math.atan2(o.fx * fy - o.fy * fx, o.fx * fx + o.fy * fy)
    return math.sqrt(dx * dx + dy * dy) * math.sin(math.atan2(r, a) - turned / 2), a
end

local function key_of(h)
    local a, b, c, d = string.unpack("<I4I4I4I4", h)
    return string.format("%d-%d-%d-%d", a, b, c, d)
end

local function ask_plugin(h, c, metres, boost, want, cap)
    local a, b, d, e = string.unpack("<I4I4I4I4", h)
    vise.events.emit("nosee_flash:route", string.format("%d %d %d %d %.2f %.2f %s %.3f %d %.2f", a, b, d, e, c.x, c.y, metres, boost, want and 1 or 0, cap or 0))
end

-- The route as pieces { x, y, dx, dy, len, s }.
local function pieces(text)
    local list, px, py, s = {}, nil, nil, 0
    for a, b in string.gmatch(text, "(%-?[%d%.]+) (%-?[%d%.]+)") do
        local x, y = tonumber(a), tonumber(b)
        if x == nil or y == nil then
            return {}
        end
        if px ~= nil then
            local dx, dy = x - px, y - py
            local len = math.sqrt(dx * dx + dy * dy)
            if len > 60 then
                break
            elseif len > 0.5 then
                list[#list + 1] = { x = px, y = py, dx = dx / len, dy = dy / len, len = len, s = s }
                s = s + len
                px, py = x, y
            end
        else
            px, py = x, y
        end
    end
    return list
end

-- Metres along the route, metres to the right of it, and the piece it is beside. The first and last piece go on.
local function along(route, o)
    local best, bs, br, bp
    for i, p in ipairs(route) do
        local dx, dy = o.x - p.x, o.y - p.y
        local a, r = dx * p.dx + dy * p.dy, dx * p.dy - dy * p.dx
        local over = (a < 0 and i > 1) and -a or (a > p.len and i < #route) and a - p.len or 0
        local d = math.abs(r) + over
        if best == nil or d < best then
            best, bs, br, bp = d, p.s + a, r, p
        end
    end
    return bs, br, bp
end

-- The point `s` metres along the route and `r` metres to its right.
local function route_point(route, s, r)
    local p = route[1]
    for _, q in ipairs(route) do
        if q.s <= s then
            p = q
        end
    end
    local a = s - p.s
    return p.x + p.dx * a + p.dy * r, p.y + p.dy * a - p.dx * r
end

-- Metres until the route turns off (35 degrees from where it goes now), or its end.
local function turn_in(route, s, from)
    for _, p in ipairs(route) do
        if p.s + p.len > s and p.dx * from.dx + p.dy * from.dy < 0.82 then
            return p.s - s
        end
    end
    local last = route[#route]
    return last.s + last.len - s
end

-- Which way it turns there: 1 right, -1 left, nil when it does not.
local function turn_side(route, s, from)
    for _, p in ipairs(route) do
        if p.s + p.len > s and p.dx * from.dx + p.dy * from.dy < 0.82 then
            return p.dx * from.dy - p.dy * from.dx > 0 and 1 or -1
        end
    end
    return nil
end

-- Is there road all the way beside the route? A side road's mouth or a driveway is only a few metres of it.
-- `lenient`: one spot without road between two with road is only a hole in the map.
local function strip(y, r, from, to, lenient)
    local missed = false
    for d = from, to, 6 do
        local x, yy = route_point(y.route, y.s + d, r)
        if on_road(x, yy, y.z) then
            missed = false
        elseif missed or not lenient then
            return false
        else
            missed = true
        end
    end
    return true
end

-- The place it is on its way to is taken too, so others count it there.
local function togo(y)
    return y.to ~= nil and y.to - y.r or 0
end

local function around(y, cars, veh, h_me)
    local list = {}
    for _, o in ipairs(cars) do
        if o.h ~= veh and o.fx ~= nil and math.abs(o.z - y.z) < 4 then
            local s, r, p = along(y.route, o)
            local with = o.fx * p.dx + o.fy * p.dy
            if s < y.s - 12 and with > 0.5 and y.car ~= nil then -- the route does not reach back there
                r = y.r - (lane_err(y.car, o))
            end
            list[#list + 1] = { h = o.h, a = s - y.s, r = r, v = o.v * with, against = with < -0.3 }
            local drift = o.v * (o.fx * p.dy - o.fy * p.dx) -- m/s to the right: it is changing lanes
            if h_me ~= o.h and math.abs(drift) > 0.7 and math.abs(drift) < 4 and math.abs(s - y.s) < 60 then
                list[#list + 1] = { h = o.h, a = s - y.s, r = r + drift * 1.3, v = o.v * with, against = false }
            end
            local other = yielding[o.h]
            local over = other ~= nil and togo(other) or 0
            if math.abs(over) > 0.5 then -- the place it is moving to is taken too
                list[#list + 1] = { h = o.h, a = s - y.s, r = r + over, v = o.v * with, against = false }
            end
        end
    end
    return list
end

local function people_in(y, peds, lo, hi, far)
    for _, p in ipairs(peds) do
        if not p.riding and math.abs(p.z - y.z) < 3 then
            local s, r = along(y.route, p)
            if s - y.s > -3 and s - y.s < far and r > lo and r < hi then
                return true
            end
        end
    end
    return false
end

-- Room for a car of speed v at metre 0 of the lane around r? Moving over takes 2 to 3 seconds. Who is faster brakes for
-- it at 3 m/s2 at most, and nobody there has to brake hard.
local function clear_at(others, r, v)
    for _, o in ipairs(others) do
        if math.abs(o.r - r) < 1.9 then
            local front, rear = 7 + v * 0.15, 7 + o.v * 0.2
            local up, down = math.max(0, o.v - v), math.max(0, v - o.v)
            if o.a >= 0 and o.a < front + down * 1.2 + down * down / 6 or o.a < 0 and -o.a < rear + up * 1.8 + up * up / 6 then
                return false
            end
        end
    end
    return true
end

-- At high speed the road is judged only as far as the route is known: 60 to 220 m.
local function known(y)
    local last = y.route[#y.route]
    return clamp(last.s + last.len - y.s - 5, 60, 220)
end

-- How a car can get into the lane on one side: nil when it cannot, else { ready, s = metres to gain, v, cost }.
local function find_gap(y, side, others, peds)
    local w, v = y.w, y.v
    -- The lane has to go on long enough to stay there, and the car must not have to come back for a turn.
    local ahead = math.min(math.max(60, v * 6), known(y))
    if y.room[side] < ahead or clock - (y.bad[side] or -100) < 3 then
        return nil
    end
    if y.turn < ahead and turn_side(y.route, y.s, select(3, along(y.route, y.car))) ~= side then
        return nil
    end
    if people_in(y, peds, side > 0 and 1 or -w - 2, side > 0 and w + 2 or -1, ahead) then
        return nil
    end
    local lane, front = {}, 200
    for _, o in ipairs(others) do
        if math.abs(o.r - w * side) < 1.9 then
            if o.against or (o.v < 2 and o.a > -5 and o.a < ahead) then
                y.bad[side] = clock -- parked cars, or someone going the wrong way
            elseif o.v >= 2 then
                lane[#lane + 1] = o
            end
        elseif math.abs(o.r) <= 1.5 and o.a > 0 then
            front = math.min(front, o.a)
        end
    end
    if clock - (y.bad[side] or -100) < 3 then
        return nil
    end
    if y.boss ~= nil then -- for another driver: not in front of you
        for _, o in ipairs(others) do
            if o.h == y.you and o.a < 5 and o.a > -60 and math.abs(o.r - w * side) < 2.5 then
                return nil
            end
        end
    end
    local base = 0
    if clear_at(others, w * side, v) then
        return { ready = true, s = 0, v = y.v0, cost = base }
    end
    local best
    for _, o in ipairs(lane) do
        -- Only ahead of someone: getting in behind would need braking right in front of you.
        local s = o.a + 8 + o.v * 0.25
        local fits = s < 45 and front > s + 10 and o.v < y.v0 + 3 -- a faster one goes by itself
        for _, q in ipairs(lane) do
            if q ~= o and q.a > o.a and q.a - s < 7 + v * 0.15 then
                fits = false
            end
        end
        if fits then
            local cost = base + math.max(s, 0) + math.max(0, o.v - v) * 4 -- passing someone faster takes long
            if best == nil or cost < best.cost then
                best = { ready = false, s = s, v = o.v + 5 + clamp(s * 0.25, 0, 6), cost = cost }
            end
        end
    end
    return best
end

local function finish_car(veh, y, why)
    yielding[veh] = nil
    by_key[y.key] = nil
    yielded[veh] = clock
    if y.signal ~= nil and valid(veh) then
        call("VEHICLE::SET_VEHICLE_INDICATOR_LIGHTS", "h,b,b->", veh, y.signal < 0, false)
    end
    log(string.format("car: %s; %.1f s, speed %.0f -> %.0f (lowest %.0f)", why, clock - y.since, y.v0, y.v, y.low))
end

-- The indicator. side: 1 right, -1 left, nil off.
local function signal(veh, y, side)
    if y.signal ~= nil and y.signal ~= side then
        call("VEHICLE::SET_VEHICLE_INDICATOR_LIGHTS", "h,b,b->", veh, y.signal < 0, false)
    end
    y.signal = side
    if side ~= nil then
        call("VEHICLE::SET_VEHICLE_INDICATOR_LIGHTS", "h,b,b->", veh, side < 0, true)
    end
end

-- Nothing more to do: the extra speed fades and the car is left alone.
local function leave(y, why)
    if y.state ~= "leave" then
        y.state, y.boost, y.why, y.left_at = "leave", 1.0, why, clock
    end
end

local function driver_says(ped, me, mood)
    local names = {}
    for _, n in ipairs(LINES[mood]) do
        names[#names + 1] = n
    end
    talks[#talks + 1] = { ped = ped, me = me.ped, riding = true, mood = mood, names = names, i = 0, at = clock + 0.3 }
end

-- What a driver is like. Rolled once, so flashing again does not change it.
local function temper(drv, fast, cop)
    local t = tempers[drv]
    if t == nil then
        local roll = math.random()
        t = { kind = cop and (roll < set.cop_show / 100 and "cop" or "kind") or not act.races and "kind" or fast and (roll < set.sport / 100 and "sport" or "kind")
            or roll < set.stubborn / 100 and "stubborn" or roll < (set.stubborn + set.angry) / 100 and "angry" or "kind" }
        tempers[drv] = t
    end
    t.at = clock
    return t.kind
end

-- Nobody it would run up to: going faster must not end in hard braking right in front of you.
local function free_ahead(y, others, secs, r)
    local soon = math.max(y.v * 1.15, (y.wish or y.v0) * y.soft)
    for _, o in ipairs(others) do
        local over = math.max(0, soon - o.v)
        if o.a > 0 and o.a < 12 + y.v * secs + over * 4 + over * over / 6 and math.abs(o.r - (r or y.r)) < 2.2 and o.v < y.v * 1.1 + 2 then
            return false
        end
    end
    return true
end

-- Faster than you, so that you need not brake behind it: a share of what its route allows.
local function faster(y, me, by, most)
    local base = math.max(y.wish or 0, y.v0, 8)
    return clamp(((me ~= nil and me.v or 0) + by) / base, 1.0, y.fast and most + 0.5 or most)
end

-- One order for the plugin, see the top of nosee_flash_to_pass.cpp.
local function ask_lane(h, y, side, lead, length, metres)
    local a, b, d, e = string.unpack("<I4I4I4I4", h)
    vise.events.emit("nosee_flash:lane", string.format("%d %d %d %d %.2f %.2f %d %.1f %.1f %.2f", a, b, d, e, y.x, y.y, side, lead, length, metres or 0))
end

-- Writes the lane into the car's own plan. The bend takes 2.4 s: quick, and still no more than a third of what tyres hold.
local function change_lane(c, y, side, why)
    y.asking, y.ask_side = clock, side
    y.bend = clamp(y.v * set.move, 22, 240)
    ask_lane(c.h, y, side, 2 + y.v * 0.2, y.bend)
    signal(c.h, y, side)
    if why ~= nil then
        log(string.format("car: %s lane, %s, %.0f m/s", side > 0 and "right" or "left", why, y.v))
    end
end

-- A second or two of extra speed when that is what it takes; nothing is taken back once the change has begun.
local function yield_step(c, y, cars, peds, me)
    y.z, y.v = c.z, c.v
    y.low = math.min(y.low, c.v)
    if y.state == "leave" or y.route == nil or #y.route < 2 then
        return
    end
    local piece
    y.car = c
    local was = y.r
    y.s, y.r, piece = along(y.route, c)
    local others = around(y, cars, c.h, me ~= nil and me.h or nil)
    local behind, my_r = -100, 100 -- how far behind it you are, and how far beside its lane
    if me ~= nil then
        behind = y.s - (along(y.route, me))
        for _, o in ipairs(others) do
            if o.h == me.h then
                my_r = o.r
            end
        end
    end
    local passed = behind < -12
    local closing = me ~= nil and me.v - c.v or 0
    local danger = closing > 5 and behind > 0 and behind < 15 + closing * 6 -- you are there before it has found its way over
    local close = danger or behind > 0 and behind < math.max(45, (me ~= nil and me.v or 0) * 3)
    y.turn = turn_in(y.route, y.s, piece)
    y.free = free_ahead(y, others, 1)
    if y.state ~= "look" and clock >= y.trace then
        y.trace = clock + 1
        log(string.format("  %s: car %.1f m beside its lane, %.0f m/s x%.2f, you %.0f m behind, %.1f m beside, %.0f m/s", y.state, y.r,
            c.v, y.soft, behind, my_r, me ~= nil and me.v or 0))
    end

    if y.state == "pass" then
        if clock > y.till then
            return leave(y, "went by")
        end
        y.boost = math.abs(y.r) < 0.8 and free_ahead(y, others, 2) and 1.25 or 1.0
        return
    end

    -- Will not give way: shows you that it is faster. When you keep up, it sees that you are faster and makes room.
    if y.state == "race" then
        local ahead_free = free_ahead(y, others, 1.5)
        y.boost = ahead_free and faster(y, me, y.sport and 12 or 6, 1.9) or 1.0
        y.blocked = not ahead_free and (y.blocked or clock) or nil
        local keeps_up = behind > 0 and behind < 18 + c.v * 0.6 and me ~= nil and me.v > c.v - 1.5
        y.kept_up = keeps_up and (y.kept_up or clock) or nil
        if passed then
            return leave(y, "you are past")
        elseif behind > 110 then
            return leave(y, "it outran you")
        elseif clock > y.till and not (y.sport and me ~= nil and c.v > me.v + 2 and clock < y.since + 30) or y.sport and y.blocked ~= nil and clock > y.blocked + 0.4
            or clock > y.since + (y.sport and 6 or RACE_MIN) and (y.again or y.blocked ~= nil and clock > y.blocked + 1.0
            or y.kept_up ~= nil and clock > y.kept_up + RACE_MIN) then
            log(string.format("car: sees that you are faster and gives way, %.0f m/s, you %.0f m/s", c.v, me ~= nil and me.v or 0))
            if tempers[y.drv] ~= nil then
                tempers[y.drv].kind = "kind"
            end
            y.state, y.till, y.act, y.auto = "look", clock + YIELD_MAX, clock, nil
            no_grudge(c.h)
        end
        return
    end

    if y.state == "look" then
        if passed or behind > set.reach + 20 then
            return leave(y, passed and "you are past" or "you are far")
        elseif clock > y.till then
            return leave(y, "no gap")
        elseif clock < y.act or y.asking ~= nil and clock < y.asking + 0.6 then
            return -- has not noticed yet, or the plugin is at it
        elseif call("VEHICLE::IS_VEHICLE_STOPPED_AT_TRAFFIC_LIGHTS", "h->b", c.h) == true then
            return leave(y, "red light")
        end
        if behind < 90 and math.abs(my_r) > 2.8 then
            y.aside = y.aside or clock
            if clock > y.aside + 0.6 then
                return leave(y, "you are in another lane")
            end
        else
            y.aside = nil
        end
        if y.change == -1 then
            return -- goes around someone by itself: not asked for, not stopped
        elseif y.change == 1 then -- is changing lanes by itself right now: good, and there it stays
            return change_lane(c, y, y.change, "was going there by itself")
        end
        if y.unknown ~= 0 then
            return leave(y, "its lanes are not known (" .. tostring(y.unknown) .. ")")
        end
        local side, gap = 1, find_gap(y, 1, others, peds) -- never to the left: that is the fast lane
        if gap ~= nil and gap.ready then
            y.boost = close and free_ahead(y, others, 1.2, y.w * side) and faster(y, me, 1, 1.3) or 1.0
            return change_lane(c, y, side, string.format("%.0f m of it, you %.0f m behind", y.room[side], behind))
        end
        -- No way over yet. It does not dawdle in front of you meanwhile.
        local quick = y.free and free_ahead(y, others, 1.5)
        y.boost = quick and close and faster(y, me, danger and 3 or 1, danger and 1.7 or y.auto and 1.1 or 1.3) or 1.0
        if gap ~= nil then
            y.boost = quick and clamp(gap.v / math.max(y.wish or 0, y.v0, 5), y.boost, math.max(y.boost, y.auto and 1.15 or 1.5)) or 1.0
            local plan = "passes the car on the " .. (side > 0 and "right" or "left")
            if plan ~= y.plan then
                y.plan = plan
                log("car: " .. plan .. string.format(", %.0f m, %.0f m/s there, speed x%.2f", gap.s, gap.v, y.boost))
            end
            return
        end
        if math.max(y.room[1], y.room[-1]) > 30 or y.auto or y.boss ~= nil then
            return -- more than one lane: its turn comes, or it only goes faster
        end
        -- One lane: once a little to the right, never near its edge.
        local room = clamp(y.w / 2 - 1.0, 0.3, EDGE)
        local length = math.min(clamp(y.v * EDGE_FOR, 40, 180), known(y) - 10)
        if act.edge and not y.edged and behind < 45 and length > 35 and y.turn > 25 + y.v * 2 and strip(y, room + 1.0, -3, 36) and not people_in(y, peds, 0.5, 4, 40) then
            for _, o in ipairs(others) do
                if o.r > 1.2 and o.r < 3.2 and o.a > -8 and o.a < 40 then
                    return
                end
            end
            y.edged, y.edge_till = true, clock + (length + 5) / math.max(y.v, 5)
            ask_lane(c.h, y, 0, 2 + y.v * 0.2, length, room)
        end
        return
    end

    if y.state == "move" then
        if y.r * y.side < -0.6 then
            y.to = 0 -- the route beside it is the new lane from here on
        elseif y.to == nil then
            y.to = y.side * y.w
        end
        local left = math.abs(y.to - y.r)
        y.boost = close and y.free and free_ahead(y, others, 1.2, y.to) and faster(y, me, 1, 1.3) or 1.0
        if y.to == 0 and left < 0.8 or left < 0.6 then
            signal(c.h, y, nil)
            log(string.format("car: in the lane on the %s %.1f s after it began, %.1f s after the flash", y.side > 0 and "right" or "left", clock - y.began, clock - y.since))
            y.state, y.base, y.to, y.done, y.boost = "keep", y.to, nil, clock, 1.0
        elseif clock > y.began + set.move + 4 then
            signal(c.h, y, nil)
            return leave(y, string.format("did not get over, %.1f m to go", left))
        end
        return
    end

    -- keep: it drives on in its new lane, by itself. Only its own wish to come back in front of you has to wait.
    y.boost = 1.0
    if passed or behind > set.reach + 20 or clock > y.done + set.keep then
        return leave(y, passed and "you are past" or "drives on in its lane")
    end
    if math.abs(y.r - was) > y.w * 0.55 then
        y.base = 0
    end
    if y.change == -y.side and behind < 160 and math.abs(y.r - y.base) < 0.9 then
        ask_lane(c.h, y, y.side, 0, 20, 1)
    elseif math.abs(y.r - y.base) > 1.4 and not y.back_said then
        y.back_said = true
        log(string.format("car: goes back by itself (%.1f m)", y.r))
    end
end

-- Every frame while it has something to hold: the plugin keeps the bend and the speed in the car's plan.
local function line_tick(veh, y, dt)
    -- The speed changes gently: dropping the extra speed at once looks like braking to you.
    y.soft = y.soft + clamp(y.boost - y.soft, -(y.free == false and 1.6 or 0.09) * dt, 0.5 * dt)
    y.ask = y.ask - dt
    local want = y.ask <= 0
    if want then
        y.ask = 0.25
        if clock - y.heard > 1.5 then
            if not said.plugin then
                said.plugin = true
                log("no answer about a car's route: is plugins\\nosee_flash_to_pass.asi there?")
            end
            return finish_car(veh, y, "no route")
        end
    end
    local holds = y.state == "move" or y.edge_till ~= nil and clock < y.edge_till
    if holds or y.soft ~= 1.0 then
        y.moved = true
        ask_plugin(veh, y, "own", y.soft, want)
    elseif y.moved then
        y.moved = nil
        ask_plugin(veh, y, "own", 1.0, want) -- the route's own speeds again
    elseif want then
        ask_plugin(veh, y, "keep", 1.0, true)
    end
    if y.state == "leave" and not y.moved then
        finish_car(veh, y, y.why)
    end
end

vise.events.on("nosee_flash:lane_info", function(v)
    local veh = type(v) == "table" and by_key[v.k] or nil
    local y = veh ~= nil and yielding[veh] or nil
    if y == nil then
        return
    end
    if v.s == 11 then
        log("car: wanted back in front of you, stays")
        return
    elseif y.asking == nil then
        return -- about the edge
    end
    local side = y.ask_side
    y.asking = nil
    if v.s == 0 or v.s == 10 then
        y.state, y.side, y.began, y.to = "move", side, clock, nil
        return
    end
    signal(veh, y, nil)
    log(string.format("car: no lane change (%s), lane %s of %s, %s m of the other", tostring(v.s), tostring(v.l), tostring(v.n), tostring(v.m)))
    y.boost, y.bad[side] = 1.0, clock
    if v.s ~= 7 and v.s ~= 8 then
        leave(y, "its lanes are not known (" .. tostring(v.s) .. ")")
    end
end)

vise.events.on("nosee_flash:route_info", function(v)
    if type(v) ~= "table" or v.k == nil then
        return
    end
    local veh = by_key[v.k]
    local y = veh ~= nil and yielding[veh] or nil
    if v.s == 0 and veh ~= nil then
        wishes[veh] = { v = tonumber(v.t) or 0, at = clock }
    end
    if y == nil then
        return
    end
    if v.s ~= 0 then
        return finish_car(veh, y, "route not readable (" .. tostring(v.s) .. ")")
    end
    y.heard = clock
    y.route = pieces(v.p or "")
    local w = tonumber(v.w) or 0
    y.w = w > 2.7 and w < 4.6 and w or LANE
    y.unknown, y.change = tonumber(v.a) or 9, tonumber(v.c) or 0
    y.room[1], y.room[-1] = tonumber(v.r) or 0, tonumber(v.f) or 0
    if y.soft == 1.0 then
        y.wish = tonumber(v.t) -- what its route allows without our extra
    end
    if not y.told then
        y.told = true
        local last = y.route[#y.route]
        log(string.format("car: %d route pieces, %.0f m, %s lanes of %.1f m, right goes on %.0f m, left %.0f m (%d)", #y.route, last ~= nil and last.s + last.len or 0,
            tostring(v.n), w, y.room[1], y.room[-1], y.unknown))
    end
end)

local function start_car(c, state)
    local act = clock + 0.05 + math.random() * 0.25 -- people notice at different speeds
    local y = { drv = c.drv, key = key_of(c.h), state = state, x = c.x, y = c.y, z = c.z, v = c.v, v0 = c.v, low = c.v, r = 0,
        boost = 1.0, soft = 1.0, since = clock, act = act, till = act + YIELD_MAX, heard = clock, ask = 0, trace = 0, w = LANE,
        bad = {}, room = { [1] = 0, [-1] = 0 }, unknown = 0, change = 0 }
    yielding[c.h] = y
    by_key[y.key] = c.h
    yield_wait = math.min(yield_wait, 0.08) -- the answer about its route is there by then
    return y
end

-- Ordinary traffic ahead of you in your own lane, the nearest first.
local function in_my_lane(me, cars, reach)
    local ahead = {}
    for _, c in ipairs(cars) do
        if c.h ~= me.h and c.fx ~= nil and c.fx * me.fx + c.fy * me.fy > 0.6 then
            local r, a = lane_err(c, me)
            if a >= CAR_MIN and a <= reach and math.abs(r) <= math.min(LANE_HALF + a * 0.012, 3.0)
                and math.abs(c.z - me.z - (me.fz or 0) * a) < 5 + a * 0.04 then
                c.ahead = a
                ahead[#ahead + 1] = c
            end
        end
    end
    table.sort(ahead, function(p, q)
        return p.ahead < q.ahead
    end)
    return ahead
end

local function may_ask(c, me)
    return c.drv ~= nil and c.v > 4 -- a car at a light or in a jam has nowhere to go
        and (ordinary(c.drv) or act.cop and calm_cop(c.drv, me.ped, c.h)) and not fighting(c.drv, me.ped)
        and call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", c.h) == false
end

-- Why a car is not asked, for the log.
local function why_not(c, me)
    if c.drv == nil then
        return "no driver"
    end
    local function yes(name, h)
        return call(name, "h->b", h) == true
    end
    return (c.v <= 4 and "slow " or "")
        .. ((yes("ENTITY::IS_ENTITY_A_MISSION_ENTITY", c.drv) or yes("ENTITY::IS_ENTITY_A_MISSION_ENTITY", c.h)) and "mission " or "")
        .. (police(c.drv, c.h) and "police " or "")
        .. (yes("VEHICLE::IS_VEHICLE_SIREN_ON", c.h) and "lights " or "")
        .. (yes("VEHICLE::IS_VEHICLE_SIREN_AUDIO_ON", c.h) and "siren " or "")
        .. (yes("PED::IS_PED_FLEEING", c.drv) and "fleeing " or "")
        .. (fighting(c.drv, me.ped) and "fighting " or "")
        .. "wanted " .. tostring(call("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", me.ped))
        .. string.format(", model %08X", call("ENTITY::GET_ENTITY_MODEL", "h->u32", c.h) or 0)
end

-- The car you flash at answers, also when it is not one that moves over: oncoming, at a light, in the next lane, on a call.
local replies = {} -- { h, drv, at, how }
local replied = {} -- vehicle -> clock

local function reply(me, cars)
    local best, best_d, best_a
    for _, c in ipairs(cars) do
        if c.h ~= me.h and c.drv ~= nil and c.fx ~= nil and (gave[c.h] or 0) < clock or yielding[c.h] ~= nil then
            local a, r = rel(c, me)
            if a > 2 and a < REPLY_MAX and math.abs(r) < 2.5 + a * 0.12 and math.abs(c.z - me.z - (me.fz or 0) * a) < 5 then
                local d = math.abs(r) * 4 + a
                if best_d == nil or d < best_d then
                    best, best_d, best_a = c, d, a
                end
            end
        end
    end
    local c = best
    if c == nil or yielding[c.h] ~= nil or sirens[c.h] ~= nil or clock - (replied[c.h] or -100) < REPLY_AGAIN
        or call("PED::IS_PED_A_PLAYER", "h->b", c.drv) ~= false or call("PED::IS_PED_DEAD_OR_DYING", "h,b->b", c.drv, true) ~= false
        or fighting(c.drv, me.ped) then
        return
    end
    local cop = police(c.drv, c.h)
    if cop and (not act.cop or call("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", me.ped) ~= 0) then
        return
    end
    replied[c.h] = clock
    local roll, how = math.random(), "flash"
    if cop then -- a car of the story keeps its siren as the story left it
        how = call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", c.h) == false and "siren" or "both"
    elseif c.fx * me.fx + c.fy * me.fy > 0 then
        how = roll < 0.45 and "flash" or roll < 0.8 and "horn" or "both"
    elseif roll > 0.85 then
        how = "both"
    end
    log(string.format("reply: %s, %.0f m ahead, %.0f m/s (%s)", how, best_a, c.v, why_not(c, me)))
    replies[#replies + 1] = { h = c.h, drv = c.drv, how = how, at = clock + 0.35 + math.random() * 0.5 }
end

local function reply_tick()
    for i = #replies, 1, -1 do
        local p = replies[i]
        if clock >= p.at then
            table.remove(replies, i)
            if valid(p.h) and driver_of(p.h) == p.drv then
                if p.how == "siren" then
                    siren(p.h, WARBLE)
                end
                if p.how == "flash" or p.how == "both" then
                    blink_start(p.h)
                end
                if p.how == "horn" or p.how == "both" then
                    horn(p.h, 250 + math.random(0, 300))
                end
            end
        end
    end
end

local function make_way(me, cars)
    local asked, most = 0, me.v > 25 and set.cars + 1 or set.cars
    for _, c in ipairs(in_my_lane(me, cars, clamp(me.v * REACH_TIME, REACH_MIN, set.reach))) do
        if asked >= most then
            break
        end
        if yielding[c.h] ~= nil then
            asked = asked + 1
        elseif clock - (yielded[c.h] or -100) > YIELD_AGAIN and may_ask(c, me) then
            asked = asked + 1
            local class = call("VEHICLE::GET_VEHICLE_CLASS", "h->u32", c.h) or -1
            local cop = police(c.drv, c.h)
            local kind = temper(c.drv, FAST[class], cop)
            log(string.format("car %.0f m ahead is asked, %.0f m/s, you %.0f m/s, %s%s, class %d", c.ahead, c.v, me.v, kind, cop and " police" or "", class))
            if kind == "cop" then -- you flashed at the police: it shows you so, and gives way the next time
                siren(c.h, SHOW)
                yielded[c.h], gave[c.h] = clock - YIELD_AGAIN + 3, clock + 10
                tempers[c.drv].kind = "kind"
                return
            elseif cop then
                siren(c.h, WARBLE)
            end
            local y = start_car(c, kind == "kind" and "look" or "race")
            y.fast, y.sport = FAST[class], kind == "sport"
            if kind == "kind" then
                no_grudge(c.h)
            elseif kind == "sport" then
                y.till = clock + set.race + 4
            else
                y.till = clock + set.race
                if act.talk then
                    driver_says(c.drv, me, kind)
                end
            end
        end
    end
    -- Flashing again is the same wish: whoever is making way stays at it.
    for _, y in pairs(yielding) do
        if y.state == "look" then
            y.auto, y.till = nil, math.max(y.till, clock + HOLD_MAX)
        elseif y.state == "race" and clock > y.since + 1 then
            y.again = true
        end
    end
end

-- You come up fast: some see you in the mirror and move over by themselves.
local function notice(me, cars)
    local list = in_my_lane(me, cars, set.reach)
    local c = list[1]
    if c ~= nil and (yielding[c.h] ~= nil or noticed[c.h] ~= nil) then
        c = list[2] -- the one in front of it
    end
    if c == nil or c.ahead < 15 or yielding[c.h] ~= nil or noticed[c.h] ~= nil then
        return
    end
    local closing = me.v - c.v
    if closing < 5 or c.ahead > 20 + closing * 10 or not may_ask(c, me) then
        return
    end
    noticed[c.h] = clock
    local t = tempers[c.drv]
    if (t == nil or t.kind == "kind") and math.random() < set.auto_chance / 100 then
        log(string.format("car %.0f m ahead sees you coming, %.0f m/s, you %.0f m/s", c.ahead, c.v, me.v))
        local y = start_car(c, "look")
        y.auto, y.fast = true, FAST[call("VEHICLE::GET_VEHICLE_CLASS", "h->u32", c.h) or -1]
        no_grudge(c.h)
    end
end

---------------------------------------------------------------------------
-- Someone faster behind you
--
-- How fast a driver wants to go is what their own route allows here, or what they came up with. Only one who wants to
-- go clearly faster than you, close behind you in your lane, loses patience; and not when you cannot go faster either.
---------------------------------------------------------------------------

local function wish_of(h)
    local w, p = wishes[h], peaks[h]
    return math.max(w ~= nil and w.v * 0.9 or 0, p ~= nil and p.v or 0)
end

local function tail_tick(me, cars)
    local near, near_d, mine
    for _, o in ipairs(cars) do
        if o.h ~= me.h and o.fx ~= nil and o.drv ~= nil and o.fx * me.fx + o.fy * me.fy > 0.8 and math.abs(o.z - me.z) < 5 then
            local r, d = lane_err(me, o) -- you, seen from them
            if d > 3 and d < 60 then
                local p = peaks[o.h]
                if p == nil or o.v >= p.v or clock - p.at > 15 then
                    peaks[o.h] = { v = o.v, at = clock }
                end
                if math.abs(r) < 2.2 and d < 10 + o.v * 1.3 and (near == nil or d < near_d) then
                    near, near_d = o, d
                end
            end
        end
        if tail ~= nil and o.h == tail.h then
            mine = o
        end
    end
    if tail ~= nil then
        if mine == nil or mine.fx == nil or mine.drv ~= tail.drv or not (ordinary(tail.drv) or calm_cop(tail.drv, me.ped, tail.h)) then
            tail = nil
        elseif near == nil or near.h ~= tail.h then
            tail.gone = (tail.gone or 0) + 1
            if tail.gone >= 3 then
                if tail.stage > 0 and math.abs((lane_err(me, mine))) > 2.2 and yielding[mine.h] == nil then
                    log("behind: you made room, they pass")
                    local y = start_car(mine, "pass")
                    y.till = clock + 8
                end
                tail = nil
            end
            return
        else
            tail.gone = nil
        end
    end
    if near == nil or yielding[near.h] ~= nil or (tired[near.h] or 0) > clock or (gave[near.h] or 0) > clock then
        tail = nil
        return
    end
    if clock - (wishes[near.h] ~= nil and wishes[near.h].at or -10) > 2 then -- what does their route allow?
        by_key[key_of(near.h)] = near.h
        ask_plugin(near.h, near, "keep", 1.0, true)
    end
    local wish = wish_of(near.h)
    local front = in_my_lane(me, cars, 12 + me.v * 2)[1]
    if wish < me.v + set.tail_diff / 3.6 or (front ~= nil and front.v < me.v + 2) or not (ordinary(near.drv) or calm_cop(near.drv, me.ped, near.h)) or fighting(near.drv, me.ped) then
        tail = nil
        return
    end
    if tail == nil then
        local cop = police(near.drv, near.h)
        if not cop and not act.tail or cop and not act.cop_tail then
            return
        end
        tail = { h = near.h, drv = near.drv, stage = 0, at = clock + (cop and 0.5 or set.tail_wait), cop = cop }
        return
    end
    if clock < tail.at then
        return
    end
    tail.stage = tail.stage + 1
    log(string.format("behind: %.0f m, %.0f m/s, wants %.0f, you %.0f: step %d", near_d, near.v, wish, me.v, tail.stage) .. (tail.cop and ", police" or ""))
    if tail.cop then -- lights, siren and horn: get out of the way
        blink_start(near.h)
        siren(near.h, tail.stage == 1 and WARBLE or { 2.2 })
        horn(near.h, tail.stage == 1 and 300 or 800)
        tail.at = clock + 3.5
        if tail.stage >= 4 then
            tired[near.h] = clock + 30
            tail = nil
        end
        return
    end
    if tail.stage <= 2 then
        blink_start(near.h)
        tail.at = clock + (tail.stage == 1 and 2.0 or 3.0)
    elseif tail.stage == 3 then
        blink_start(near.h)
        if act.tail_horn then
            horn(near.h, 350)
        end
        tail.at = clock + 3.5
    elseif tail.stage == 4 then
        if act.tail_horn then
            horn(near.h, 1100)
        end
        if act.tail_talk then
            call("VEHICLE::ROLL_DOWN_WINDOW", "h,i32->", near.h, 0)
            shut[near.h] = clock + 8
            driver_says(near.drv, me, "behind")
        end
        tail.at = clock + 6
    else
        if act.tail_horn then
            horn(near.h, 700)
        else
            blink_start(near.h)
        end
        tired[near.h] = clock + 40
        tail = nil
    end
end

---------------------------------------------------------------------------
-- Drivers among themselves: one who wants to go faster than the car ahead flashes or honks at it, and that one makes room.
---------------------------------------------------------------------------

local function each_other(me, cars)
    if clock < next_pair then
        return
    end
    local seen = {}
    for _, a in ipairs(cars) do
        if a.h ~= me.h and a.drv ~= nil and a.fx ~= nil and a.v > 7 and yielding[a.h] == nil and (tired[a.h] or 0) < clock then
            local ahead, ahead_d
            for _, b in ipairs(cars) do
                if b.h ~= a.h and b.fx ~= nil and (b.x - a.x) ^ 2 + (b.y - a.y) ^ 2 < 1600 and b.fx * a.fx + b.fy * a.fy > 0.85 then
                    local r, d = lane_err(b, a)
                    if d > 4 and d < 8 + a.v * 1.2 and math.abs(r) < 1.7 and math.abs(b.z - a.z) < 3 and (ahead == nil or d < ahead_d) then
                        ahead, ahead_d = b, d
                    end
                end
            end
            local b = ahead
            if b ~= nil and b.h ~= me.h and b.drv ~= nil and b.v > 5 and yielding[b.h] == nil then
                local p = pairs_seen[a.h]
                if p == nil or p.of ~= b.h then
                    p = { of = b.h, at = clock }
                end
                seen[a.h] = p
                if clock - (wishes[a.h] ~= nil and wishes[a.h].at or -10) > 4 then
                    by_key[key_of(a.h)] = a.h
                    ask_plugin(a.h, a, "keep", 1.0, true)
                elseif clock > p.at + 2.5 and wishes[a.h].v > b.v + 2.5 and ordinary(a.drv) and may_ask(b, me) then
                    local loud = math.random() < 0.35
                    log(string.format("among them: %.0f m/s, wants %.0f, behind one at %.0f: %s", a.v, wishes[a.h].v, b.v, loud and "honks" or "flashes"))
                    blink_start(a.h)
                    if loud then
                        horn(a.h, 250 + math.random(0, 350))
                    end
                    tired[a.h] = clock + 45
                    next_pair = clock + (8 + math.random() * 14) * (set.often == 1 and 2.5 or set.often == 3 and 0.4 or 1)
                    if yielded[b.h] == nil then
                        local y = start_car(b, "look")
                        y.boss, y.till = a.h, clock + 8
                    end
                    break
                end
            end
        end
    end
    pairs_seen = seen
end

---------------------------------------------------------------------------
-- People step back
---------------------------------------------------------------------------

local function talking(ped)
    for _, k in ipairs(talks) do
        if k.ped == ped then
            return true
        end
    end
    return false
end

local function step_back(me, peds)
    for _, p in ipairs(peds) do
        if not p.riding and not talking(p.h) and stepping[p.h] == nil then
            local a, r = rel(p, me)
            if a > 2 and a < PED_MAX and math.abs(r) < PED_EDGE and math.abs(p.z - me.z) < 3 then
                local side = r >= 0 and 1 or -1
                local inward = 0.0
                local vx, vy = call("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", p.h, -1)
                if vx ~= nil then
                    inward = -(vx * me.fy - vy * me.fx) * side
                end
                local in_way = math.abs(r) < PED_LANE or inward > 0.5
                if in_way and on_road(p.x, p.y, p.z) and ordinary(p.h) and not fighting(p.h, me.ped) then
                    local out = PED_SIDE - math.abs(r)
                    local x, y = p.x + me.fy * out * side, p.y - me.fx * out * side
                    call("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", p.h, x, y, p.z, 2.0, string.rep("\0", 16), false, 0, 0.0)
                    stepping[p.h] = clock + STEP_FOR
                    log(string.format("person %.0f m ahead steps back", a))
                end
            end
        end
    end
end

---------------------------------------------------------------------------
-- Answers
---------------------------------------------------------------------------

-- The game's name for a kind of line: one-at-a-time, without the last mixing.
local function context(name)
    local h = 0
    for i = 1, #name do
        h = (h + string.byte(name, i)) % 4294967296
        h = (h + h * 1024) % 4294967296
        h = bit32.bxor(h, math.floor(h / 64))
    end
    return h
end

local function say(ped, name)
    local req = buffer.create(96)
    buffer.writeu32(req, 16, context(name))
    buffer.writeu32(req, 28, 0x3CA9FB81)
    return call("AUDIO::PLAY_PED_AMBIENT_SPEECH_NATIVE", "h,sbuf->b", ped, req) == true
end

-- 1: an expensive car in good shape, -1: a cheap or wrecked one, 0: in between.
local function car_rank(veh)
    local class = call("VEHICLE::GET_VEHICLE_CLASS", "h->u32", veh) or -1
    local dirt = call("VEHICLE::GET_VEHICLE_DIRT_LEVEL", "h->f32", veh) or 0
    local body = call("VEHICLE::GET_VEHICLE_BODY_HEALTH", "h->f32", veh) or 1
    if not said["class" .. class] then
        said["class" .. class] = true
        log(string.format("your car: class %d, dirt %.2f, body %.2f", class, dirt, body))
    end
    if body < 0.5 or POOR[class] then
        return -1
    end
    if RICH[class] and dirt < 0.8 then
        return 1
    end
    return 0
end

local function pick(weights)
    local sum = 0
    for _, w in ipairs(weights) do
        sum = sum + w[2]
    end
    local at = math.random() * sum
    for _, w in ipairs(weights) do
        at = at - w[2]
        if at < 0 then
            return w[1]
        end
    end
    return weights[1][1]
end

local function choose(t, me, f)
    local her = call("PED::IS_PED_MALE", "h->b", t.h) == false
    local opposite = (call("PED::IS_PED_MALE", "h->b", me.ped) == true) == her
    local rank = car_rank(me.h)
    if f.answers >= 1 and not t.riding and math.random() < set.fight / 100 then
        return "fight"
    end
    if f.answers >= 2 then
        return pick({ { "annoyed", 70 }, { "snub", 30 } })
    end
    local good = rank == 1 and 1.8 or rank == -1 and 0.4 or 1.0
    return pick({
        { "rich", rank == 1 and 25 or 0 },
        { "flirt", (opposite and 30 or 4) * good },
        { "like", 14 * good },
        { "snub", (her and 26 or 16) / good },
        { "what", 16 },
        { "annoyed", f.answers == 0 and 6 or 22 },
        { "traffic", t.riding and 25 or 6 },
    })
end

local function answer(t, me, f)
    local mood = choose(t, me, f)
    local sex = call("PED::IS_PED_MALE", "h->b", me.ped) == false and "female" or "male"
    local names = {}
    for _, n in ipairs(LINES[mood]) do
        names[#names + 1] = (n:gsub("%%", sex))
    end
    -- Not the same line kind first every time.
    if #names > 2 and math.random() < 0.5 then
        names[1], names[2] = names[2], names[1]
    end
    f.answers = f.answers + 1
    f.n, f.next_at = 0, REACT_NEXT
    f.ready = clock + REACT_GAP
    talks[#talks + 1] = { ped = t.h, me = me.ped, riding = t.riding, mood = mood, names = names, i = 0, at = clock + 0.5 }
    if not t.riding then
        stepping[t.h] = nil
        call("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32,f32,f32,f32->", t.h, me.ped, 4000, 0.0, 1.0, 0.0)
    end
    log("answer: " .. mood .. (t.riding and " (driver)" or ""))
end

local function finish(k)
    if k.riding or not valid(k.ped) or not ordinary(k.ped) then
        return
    end
    if k.mood == "fight" then
        call("TASK::TASK_COMBAT_PED", "h,h,u32,i32,i32,i32->", k.ped, k.me, 0, 16, 0, 0)
    else
        call("TASK::TASK_WANDER_STANDARD", "h,f32,i32->", k.ped, 10.0, 0)
    end
end

local function talk_tick()
    for i = #talks, 1, -1 do
        local k = talks[i]
        if clock >= k.at then
            local gone = not valid(k.ped) or call("PED::IS_PED_DEAD_OR_DYING", "h,b->b", k.ped, true) ~= false
            if gone then
                table.remove(talks, i)
            elseif k.ending then
                table.remove(talks, i)
                finish(k)
            elseif k.i > 0 and call("AUDIO::IS_ANY_SPEECH_PLAYING", "h->b", k.ped) == true then
                log("says " .. k.names[k.i])
                k.ending = true
                k.at = clock + ((k.mood == "annoyed" or k.mood == "fight") and 1.2 or 3.5)
            elseif k.i >= #k.names then
                log("no line for " .. k.mood)
                k.ending = true
            else
                k.i = k.i + 1
                say(k.ped, k.names[k.i])
                k.at = clock + VOICE_WAIT
            end
        end
    end
end

-- Who the flash is meant for: the one closest to our line of sight.
local function count_flash(me, cars, peds)
    local best, best_d
    local function look(h, o, riding)
        local a, r = rel(o, me)
        if a > 2 and a < TARGET_MAX and math.abs(r) < 2.5 + a * 0.25 and math.abs(o.z - me.z) < 4 then
            local d = math.abs(r) * 2 + a * 0.4
            if (best_d == nil or d < best_d) and ordinary(h) and not fighting(h, me.ped) then
                best, best_d = { h = h, riding = riding }, d
            end
        end
    end
    for _, p in ipairs(peds) do
        if not p.riding then
            look(p.h, p, false)
        end
    end
    for _, c in ipairs(cars) do
        if c.h ~= me.h and c.drv ~= nil then
            if (gave[c.h] or 0) < clock then -- who makes room has nothing to complain about
                look(c.drv, c, true)
            end
        end
    end
    if best == nil then
        return
    end
    local f = flashed[best.h]
    if f == nil then
        f = { n = 0, answers = 0, next_at = set.react, ready = 0 }
        flashed[best.h] = f
    end
    f.n, f.last = f.n + 1, clock
    if f.n >= f.next_at and clock >= f.ready and #talks < 2 and not talking(best.h) then
        answer(best, me, f)
    end
end

---------------------------------------------------------------------------

local function my_car()
    local ped = call("PLAYER::PLAYER_PED_ID", "->h")
    if not valid(ped) then
        return nil
    end
    local veh = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
    if not valid(veh) or driver_of(veh) ~= ped then
        return nil
    end
    local x, y, z = coords(veh)
    local fx, fy, fz = forward(veh)
    if x == nil or fx == nil then
        return nil
    end
    local v = call("ENTITY::GET_ENTITY_SPEED", "h->f32", veh) or 0.0
    -- Your direction over the last half second, and how the road bends under you (1 / radius, positive to the right).
    local t = my_way
    if t.h ~= veh or clock - t.at > 1 then
        t = { h = veh, at = clock, dx = fx, dy = fy, bend = 0 }
        my_way = t
    elseif clock > t.at then
        local took = clock - t.at
        local k = 1 - math.exp(-took / 0.4)
        local ox, oy = t.dx, t.dy
        local nx, ny = ox + (fx - ox) * k, oy + (fy - oy) * k
        local n = math.max(math.sqrt(nx * nx + ny * ny), 0.01)
        t.dx, t.dy, t.at = nx / n, ny / n, clock
        local rate = (t.dx * oy - t.dy * ox) / took -- radians a second to the right
        t.bend = t.bend + (clamp(rate / math.max(v, 5), -0.012, 0.012) - t.bend) * k
    end
    return { h = veh, ped = ped, x = x, y = y, z = z, fx = fx, fy = fy, fz = fz, v = v, dx = t.dx, dy = t.dy, bend = t.bend }
end

local function read_car(h)
    local x, y, z = coords(h)
    if x == nil then
        return nil
    end
    local fx, fy, fz = forward(h)
    return { h = h, x = x, y = y, z = z, fx = fx, fy = fy, fz = fz, drv = driver_of(h), v = call("ENTITY::GET_ENTITY_SPEED", "h->f32", h) or 0.0 }
end

local function look_around(me, no_people)
    local cars, peds = {}, {}
    for _, h in ipairs(nearby("PED::GET_PED_NEARBY_VEHICLES", "h,buf->", me.ped)) do
        cars[#cars + 1] = read_car(h)
    end
    if no_people then
        return cars, peds
    end
    for _, h in ipairs(nearby("PED::GET_PED_NEARBY_PEDS", "h,buf,i32->", me.ped, -1)) do
        local x, y, z = coords(h)
        if x ~= nil and h ~= me.ped then
            peds[#peds + 1] = { h = h, x = x, y = y, z = z, riding = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false) == true }
        end
    end
    return cars, peds
end

-- The game's list ends about 60 m away. The plugin reads the farther cars from the game's own table of vehicles.
-- VEHICLE::GET_CLOSEST_VEHICLE must not be used for this: it faults on far, half-loaded cars while it holds the game's
-- lock, and the game then freezes.
local far = { at = -10, asked = -10, cars = {}, rest = {} }
local far_said = false

local function ask_far(me)
    if not slow and clock - far.asked >= 0.5 then
        far.asked = clock
        vise.events.emit("nosee_flash:scan", string.format("%.1f %.1f %.1f %d", me.x, me.y, me.z, next(yielding) ~= nil and 1 or 0))
    end
end

vise.events.on("nosee_flash:scan_info", function(v)
    if type(v) ~= "table" or type(v.c) ~= "string" or type(v.o) ~= "string" then
        return
    end
    local cars, rest = {}, {}
    for a, b, c, d, x, y in v.c:gmatch("(%d+) (%d+) (%d+) (%d+) (%S+) (%S+);") do
        cars[#cars + 1] = { h = string.pack("<I4I4I4I4", tonumber(a), tonumber(b), tonumber(c), tonumber(d)), x = tonumber(x), y = tonumber(y) }
    end
    for i, x, y, z in v.o:gmatch("(%d+) (%S+) (%S+) (%S+);") do
        local o = { x = tonumber(x), y = tonumber(y), z = tonumber(z), at = clock, v = 0 }
        local old = far.rest[i]
        if old ~= nil and clock > old.at then -- no handle for these: how they move shows in where they were
            local dx, dy = o.x - old.x, o.y - old.y
            local n = math.sqrt(dx * dx + dy * dy)
            if n / (clock - old.at) > 2 and n < 40 then
                o.v, o.fx, o.fy = n / (clock - old.at), dx / n, dy / n
            end
        end
        rest[i] = o
    end
    far.cars, far.rest, far.at = cars, rest, clock
    if not far_said and #cars > 0 then
        far_said = true
        log("far cars: " .. #cars .. " found")
    end
end)

local function look_far(me, cars, reach)
    if clock - far.at > 1.0 then
        return
    end
    local seen = {}
    for _, c in ipairs(cars) do
        seen[c.h] = true
    end
    for _, f in ipairs(far.cars) do
        local h, dx, dy = f.h, f.x - me.x, f.y - me.y
        local ahead = dx * me.dx + dy * me.dy
        -- only the cars that can be on your road ahead are worth asking the game about
        if not seen[h] and ahead > 30 and math.abs(dx * me.dy - dy * me.dx) < 8 + ahead * 0.5 and valid(h) then
            local c = read_car(h)
            if c ~= nil and (c.x - me.x) ^ 2 + (c.y - me.y) ^ 2 < reach * reach then
                seen[h] = true
                cars[#cars + 1] = c
            end
        end
    end
end

-- The traffic around the cars that make way, where the game's list does not reach.
local function look_beside(me, cars, byh, todo)
    if clock - far.at > 1.0 then
        return
    end
    local function close_to(x, y)
        for _, veh in ipairs(todo) do
            local c = byh[veh]
            if c ~= nil and c.fx ~= nil and (c.x - x) ^ 2 + (c.y - y) ^ 2 < 75 * 75 then
                return c
            end
        end
    end
    for _, f in ipairs(far.cars) do
        local h = f.h
        if byh[h] == nil and close_to(f.x, f.y) ~= nil and valid(h) then
            local c = read_car(h)
            if c ~= nil and close_to(c.x, c.y) ~= nil then
                byh[h] = c
                cars[#cars + 1] = c
            end
        end
    end
    for i, o in pairs(far.rest) do
        local c = close_to(o.x, o.y)
        if c ~= nil then -- a car seen only once counts as standing
            local fx, fy, gone = o.fx or c.fx, o.fy or c.fy, o.v * (clock - o.at)
            cars[#cars + 1] = { h = "slot" .. i, x = o.x + fx * gone, y = o.y + fy * gone, z = o.z, fx = fx, fy = fy, v = o.v }
        end
    end
end

-- While you drive: who sees you coming, and who is stuck behind you.
local function scan_tick(dt)
    scan_wait = scan_wait - dt
    if scan_wait > 0 then
        return
    end
    scan_wait = 0.25
    local me = enabled and my_car() or nil
    if me == nil or me.v < 4 or call("ANIMSCENE::_IS_CUTSCENE_PLAYING", "->b") == true then
        tail = nil
        return
    end
    if me.v > 11 or next(yielding) ~= nil then
        ask_far(me)
    end
    local cars = look_around(me, true)
    if act.tail or act.cop_tail then
        tail_tick(me, cars)
    end
    scan_n = scan_n + 1
    if act.each and scan_n % 4 == 1 then
        each_other(me, cars)
    end
    if act.auto and scan_n % 2 == 0 and me.v >= set.auto_speed / 3.6 then
        look_far(me, cars, set.reach)
        notice(me, cars)
    end
end

local function yield_tick(dt)
    if next(yielding) == nil then
        return
    end
    local todo = {}
    for veh in pairs(yielding) do
        todo[#todo + 1] = veh
    end
    yield_wait = yield_wait - dt
    if yield_wait <= 0 then
        yield_wait = YIELD_EVERY
        local me = my_car()
        local cars, peds = {}, {}
        local byh = {}
        if me ~= nil then
            cars, peds = look_around(me)
        end
        for _, c in ipairs(cars) do
            byh[c.h] = c
        end
        if me ~= nil and byh[me.h] == nil then -- our own car counts for the others too
            cars[#cars + 1] = read_car(me.h)
            byh[me.h] = cars[#cars]
        end
        if me ~= nil and byh[me.h] ~= nil then
            byh[me.h].dx, byh[me.h].dy = me.dx, me.dy
        end
        for _, veh in ipairs(todo) do -- farther away than the game's list reaches
            if byh[veh] == nil and valid(veh) then
                byh[veh] = read_car(veh)
                cars[#cars + 1] = byh[veh]
            end
        end
        if me ~= nil then
            look_beside(me, cars, byh, todo)
        end
        for _, veh in ipairs(todo) do
            local y = yielding[veh]
            local c = byh[veh]
            if c == nil or c.fx == nil then
                finish_car(veh, y, "gone")
            else
                y.x, y.y = c.x, c.y
                if c.drv ~= y.drv or not (ordinary(y.drv) or me ~= nil and calm_cop(y.drv, me.ped, veh)) then
                    y.v = c.v
                    if y.moved then
                        ask_plugin(veh, y, "own", 1.0, false) -- the route's own speeds again
                    end
                    finish_car(veh, y, "the driver is busy (" .. (c.drv == nil and "no driver" or c.drv ~= y.drv and "another driver"
                        or call("PED::IS_PED_FLEEING", "h->b", y.drv) == true and "flees" or "dead, police or mission") .. ")")
                else
                    if me == nil and y.state ~= "move" then
                        leave(y, "you got out")
                    end
                    y.you = me ~= nil and me.h or nil
                    yield_step(c, y, cars, peds, y.boss == nil and me or byh[y.boss]) -- another driver may be the one to make room for
                end
            end
        end
    end
    for _, veh in ipairs(todo) do
        local y = yielding[veh]
        if y ~= nil then
            line_tick(veh, y, dt)
        end
    end
end

-- The phone. VISE tells whether it is out; on ViceHook plugins\nosee_flash_to_pass.asi asks. When neither can, the game
-- is asked whether the player is busy with it.
local told_phone = { open = false, left = 0 } -- left: ticks it still counts, it is said again every second
vise.events.on("nosee_flash:phone", function(e)
    if type(e) == "table" then
        told_phone.open, told_phone.left = e.open == true, 600
    end
end)
local function phone_out(ped)
    if told_phone.left > 0 then
        return told_phone.open
    end
    local g = vise.gameui
    local p = type(g) == "table" and g.phone or nil
    if type(p) == "table" and type(p.is_open) == "function" then
        local ok, open, why = pcall(p.is_open)
        if ok and type(open) == "boolean" and why == nil then -- a loader without it says why
            return open
        end
    end
    return call("PED::IS_PED_RUNNING_MOBILE_PHONE_TASK", "h,b->b", ped, false) == true
end

-- A mod shop, a showroom, a garage: the car stands still inside a building, or a camera of the shop looks at it. That
-- camera also shows how the car rolls in and out.
local function in_shop(me)
    local room = call("INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", me.ped)
    local inside, still = type(room) == "number" and room ~= 0 and room ~= -1, me.v <= 0.5
    if inside and still then
        return true
    end
    return (inside or still) and call("CAMERA::IS_GAMEPLAY_CAM_RENDERING", "->b") == false and call("CAMERA::IS_CINEMATIC_CAM_RENDERING", "->b") == false
end

local function flash()
    if call("ANIMSCENE::_IS_CUTSCENE_PLAYING", "->b") == true then
        return
    end
    local me = my_car()
    if me == nil then
        return
    end
    local why = phone_out(me.ped) and "the phone is out" or in_shop(me) and "in a shop or garage" or nil
    if why ~= nil then
        if not said[why] then
            said[why] = true
            log("no flash: " .. why)
        end
        return
    end
    blink_start(me.h, YOURS)
    if act.click then
        click()
    end
    local cars, peds = look_around(me)
    if not said.first then
        said.first = true
        log(string.format("first flash: %d cars and %d people around", #cars, #peds))
    end
    local listed = #cars
    look_far(me, cars, clamp(me.v * REACH_TIME, REACH_MIN, set.reach))
    if #cars > listed then
        log(string.format("%d more cars found farther ahead", #cars - listed))
    end
    if act.way then
        make_way(me, cars)
    end
    if act.step then
        step_back(me, peds)
    end
    if act.talk then
        count_flash(me, cars, peds)
    end
    if act.reply then
        reply(me, cars)
    end
end

local function upkeep()
    for ped, at in pairs(stepping) do
        if clock >= at then
            stepping[ped] = nil
            if valid(ped) and ordinary(ped) then
                call("TASK::TASK_WANDER_STANDARD", "h,f32,i32->", ped, 10.0, 0)
            end
        end
    end
    for ped, f in pairs(flashed) do
        if clock - f.last > FORGET then
            flashed[ped] = nil
        end
    end
    for ped, t in pairs(tempers) do
        if clock - t.at > 120 then
            tempers[ped] = nil
        end
    end
    for veh, at in pairs(shut) do
        if clock >= at then
            shut[veh] = nil
            if valid(veh) then
                call("VEHICLE::ROLL_UP_WINDOW", "h,i32->", veh, 0)
            end
        end
    end
    for veh, at in pairs(noticed) do
        if clock - at > 45 then
            noticed[veh] = nil
        end
    end
    for veh, p in pairs(peaks) do
        if clock - p.at > 30 then
            peaks[veh] = nil
        end
    end
    for veh, w in pairs(wishes) do
        if clock - w.at > 30 then
            wishes[veh] = nil
            if yielding[veh] == nil then
                by_key[key_of(veh)] = nil
            end
        end
    end
    for veh, at in pairs(hushed) do
        if clock - at > 25 and yielding[veh] == nil then
            hushed[veh] = nil
            if valid(veh) then
                call("AUDIO::SET_HORN_ENABLED", "h,b->", veh, true)
            end
        end
    end
    for veh, at in pairs(replied) do
        if clock - at > 60 then
            replied[veh] = nil
        end
    end
    for veh, at in pairs(gave) do
        if clock > at then
            gave[veh] = nil
        end
    end
    for veh, at in pairs(tired) do
        if clock > at then
            tired[veh] = nil
        end
    end
    for veh, at in pairs(yielded) do
        if clock - at > 60 then
            yielded[veh] = nil
        end
    end
end

local PAGE, VERSION = "flash_to_pass", "6.10"

local function send_pages()
    local function items_of(part)
        local items = {}
        for _, d in ipairs(SETTINGS) do
            if d.page == part then
                items[#items + 1] = { id = d.id, type = d.type, value = set[d.id], min = d.min, max = d.max, step = d.step, unit = d.unit,
                    options = d.options, label = d.label, help = d.help, needs = d.needs, off = d.min == 0 }
            end
        end
        return items
    end
    local top = items_of(nil)
    for i, p in ipairs(PARTS) do
        top[#top + 1] = { id = PAGE .. "." .. p.id, type = "page", label = p.title, help = p.help }
        vise.events.emit("nosee:page", { id = PAGE .. "." .. p.id, parent = PAGE, order = 10 + i / 10, title = p.title, help = p.help, items = items_of(p.id) })
    end
    top[#top + 1] = { id = "reset", type = "action", confirm = true, label = { en = "Reset to defaults", tr = "Varsayılana dön" },
        help = { en = "Every setting of this mod, the key too.", tr = "Bu modun bütün ayarları, tuş da dahil." } }
    vise.events.emit("nosee:page", { id = PAGE, version = VERSION, order = 10, title = { en = "Flash to Pass", tr = "Selektör" },
        help = { en = "Cars ahead make way for you.", tr = "Önündeki araçlar yol verir." }, items = top })
end

vise.events.on("nosee:hello", send_pages)
vise.events.on("nosee:open", function(on)
    menu_open = on == true
end)
vise.events.on("nosee:set", function(v)
    if type(v) ~= "table" or type(v.page) ~= "string" or v.page ~= PAGE and string.sub(v.page, 1, #PAGE + 1) ~= PAGE .. "." then
        return
    end
    local known_item = v.item == "reset"
    for _, d in ipairs(SETTINGS) do
        if v.item == "reset" then
            set[d.id] = d.value
        elseif d.id == v.item and fits(d, v.value) then
            set[d.id], known_item = v.value, true
        end
    end
    if not known_item then
        return
    end
    apply_settings()
    tempers = {} -- what drivers are like is rolled anew
    tail = nil
    keep_settings()
    if v.item == "reset" then
        log("settings: defaults")
        send_pages()
    end
end)

vise.on_tick(function(dt)
    local began = vise.perf.now_ms()
    clock = clock + dt
    pad_frame = pad_frame + 1
    own.left = own.left - 1
    told_phone.left = told_phone.left - 1
    blink_tick(dt)
    siren_tick(dt)
    reply_tick()
    talk_tick()
    yield_tick(dt)
    scan_tick(dt)
    upkeep()
    local down = false
    if enabled then
        down = key_down(set.key)
        -- The controller waits two frames: the button may be one half of a pair that opens the menu.
        local now = pad_down(set.pad)
        if now and not pad_was then
            pad_wait = 3
        end
        pad_was = now
        if pad_wait > 0 then
            pad_wait = pad_wait - 1
            down = down or pad_wait == 0
        end
    end
    if down and not was_down and not menu_open and clock >= next_press then
        next_press = clock + PRESS_GAP
        flash()
    end
    was_down = down
    count_cost(vise.perf.now_ms() - began)
end)

send_pages()
log("ready, " .. VERSION .. ", key " .. set.key .. ", controller " .. set.pad)

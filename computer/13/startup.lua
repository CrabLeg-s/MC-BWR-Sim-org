-- CONDENSER MONITOR --


-- for future OS implementation
_G.selected = "graphs"

-- Peripheral setup
mon1 = peripheral.wrap("top")
mon2 = peripheral.wrap("right")
mon3 = peripheral.wrap("monitor_2")
speaker0 = peripheral.wrap("speaker_8")
speaker1 = peripheral.wrap("speaker_9")
alarmspeaker = peripheral.wrap("speaker_10")

speaker0.playSound("custom:smallalarm1", 1, 2)
speaker1.playSound("custom:smallalarm1", 1, 1)

mon3.setBackgroundColor(colours.black)
mon3.setTextScale(0.5)
mon1.setBackgroundColor(colors.black)
mon1.setTextScale(0.5)
mon2.setBackgroundColor(colors.black)
mon2.setTextScale(0.5)

mon1.clear()
mon2.clear()
mon3.clear()

pc_term = term.redirect(mon1)

os.loadAPI("comm_manager.lua")
os.loadAPI("sound_manager.lua")

cp_1 = true
cp_2 = true
condenser_pressure = 0
steam_inflow = 0
sjae_outflow = 0
hotwell_level = 0
hotwell_temp = 0
car_outflow = 0
vacuum_breaker = 0

mon3.setPaletteColor(colours.brown, 0x3D1C1C)
mon3.setPaletteColor(colours.green, 0x3D3D1C)
mon3.setPaletteColor(colours.lightBlue, 0x1C1C3D)

mon1.setPaletteColor(colours.brown, 0x3D1C1C) --7seg off
mon1.setPaletteColor(colours.blue, 0x0A6B0A) -- mode selector light
mon1.setPaletteColor(colours.green, 0x021702) 
mon1.setPaletteColor(colours.orange, 0x2E2927)
mon1.setPaletteColor(colours.lightBlue, 0x78452A)
mon1.setPaletteColor(colours.grey, 0x262626)



alarms = {
    sjae = {
        condition = function()
            return sjae_outflow <= 0
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "custom:smallalarm1",
        pitch = 1.3,
        speaker = speaker1,
        delay = 0.3
    },

    low_vacuum = {
        condition = function()
            return math.floor(condenser_pressure) > 8000
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "custom:smallalarm5",
        pitch = 1,
        delay = 0.4
    },

    no_vacuum = {
        condition = function()
            return math.floor(condenser_pressure) > 12000
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "custom:smallalarm9",
        pitch = 1,
        delay = 1
    },
    
    car_use = {
        condition = function()
            return math.floor(car_outflow) > 0
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "",
        pitch = 0,
        delay = 1
    },

    vacuum_breaker = {
        condition = function()
            return math.floor(vacuum_breaker) > 0
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "custom:smallalarm6",
        pitch = 1,
        delay = 2
    },

    cp_trip = {
        condition = function()
            return cp_1 == "false" or cp_2 == "false"
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "custom:smallalarm8",
        pitch = 0.8,
        delay = 0.2
    },

    cp1_trip = {
        condition = function()
            return cp_1 == "false"
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "",
        pitch = 0,
        delay = 1
    },

    cp2_trip = {
        condition = function()
            return cp_2 == "false"
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "",
        pitch = 0,
        delay = 1
    }
}

-- 7 SEGMENT DISPLAY CODE

local sevenSeg = {}

local digits = {
    ["-"] = {"   ", "\x88\x8c\x84", "   "},
    ["0"] = {"\x9c\x8c\x94", "\x91 \x91", "\x8d\x8c\x85"},
    ["1"] = {"  \x94", "  \x91", "  \x85"},
    ["2"] = {"\x88\x8c\x94", "\x98\x8c\x81", "\x8d\x8c "},
    ["3"] = {"\x88\x8c\x94", "\x88\x8c\x91", "\x88\x8c\x85"},
    ["4"] = {"\x94 \x94", "\x89\x8c\x91", "  \x85"},
    ["5"] = {"\x9c\x8c ", "\x89\x8c\x90", "\x88\x8c\x85"},
    ["6"] = {"\x9c\x8c ", "\x99\x8c\x90", "\x8d\x8c\x85"},
    ["7"] = {"\x88\x8c\x94", "  \x91", "  \x85"},
    ["8"] = {"\x9c\x8c\x94", "\x99\x8c\x91", "\x8d\x8c\x85"},
    ["9"] = {"\x9c\x8c\x94", "\x89\x8c\x91", "\x88\x8c\x85"},
    ["i"] = {"\x94  ", "\x91  ", "\x85  "},
    ["n"] = {"   ", "\x98\x8c\x90", "\x85 \x85"},
    ["f"] = {"\x9c\x8c\x84", "\x99\x8c ", "\x85  "},
    ["."] = {"   ", "   ", " \x85 "}
}

function sevenSeg(num, length, startX, startY)
    local numStr = string.sub(tostring(num), 1, length)
    local fullDigits = {}

    for i = 1, #numStr do
        table.insert(fullDigits, { char = numStr:sub(i, i), color = colours.red })
    end

    for i = 1, (length - #numStr) do
        table.insert(fullDigits, { char = "8", color = colours.brown })
    end

    for row = 1, 3 do
        term.setCursorPos(startX, startY + row - 1)
        for _, digit in ipairs(fullDigits) do
            local rep = digits[digit.char]
            if rep and rep[row] then
                term.setTextColor(digit.color)
                term.write(rep[row])
            else
                term.write("   ")
            end
        end
    end
    term.setTextColor(colours.white)
end

function removeDecimal(num)
    -- Convert the number to a string
    local s = tostring(num)
    
    -- Split the number into its integer and fractional parts
    local intPart, fracPart = string.match(s, "^(%-?%d+)%.?(%d*)$")
    fracPart = fracPart or ""
    intPart = intPart or ""
    local combined = intPart .. fracPart
    
    -- Determine where to place the decimal point in the combined number.
    local decimalPosition = #intPart
    
    local newNumber = tonumber(combined)
    return newNumber, decimalPosition
end

-- 7 SEGMENT DISPLAY CODE
-- Should probably make this a library or something

function printDiagram() -- condenser graphic
    term.redirect(mon1)
    term.setTextColor(colours.lightGrey)
    term.setCursorPos(2, 10)
    term.write("--+")
    term.setCursorPos(2, 11)
    term.write("--+")
    for i = 0, 6 do
        term.setCursorPos(4, i + 3)
        term.write("|")
    end
    term.setCursorPos(4, 2)
    term.write("\x07---------\x07 \x07--------\x07--\x0B--\x1A CAR")

    term.setCursorPos(14, 3)
    term.write("| |")
    term.setCursorPos(25, 3)
    term.write("|")
    term.setCursorPos(25, 4)
    term.write("\x07-+")
    term.setCursorPos(24, 5)
    term.write("\x07-\x1A\x08\x11-\x07")
    term.setCursorPos(30, 6)
    term.write("|")
    paintutils.drawBox(30, 7, 30, 8, colours.lightGrey)
    term.setCursorPos(30, 9)
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.lightGrey)
    term.write("|")
    term.setCursorPos(27, 10)
    term.write("+--\x07")
    term.setCursorPos(24, 11)
    term.write("\x07-\x1A\x08\x11-\x1A SJAE")


    paintutils.drawFilledBox(7, 4, 22, 8, colours.lightGrey)
    term.setTextColor(colours.grey)
    term.setCursorPos(8, 4)
    term.write("\x07-------------\x10")
    term.setCursorPos(8, 5)
    term.write("|")
    term.setCursorPos(8, 6)
    term.write("\x07-------------\x11")
    term.setCursorPos(10, 5)
    term.write("CONDENSER")
    
    term.setCursorPos(11, 8)
    term.write("HOTWELL")
    term.setTextColor(colours.black)
    term.setCursorPos(7, 7)
    term.write("\x8C\x8C\x8C\x8C\x8C\x8C\x8C\x8C\x8C\x8C\x8C\x8C\x8C\x8C\x8C\x8C")
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.lightGrey)
    term.write("\x1B\xB7\xB7\xB7\xB7\xB7\xB7")
    term.setCursorPos(23, 8)
    term.write("---\x0B--\x1A")
    term.setBackgroundColor(colours.lightGrey)
    term.setTextColor(colours.grey)
    term.write("-")
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.lightGrey)
    term.write("---\x1A")
end

function printAnnunciators() -- Prints and updates the annunciators on the top monitor
    term.redirect(mon3)
    local annunciatorLevels = {
        {colours.red, colours.brown}, -- level 1
        {colours.yellow, colours.green}, -- level 2
        {colours.blue, colours.lightBlue} -- level 3
    }

    local function annunciator(x, y, name, state, level) -- level = 1, red, warning - 2, yellow, minor caution - 3, blue
        if state then -- set color
            mon3.setBackgroundColor(annunciatorLevels[level][1])
        else
            mon3.setBackgroundColor(annunciatorLevels[level][2])
        end
        mon3.setTextColor(colours.white)

        local nameLength = math.floor(string.len(name))

        -- write the name (1st line)
        mon3.setCursorPos(x, y)
        mon3.write("                    ")
        mon3.setCursorPos(x + 10 - (nameLength/2), y)
        mon3.write(name)

        -- switch color and write the bottom border part (2nd line)
        mon3.setTextColor(mon3.getBackgroundColor())
        mon3.setBackgroundColor(colours.black)
        mon3.setCursorPos(x, y+1)
        mon3.write("\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F")
    end

    -- annunciators:

    annunciator(10, 2,  "LOW VACUUM", alarms.low_vacuum.output, 1)
    annunciator(31, 2,  "NO VACUUM", alarms.no_vacuum.output, 1)
    annunciator(52, 2,  "VACUUM BREAKER", alarms.vacuum_breaker.output, 1)

    annunciator(10, 4,  "CP 1 TRIP", alarms.cp1_trip.output, 1)
    annunciator(31, 4,  "CP 2 TRIP", alarms.cp2_trip.output, 1)
    annunciator(52, 4,  "", false, 3)

    annunciator(10, 6,  "HOTWELL LEVEL LOW", false, 1)
    annunciator(31, 6,  "NO SJAE", alarms.sjae.output, 1)
    annunciator(52, 6,  "", false, 3)

    annunciator(10, 8,  "HOTWELL LEVEL HIGH", false, 1)
    annunciator(31, 8,  "CAR IN USE", alarms.car_use.output, 2)
    annunciator(52, 8,  "", false, 1)

    annunciator(10, 10,  "", false, 1)
    annunciator(31, 10,  "", false, 1)
    annunciator(52, 10,  "", false, 1)
end


function annunciatorHandler()
    local flash_state = false
    local slow_flash_state = false
    local clock = 0
    local prev_active_states = {}

    while true do
        clock = clock + 1
        if clock == 4 then
            clock = 0
        end
        flash_state = clock == 1 or clock == 3
        slow_flash_state = clock == 2 or clock == 1

        local any_changed = false

        for name, alarm in pairs(alarms) do
            local condition = alarm.condition()


            -- Alarm appears
            if condition then
                alarm.active = true
                alarm.cleared = false
            end

            -- Acknowledge button
            if rs.getInput("left") then
                if alarm.active or alarm.cleared then
                    alarm.acknowledged = true
                end
            end

            -- Alarm condition disappears
            if not condition and alarm.active then
                alarm.active = false
                alarm.cleared = true
            end

            -- Fully reset after acknowledgement of returned alarm
            if alarm.cleared and alarm.acknowledged then
                alarm.cleared = false
                alarm.acknowledged = false
            end


            -- output logic
            if alarm.active then
                if alarm.acknowledged then
                    alarm.output = true
                else
                    alarm.output = flash_state
                end

            elseif alarm.cleared then
                -- condition cleared but not acknowledged
                alarm.output = slow_flash_state
            else
                alarm.output = false
            end


            -- detect changes
            if prev_active_states[name] ~= alarm.output then
                any_changed = true
            end
            prev_active_states[name] = alarm.output
        end

        if any_changed then
            alarmspeaker.playSound("minecraft:block.lever.click", 0.3, 2)
        end

        printAnnunciators()
        sleep(0.5)
    end
end

local alarm_time = {}

function alarmSoundHandler()
    while true do
        for name, alarm in pairs(alarms) do
            if alarm.active and alarm.acknowledged == false then
                -- initialize counter if needed
                alarm_time[name] = (alarm_time[name] or 0) + 0.1

                if alarm_time[name] >= alarm.delay then
                    -- play sound
                    -- play sound: alarm.sound
                    sound_manager.playSound(alarm.sound, alarm.pitch)
                    -- reset counter
                    alarm_time[name] = 0
                end
            else
                -- reset counter when alarm clears
                alarm_time[name] = 0
            end
        end

        sleep(0.1)
    end
end

function Box(x, y, w, h, colour, bgcolour)
    if bgcolour then
        paintutils.drawFilledBox(x + 1, y, x + w - 2, y + h - 2, bgcolour)
    end

    bgcolour = bgcolour or colours.black

    term.setBackgroundColor(colour)
    term.setTextColor(colours.black)

    --sides
    for i = 0, h - 3 do
        term.setCursorPos(x, y + i)
        term.write("\x95")
    end
    term.setBackgroundColor(colours.black)
    term.setTextColor(colour)
    for i = 0, h - 3 do
        term.setCursorPos(x + w - 1, y + i)
        term.write("\x95")
    end

    --top/bottom
    term.setCursorPos(x, y-1)
    term.setBackgroundColor(colour)
    term.setTextColor(colours.black)
    term.write("\x9F")
    for i = 1, w - 2 do
        term.write("\x8F")
    end
    term.setBackgroundColor(colours.black)
    term.setTextColor(colour)
    term.write("\x90")
    term.setCursorPos(x, y+h-2)
    term.write("\x82")
    for i = 1, w - 2 do
        term.write("\x83")
    end
    term.write("\x81")
    term.setBackgroundColor(bgcolour)
end

function thickBox(x, y, w, h, colour, bgcolour)
    if bgcolour then
        paintutils.drawFilledBox(x + 1, y, x + w - 2, y + h - 2, bgcolour)
    end

    bgcolour = bgcolour or colours.black

    term.setBackgroundColor(colour)
    term.setTextColor(colours.black)

    --sides
    for i = 0, h - 3 do
        term.setCursorPos(x, y + i)
        term.write(" ")
    end
    for i = 0, h - 3 do
        term.setCursorPos(x + w - 1, y + i)
        term.write(" ")
    end

    --top/bottom
    term.setCursorPos(x, y-1)
    term.setBackgroundColor(colour)
    term.setTextColor(colours.black)
    for i = 1, w do
        term.write("\x83")
    end
    term.setBackgroundColor(colours.black)
    term.setTextColor(colour)
    term.setCursorPos(x, y+h-2)
    for i = 1, w do
        term.write("\x8F")
    end
    term.setBackgroundColor(bgcolour)
end

function horizontalGauge(x, y, value, target, half_width, scale)
    local step = scale / 4  -- sub-character granularity (4 sub-steps per char)
    local range = half_width * scale  -- total value range shown on one side

    -- Draw background and center marker
    term.setCursorPos(x - half_width, y)
    term.setTextColor(colours.red)
    term.setBackgroundColor(colours.brown)
    term.write(string.rep(" ", half_width) .. "|" .. string.rep(" ", half_width))

    local delta = value - target  -- positive = right of target, negative = left

    for i = 0, half_width - 1 do
        local offset
        if delta >= 0 then
            offset = delta - (i * scale)
            term.setCursorPos(x + i + 1, y)
            if offset >= step and offset < step * 2 then
                term.write("\x84")
            elseif offset >= step * 2 and offset < step * 3 then
                term.write("\x07")
            elseif offset >= step * 3 and offset < scale then
                term.write("\x88")
            elseif delta >= range then  -- out of range, show arrow at edge
                if i == half_width - 1 then
                    term.write("\x10")
                end
            elseif offset >= scale and offset < scale + step then
                term.write("\x88\x84")  -- spills into next segment
            end
        else
            offset = (-delta) - (i * scale)
            term.setCursorPos(x - i - 1, y)
            if offset >= step and offset < step * 2 then
                term.write("\x88")
            elseif offset >= step * 2 and offset < step * 3 then
                term.write("\x07")
            elseif offset >= step * 3 and offset < scale then
                term.write("\x84")
            elseif (-delta) >= range then  -- out of range, show arrow at edge
                if i == half_width - 1 then
                    term.write("\x11")
                end
            elseif offset >= scale and offset < scale + step then
                term.setCursorPos(x - i - 2, y)
                term.write("\x88\x84")
            end
        end
    end

    term.setBackgroundColor(colours.black)
end

local pressure_history = {}


function printDisplays()
    term.redirect(mon1)

    -- PRESSURE
    term.setTextColor(colours.white)
    term.setBackgroundColor(colours.grey)
    term.setCursorPos(39, 3)
    term.write("     PRESSURE    ")
    term.setBackgroundColor(colours.black)
    sevenSeg(condenser_pressure / 1000, 5, 41, 4)
    thickBox(38, 3, 19, 6, colours.orange)

    thickBox(38, 9, 19, 3, colours.orange)

    local pressure_roc = 0
    local roc_interval = 5  -- measure rate of change over this many timesteps

    table.insert(pressure_history, (condenser_pressure))
    if #pressure_history > roc_interval then
        table.remove(pressure_history, 1)
        pressure_roc = (condenser_pressure) - pressure_history[1]
    end

    horizontalGauge(47, 9, pressure_roc*10, 0, 8, 3)


    -- HOTWELL
    thickBox(58, 12, 19, 6, colours.orange, colours.lightGrey)
    term.setCursorPos(59, 12)
    term.setBackgroundColor(colours.lightBlue)
    term.setTextColor(colours.black)
    term.write(" \xF8TTK")
    term.write("  CIRCWATER ")

    term.setBackgroundColor(colours.lightGrey)
    term.setCursorPos(60, 13)
    term.write("T_IN  \x1A")

    term.setCursorPos(60, 14)
    term.write("T_OUT \x1A")

    term.setCursorPos(60, 15)
    term.write("TTD   \x1A")



    -- SJAE TRAIN DETAIL
    thickBox(38, 18, 19, 7, colours.orange, colours.lightGrey)
    term.setCursorPos(39, 18)
    term.setBackgroundColor(colours.lightBlue)
    term.setTextColor(colours.black)
    term.write(" \xF8TTK")
    term.write("  INTERCOND ")

    term.setBackgroundColor(colours.lightGrey)
    term.setCursorPos(40, 19)
    term.write("IFLOW \x1A")

    term.setCursorPos(40, 20)
    term.write("OFLOW \x1A")

    term.setCursorPos(40, 21)
    term.write("PRS   \x1A")

    term.setCursorPos(42, 22)
    term.write("\xAB TRAIN A \xBB")

    -- CW PUMPS
    thickBox(58, 18, 19, 7, colours.orange, colours.lightGrey)
    term.setCursorPos(59, 18)
    term.setBackgroundColor(colours.lightBlue)
    term.setTextColor(colours.black)
    term.write(" \xF8TTK")
    term.write("   CW PUMPS ")

    term.setBackgroundColor(colours.lightGrey)
    term.setCursorPos(60, 19)
    term.write("CWP-1  |")
    term.setCursorPos(59, 20)
    term.write("_TRIP___|________")

    term.setCursorPos(60, 21)
    term.write("CWP-2  |")
    term.setCursorPos(60, 22)
    term.write("TRIP   |")

    term.setCursorPos(70, 19)
    term.write("CWP-3")
    term.setCursorPos(70, 20)
    term.write("START")

    term.setCursorPos(70, 21)
    term.write("CWP-4")
    term.setCursorPos(70, 22)
    term.write("START")



    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.white)
end


function printLoop() -- Main print/update loop
    while true do
        term.redirect(mon1)
        printDiagram()
        printDisplays()
        sleep(0.5)
    end
end

function interactLoop() -- Button interactions

    local function buttonPress()
        speaker0.playSound("custom:smallalarm1", 0.5, 2)
        speaker1.playSound("minecraft:block.lever.click", 0.5, 1.5)
    end

    while true do
        local event, side, x, y = os.pullEvent("monitor_touch")
        if side == "top" then 
            --buttonPress()
        end
    end
end

function graphing()
    term.redirect(pc_term)
    shell.run("term_graphs.lua")
end

function controls()
    term.redirect(mon2)
    shell.run("controls.lua")
end

-- SEND OUTPUT VALUES TO COMM SERVER
local modem = peripheral.wrap("back") or error("No modem attached", 0)
modem.open(2)

local CHANNEL = 10

local function sendValues()
    local fields = {
        { "",  },
    }

    local parts = {}
    for i, field in ipairs(fields) do
        local value = field[2]
        if value == nil then
            value = 0
        end
        parts[i] = field[1] .. ":" .. tostring(value)
    end

    modem.transmit(CHANNEL, 1, table.concat(parts, ";"))
end

function updateValues()
    while true do
        sendValues()

        sleep(0.08)
    end
end

-- RECEIVE VALUES FROM COMM SERVER
function readUpdates()
    while true do
        local state = {}
        local _, _, channel, _, message = os.pullEvent("modem_message")


        if channel == 2 then
            for pair in string.gmatch(message, "[^;]+") do
                local key, value = string.match(pair, "([^:]+):([^:]+)")
                if key and value then
                    state[key] = tonumber(value) or value
                end
            end
            condenser_pressure = state.condenser_pressure
            steam_inflow = state.crossover_pipe_outflow -- CHANGE THIS
            sjae_outflow = state.sjae_mass_flow
            car_outflow = state.car_mass_flow
            cp_1 = state.input_cp_1
            cp_2 = state.input_cp_2
            vacuum_breaker = state.input_vacuum_breaker
        end
    end
end

function main()
    while true do
        parallel.waitForAny(printLoop, interactLoop, readUpdates, annunciatorHandler, alarmSoundHandler)
    end
end

parallel.waitForAll(main, graphing, controls)

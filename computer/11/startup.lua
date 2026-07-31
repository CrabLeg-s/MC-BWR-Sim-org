-- TURBINE MONITOR --

-- for future OS implementation
_G.selected = "graphs"

-- Peripheral setup
mon1 = peripheral.wrap("top")
mon2 = peripheral.wrap("right")
mon3 = peripheral.wrap("monitor_1")
speaker0 = peripheral.wrap("speaker_5")
speaker1 = peripheral.wrap("speaker_6")
alarmspeaker = peripheral.wrap("speaker_7")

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

-- APIs

os.loadAPI("comm_manager.lua")
os.loadAPI("displays_lib.lua")
os.loadAPI("sound_manager.lua")

generator_power = 0
rpm = 0
trip = "false"
synchronized = false
sync_command = false
trip = "false"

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
    trip = {
        condition = function()
            if trip == "false" then
                return false
            else
                return true
            end
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "custom:smallalarm10",
        pitch = 1,
        delay = 0.6
    },
    rev_power = {
        condition = function()
            local gen_load = generator_power or 0
            return gen_load < 0
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "custom:smallalarm11",
        pitch = 1,
        delay = 0.6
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

function printDiagram() -- turbine graphic

    term.setCursorPos(2, 2)
    term.setTextColor(colours.lightGrey)
    term.write("--\x10\x11--\x07--\x07")
    term.setCursorPos(8, 3)
    term.write("|  |")
    term.setCursorPos(8,4)
    term.write("\x1F  \x1F  \x07-------\x07------------\x07")
    term.setCursorPos(22, 5)
    term.write("|")
    term.setCursorPos(22, 6)
    term.write("|")
    term.setCursorPos(22, 7)
    term.write("+")
    term.setCursorPos(35, 5)
    term.write("|")
    term.setCursorPos(35, 6)
    term.write("|")
    term.setCursorPos(35, 7)
    term.write("+")
    term.setCursorPos(8, 5)
    term.write("\x1E  \x1E  |")
    term.setCursorPos(8, 6)
    term.write("|  |")
    term.setBackgroundColor(colours.lightGrey)
    term.setTextColor(colours.black)
    term.write("\x8F\x83 ")
    term.setTextColor(colours.lightGrey)
    term.setBackgroundColor(colours.black)
    term.setCursorPos(8, 7)
    term.write("|  ")
    term.setTextColor(colours.grey)
    term.setBackgroundColor(colours.lightGrey)
    term.write(" HP ")
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.lightGrey)
    term.setCursorPos(8, 8)
    term.write("|  ")
    term.write(" \x83\x8F")
    term.setTextColor(colours.grey)
    term.setBackgroundColor(colours.lightGrey)
    term.write(" ")
    

    function LPright(x, y)
        term.setBackgroundColor(colours.lightGrey)
        term.setTextColor(colours.black)
        term.setCursorPos(x, y+1)
        term.write("\x8F\x83   ")
        term.setCursorPos(x+3, y)
        term.write("\x8F\x83")
        term.setCursorPos(x, y+2)
        term.write("     ")
        term.setCursorPos(x-1, y+3)
        term.setBackgroundColor(colours.black)
        term.setTextColor(colours.lightGrey)
        term.write(" \x83\x8F")
        term.setBackgroundColor(colours.lightGrey)
        term.setTextColor(colours.black)
        term.write("   ")
        term.setCursorPos(x+3, y+4)
        term.setBackgroundColor(colours.black)
        term.setTextColor(colours.lightGrey)
        term.write("\x83\x8F")
    end

    function LPleft(x, y)
        term.setBackgroundColor(colours.lightGrey)
        term.setTextColor(colours.black)
        term.setCursorPos(x, y+1)
        term.write("   \x83\x8F")
        term.setCursorPos(x, y)
        term.write("\x83\x8F")
        term.setCursorPos(x, y+2)
        term.write("     ")
        term.setCursorPos(x, y+3)
        term.setBackgroundColor(colours.lightGrey)
        term.setTextColor(colours.black)
        term.write("   ")
        term.setBackgroundColor(colours.black)
        term.setTextColor(colours.lightGrey)
        term.write("\x8F\x83 ")
        term.setCursorPos(x, y+4)
        term.setBackgroundColor(colours.black)
        term.setTextColor(colours.lightGrey)
        term.write("\x8F\x83 ")
    end

    LPright(23, 5)
    LPleft(17, 5)
    LPright(36, 5)
    LPleft(30, 5)
    term.setBackgroundColor(colours.lightGrey)
    term.setTextColor(colours.grey)
    term.setCursorPos(18, 7)
    term.write("LP1")
    term.setCursorPos(24, 7)
    term.write("LP2")
    term.setCursorPos(31, 7)
    term.write("LP3")
    term.setCursorPos(37, 7)
    term.write("LP4")
    term.setBackgroundColor(colours.lightGrey)
    term.setTextColor(colours.black)
    term.setCursorPos(44, 6)
    term.write("\x8F\x8F\x8F\x8F\x8F")
    term.setCursorPos(44, 7)
    term.setTextColor(colours.grey)
    term.write(" GEN ")
    term.setCursorPos(44, 8)
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.lightGrey)
    term.write("\x83\x83\x83\x83\x83")
    term.setCursorPos(41, 7)
    term.write("-\x07-")
    term.setCursorPos(17, 10)
    term.write("+---------+--+---------+-------\x1A")
    term.setCursorPos(8, 9)
    term.write("|")
    term.setCursorPos(8, 10)
    term.write("|")
    term.setCursorPos(8, 11)
    term.write("\x07------------------------------------\x1A")
end

function printAnnunciators() -- Prints and updates the annunciators on the top monitor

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

    annunciator(10, 2,  "A1", false, 1)
    annunciator(31, 2,  "...", false, 1)
    annunciator(52, 2,  "", false, 1)

    annunciator(10, 4,  "TURBINE TRIP", alarms.trip.output, 1)
    annunciator(31, 4,  "REVERSE POWER", alarms.rev_power.output, 1)
    annunciator(52, 4,  "", false, 1)

    annunciator(10, 6,  "", false, 1)
    annunciator(31, 6,  "", false, 1)
    annunciator(52, 6,  "", false, 3)

    annunciator(10, 8,  "", false, 1)
    annunciator(31, 8,  "", false, 1)
    annunciator(52, 8,  "", false, 3)

    annunciator(10,10,  "", false, 1)
    annunciator(31,10,  "", false, 1)
    annunciator(52,10,  "", false, 3)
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





function printDisplays()
    --GEN LOAD
    term.setTextColor(colours.white)
    term.setBackgroundColor(colours.grey)
    term.setCursorPos(53, 3)
    term.write("     GEN LOAD [MW]     ")
    term.setBackgroundColor(colours.black)
    local gen_load = generator_power or 0
    sevenSeg(gen_load, 7, 55, 4)
    displays_lib.thickBox(52, 3, 25, 6, colours.orange)

    --RPM
    term.setTextColor(colours.white)
    term.setBackgroundColor(colours.grey)
    term.setCursorPos(53, 9)
    term.write("          RPM          ")
    term.setBackgroundColor(colours.black)
    sevenSeg(rpm, 7, 55, 10)
    displays_lib.thickBox(52, 9, 25, 6, colours.orange)

    --synchroscope border
    displays_lib.thickBox(52, 15, 9, 7, colours.orange)


end

vibration = 0
function calculateVibration()
    local amplitude_1 = 141
    local amplitude_2 = 100
    local critical_speed_1 = 1900
    local critical_speed_2 = 5000
    local width1 = 320
    local width2 = 1000

    local peak1 = amplitude_1 / (((1+(rpm-critical_speed_1))/width1)^2)
    local peak2 = amplitude_2 / (((1+(rpm-critical_speed_2))/width2)^2)
    vibration = peak1 + peak2 - 7.7 -- set rpm = 0 to 0 vibration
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

function pump_switch(x, y, name, status, flashoff)
    local trip
    local start
    if not flashoff then
        trip = status and colours.brown or colours.red
        start = status and colours.cyan or colours.green
    else
        trip = flash_state and colours.brown or colours.red
        start = colours.green
    end

    -- write pump name
    term.setCursorPos(x, y)
    term.setTextColor(colours.white)
    term.setBackgroundColor(colours.grey)
    term.write(name)

    --border after name
    term.setTextColor(colours.grey)
    term.setBackgroundColor(colours.black)
    term.write("\x95")

    --TRIP button
    term.setCursorPos(x, y + 1)
    term.setBackgroundColor(trip)
    term.setTextColor(colours.black)
    term.write("\x83\x83")
    term.setCursorPos(x, y + 2)
    term.setBackgroundColor(colours.black)
    term.setTextColor(trip)
    term.write("\x8F\x8F")

    --START button
    term.setCursorPos(x + 2, y + 1)
    term.setBackgroundColor(start)
    term.setTextColor(colours.black)
    term.write("\x97\x83")
    term.setBackgroundColor(colours.black)
    term.setTextColor(start)
    term.write("\x94")
    term.setCursorPos(x + 2, y + 2)
    term.write("\x8A\x8F\x85")
end

synchrodT = 0.08
led = 0
dPhase = 0

function synchroscope()
    local x = 56
    local y = 16
    while true do
        term.redirect(mon1)

        if synchronized then
            led = 0
        else
            frequency_turbine = rpm/60
            frequency_grid = 50
            dPhase = dPhase + 2*math.pi*(frequency_turbine - frequency_grid)*synchrodT
            dPhase = dPhase % (2*math.pi)  -- keep in [0, 2π)
        
            -- map [-1,1] -> [0,17]
            led = math.floor((dPhase / (2*math.pi)) * 18)
        end

        -- helper
        local function draw(i, cx, cy, ch, mode)
            local selected = (i == led)
    
            if mode == "fg" then
                term.setBackgroundColor(colours.black)
                term.setTextColor(selected and colours.red or colours.brown)
            else
                term.setBackgroundColor(selected and colours.red or colours.brown)
                term.setTextColor(colours.black)
            end
    
            term.setCursorPos(cx, cy)
            term.write(ch)
        end
    
        --green led at the top
        local selected = (0 == led)
        term.setBackgroundColor(colours.black)
        term.setTextColor(selected and colours.blue or colours.green)
        term.setCursorPos(x, y)
        term.write("\x05")
        --i, x, y, character, fg/bg
        draw(1,  x+1,  y,     "\x07", "fg") -- 2
        draw(2,  x+2,  y,     "\x90", "fg") -- 3
        draw(3,  x+2,  y+1,   "\x82", "fg") -- 4
        draw(4,  x+3,  y+1,   "\x90", "fg") -- 5
        draw(5, x+3,   y+2,   "\x81", "fg") -- 6
        draw(6,  x+2,  y+2,   "\x9F", "bg") -- 7
        draw(7, x+2,   y+3,   "\x81", "fg") -- 8
        draw(8, x+1,   y+3,   "\x07", "fg") -- 9
        draw(9, x,     y+3,   "\x16", "fg") -- 10
        draw(10, x-1,  y+3,   "\x07", "fg") -- 11
        draw(11, x-2,  y+3,   "\x82", "fg") -- 12
        draw(12,  x-2, y+2,   "\x90", "fg") -- 13
        draw(13, x-3,  y+2,   "\x82", "fg") -- 14
        draw(14, x-3,  y+1,   "\x9F", "bg") -- 15
        draw(15,  x-2, y+1,   "\x81", "fg") -- 16
        draw(16,  x-2, y,     "\x9F", "bg") -- 17
        draw(17,  x-1, y,     "\x07", "fg") -- 18

        term.redirect(mon2)
        pump_switch(3, 8, "SYNC", synchronized)

        local function syncButton()
            local event, side, x, y = os.pullEvent("monitor_touch")
            if side == "right" then 
    
                local function buttonPress()
                    speaker0.playSound("custom:smallalarm1", 0.5, 2)
                    speaker1.playSound("minecraft:block.lever.click", 0.5, 1.5)
                end
    
                local function checkTouched(pos1, pos2, pos3, pos4, x, y)
                    if x >= pos1 and x <= pos3 and y >= pos2 and y <= pos4 then 
                        buttonPress()
                        return true
                    else
                        return false
                    end
                end
    
                if checkTouched(5, 9, 7, 10, x, y) then
                    sync_command = true
                elseif checkTouched(3, 9, 4, 10, x, y) then
                    synchronized = false
                end
            end

            if sync_command then
                sync_command = false
                synchronized = (led == 0) and rpm > 2980 and rpm < 3020
            end
        end

        local function sleepfunc()
            sleep(0.08)
        end

        parallel.waitForAny(sleepfunc, syncButton)
    end
end

vertical_pos = 1
function printLoop() -- Main print/update loop
    while true do
        term.redirect(mon1)
        printDiagram()
        printAnnunciators()
        horizontalGauge(56, 15, rpm, 3000, 3, 16)
        calculateVibration()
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
    end
end

function graphing()
    term.redirect(pc_term)
    shell.run("term_graphs.lua")
end

-- SEND OUTPUT VALUES TO COMM SERVER
local modem = peripheral.wrap("back") or error("No modem attached", 0)
modem.open(2)

local CHANNEL = 10

local function sendValues()
    local fields = {
        { "input_synchronized", synchronized },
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
        if trip == "false" then 
        else
            synchronized = false 
        end

        if sync_override == "true" then
            synchronized = false
        end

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
            rpm = state.rpm or 0
            generator_power = state.generator_power or 0
            trip = state.input_turbine_trip
        end
    end
end


function controls()
    term.redirect(mon2)
    shell.run("controls.lua")
end

function main()
    while true do
        parallel.waitForAny(printLoop, interactLoop, readUpdates, updateValues, synchroscope, annunciatorHandler, alarmSoundHandler)
    end
end

parallel.waitForAll(main, graphing, controls)

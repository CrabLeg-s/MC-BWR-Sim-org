-- FEEDWATER SYSTEM MONITOR --


-- for future OS implementation
_G.selected = "graphs"

-- Peripheral setup
mon1 = peripheral.wrap("top")
mon2 = peripheral.wrap("right")
mon3 = peripheral.wrap("monitor_3")
speaker0 = peripheral.wrap("speaker_12")
speaker1 = peripheral.wrap("speaker_13")
alarmspeaker = peripheral.wrap("speaker_14")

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
os.loadAPI("displays_lib.lua")
os.loadAPI("sound_manager.lua")

mon3.setPaletteColor(colours.brown, 0x3D1C1C)
mon3.setPaletteColor(colours.green, 0x3D3D1C)
mon3.setPaletteColor(colours.lightBlue, 0x1C1C3D)

mon1.setPaletteColor(colours.brown, 0x3D1C1C) --7seg off
mon1.setPaletteColor(colours.blue, 0x0A6B0A) -- mode selector light
mon1.setPaletteColor(colours.green, 0x021702) 
mon1.setPaletteColor(colours.orange, 0x2E2927)
mon1.setPaletteColor(colours.lightBlue, 0x78452A)
mon1.setPaletteColor(colours.grey, 0x262626)

fwp_1_trip = false
fwp_2_trip = false
condenser_pressure = 0
hp_supply_pressure = 0
lp_supply_pressure = 0

fwp_1_rpm = 0
fwp_2_rpm = 0
fwp_1_flow = 0
fwp_2_flow = 0

cbp_1_rpm = 0
cbp_2_rpm = 0
cbp_1_discharge = 0
cbp_2_discharge = 0
cbp_1_flow = 0
cbp_2_flow = 0

alarms = {
    fwp_trip = {
        condition = function()
            return fwp_1_trip == true or fwp_2_trip == true
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "custom:smallalarm15",
        pitch = 1.22,
        speaker = speaker1,
        delay = 1
    },
    fwp_1_trip = {
        condition = function()
            return fwp_1_trip == true
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "",
        pitch = 1.22,
        speaker = speaker1,
        delay = 1
    },
    fwp_2_trip = {
        condition = function()
            return fwp_2_trip == true
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "",
        pitch = 1.22,
        speaker = speaker1,
        delay = 1
    },
    high_backpressure = {
        condition = function()
            return condenser_pressure > 8000
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "custom:smallalarm14",
        pitch = 1.26,
        speaker = speaker1,
        delay = 1.6
    },
    supply_pressure = {
        condition = function()
            return hp_supply_pressure < 1000 or lp_supply_pressure < 1000
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "custom:smallalarm13",
        pitch = 1,
        speaker = speaker1,
        delay = 0.8
    },
    low_hp_pressure = {
        condition = function()
            return hp_supply_pressure < 1000
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "",
        pitch = 1.22,
        speaker = speaker1,
        delay = 1
    },
    low_lp_pressure = {
        condition = function()
            return lp_supply_pressure < 1000
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "",
        pitch = 1,
        speaker = speaker1,
        delay = 0.8
    },
    low_fwp_suction = {
        condition = function()
            return cbp_1_discharge < 2000
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "custom:smallalarm14",
        pitch = 1.26,
        speaker = speaker1,
        delay = 1.6
    },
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
    for i = 0, 7 do
        term.setCursorPos(5, i + 3)
        term.write("|")
    end
    term.setCursorPos(2, 11)
    term.write("-\x0B-\x07")
    
    term.setCursorPos(5, 2)
    term.write("\x07---------+  \x07--\x07-----------------\x07")

    local function preheater(x, y, name, arrow)
        term.setBackgroundColor(colours.lightGrey)
        term.setTextColor(colours.grey)
        term.setCursorPos(x, y)
        term.write("          ")
        term.setCursorPos(x+1, y)
        term.write(name)
        term.setBackgroundColor(colours.black)
        term.setTextColor(colours.lightGrey)
        if arrow then
            term.setCursorPos(x+8, y+1)
            term.write("\x19")
        end
    end

    for i = 0, 4 do
        preheater(7, 3 + i*2, "No."..i+1, i < 4 and true) -- print 5 LP Htrs
    end

    term.setCursorPos(17, 11)
    term.write("-\x07---\x07  LP/HP STEAM")

    --fwp
    term.setBackgroundColor(colours.lightGrey)
    term.setTextColor(colours.black)
    term.setCursorPos(21, 4)
    term.write(" \x83\x8B")
    term.setTextColor(colours.grey)
    term.setCursorPos(21, 5)
    term.write("FWP")
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.lightGrey)
    term.write("--")
    term.setCursorPos(21, 6)
    term.write("\x8B\x8F\x87")

    --fwp turbine
    term.setCursorPos(27, 4)
    term.setBackgroundColor(colours.lightGrey)
    term.setTextColor(colours.black)
    term.write("\x8F\x83 ")
    term.setTextColor(colours.lightGrey)
    term.setBackgroundColor(colours.black)
    term.setCursorPos(26, 5)
    term.setTextColor(colours.grey)
    term.setBackgroundColor(colours.lightGrey)
    term.write("    ")
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.lightGrey)
    term.setCursorPos(27, 6)
    term.write("\x83\x8F")
    term.setTextColor(colours.grey)
    term.setBackgroundColor(colours.lightGrey)
    term.write(" ")
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.lightGrey)
    
    term.setCursorPos(18, 3)
    term.write("|")
    term.setCursorPos(18, 4)
    term.write("|")
    term.setCursorPos(18, 5)
    term.write("\x1F")
    term.setCursorPos(18, 6)
    term.write("\x1E")

    for i = 1, 4 do
        term.setCursorPos(18, 6 + i)
        term.write("|   |")
    end

    term.setCursorPos(26, 6)
    term.write("|")
    term.setCursorPos(26, 7)
    term.write("\x1F")
    term.setCursorPos(26, 8)
    term.write("\x1E")
    term.setCursorPos(26, 9)
    term.write("| TO CONDENSER")
    term.setCursorPos(26, 10)
    term.write("\x18")
    term.setCursorPos(29, 7)
    term.write("|")
    term.setCursorPos(29, 8)
    term.write("\x19")

    term.setCursorPos(21, 3)
    term.write("|                 \x19")
    preheater(31, 4, "HP Htr.", true)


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
    annunciator(10, 2,  "FWP 1 TRIP", alarms.fwp_1_trip.output, 1)
    annunciator(31, 2,  "FWP 2 TRIP", alarms.fwp_2_trip.output, 1)
    annunciator(52, 2,  "LP SUPPLY P LO", alarms.low_lp_pressure.output, 2)
    annunciator(73, 2,  "LOW FWP SUCTION", alarms.low_fwp_suction.output, 1)

    annunciator(10, 4,  "B1", false, 1)
    annunciator(31, 4,  "B2", false, 1)
    annunciator(52, 4,  "HP SUPPLY P LO", alarms.low_hp_pressure.output, 2)
    annunciator(73, 4,  "LOW CBP SUCTION", false, 1)

    annunciator(10, 6,  "C1", false, 1)
    annunciator(31, 6,  "C2", false, 1)
    annunciator(52, 6,  "HIGH BACKPRESSURE", alarms.high_backpressure.output, 1)
    annunciator(73, 6,  "LOW CP SUCTION", false, 1)

    annunciator(10, 8,  "D1", false, 1)
    annunciator(31, 8,  "D2", false, 1)
    annunciator(52, 8,  "D3", false, 1)
    annunciator(73, 8,  "D4", false, 1)

    annunciator(10, 10,  "E1", false, 1)
    annunciator(31, 10,  "E2", false, 1)
    annunciator(52, 10,  "E3", false, 1)
    annunciator(73, 10,  "E4", false, 1)
end


function annunciatorHandler()
    local flash_state = false
    local prev_active_states = {}  -- track previous active state for all alarms

    while true do
        flash_state = not flash_state
        local any_changed = false

        for name, alarm in pairs(alarms) do
            local condition = alarm.condition()

            -- latch active
            if condition then
                alarm.active = true
            end

            -- acknowledge handling
            if rs.getInput("left") and alarm.active then
                alarm.acknowledged = true
            end

            -- reset logic
            if not condition then
                alarm.active = false
                alarm.acknowledged = false
            end

            -- output logic
            if alarm.active then
                if alarm.acknowledged then
                    alarm.output = true
                else
                    alarm.output = flash_state
                end
            else
                alarm.output = false
            end

            -- check if this alarm changed state
            if prev_active_states[name] ~= alarm.output then
                any_changed = true
            end

            -- update previous state
            prev_active_states[name] = alarm.output
        end

        -- play global sound if any alarm changed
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

function printDisplays()
    term.redirect(mon1)

    --RPM
    term.setTextColor(colours.white)
    term.setBackgroundColor(colours.grey)
    term.setCursorPos(45, 3)
    term.write("   RPM FWP 1  ")
    term.setBackgroundColor(colours.black)
    local gen_load = generator_power or 0
    sevenSeg(math.floor(fwp_1_rpm), 4, 46, 4)
    displays_lib.thickBox(44, 3, 16, 6, colours.orange)

    term.setTextColor(colours.white)
    term.setBackgroundColor(colours.grey)
    term.setCursorPos(45, 9)
    term.write("   RPM FWP 2  ")
    term.setBackgroundColor(colours.black)
    sevenSeg(math.floor(fwp_2_rpm), 4, 46, 10)
    displays_lib.thickBox(44, 9, 16, 6, colours.orange)

    --FLOW
    term.setTextColor(colours.white)
    term.setBackgroundColor(colours.grey)
    term.setCursorPos(62, 3)
    term.write("    FLOW FWP 1   ")
    term.setBackgroundColor(colours.black)
    local gen_load = generator_power or 0
    sevenSeg(math.floor(fwp_1_flow), 5, 63, 4)
    displays_lib.thickBox(61, 3, 19, 6, colours.orange)

    term.setTextColor(colours.white)
    term.setBackgroundColor(colours.grey)
    term.setCursorPos(62, 9)
    term.write("    FLOW FWP 2   ")
    term.setBackgroundColor(colours.black)
    sevenSeg(math.floor(fwp_2_flow), 5, 63, 10)
    displays_lib.thickBox(61, 9, 19, 6, colours.orange)


    -- CBP PUMPS
    displays_lib.thickBox(3, 18, 19, 7, colours.orange, colours.lightGrey)
    term.setCursorPos(4, 18)
    term.setBackgroundColor(colours.lightBlue)
    term.setTextColor(colours.black)
    term.write(" \xF8TTK")
    term.write("    CBP - 1 ")

    term.setBackgroundColor(colours.lightGrey)
    term.setCursorPos(5, 19)
    term.write("   RPM: "..math.floor(cbp_1_rpm))
    term.setCursorPos(4, 20)
    term.write("   FLOW: "..math.floor(cbp_1_flow).." kg/s")

    term.setCursorPos(5, 21)
    term.write("DISCH.: "..math.floor(cbp_1_discharge).." kPa")
    term.setCursorPos(5, 22)
    term.write("BYPASS: N/A %")


    displays_lib.thickBox(23, 18, 19, 7, colours.orange, colours.lightGrey)
    term.setCursorPos(24, 18)
    term.setBackgroundColor(colours.lightBlue)
    term.setTextColor(colours.black)
    term.write(" \xF8TTK")
    term.write("    CBP - 2 ")

    term.setBackgroundColor(colours.lightGrey)
    term.setCursorPos(25, 19)
    term.write("   RPM: "..math.floor(cbp_2_rpm))
    term.setCursorPos(24, 20)
    term.write("   FLOW: "..math.floor(cbp_2_flow).." kg/s")

    term.setCursorPos(25, 21)
    term.write("DISCH.: "..math.floor(cbp_2_discharge).." kPa")
    term.setCursorPos(25, 22)
    term.write("BYPASS: N/A %")
    term.setBackgroundColor(colours.black)

    displays_lib.thickBox(3, 14, 19, 4, colours.orange, colours.brown)
    term.setTextColor(colours.black)
    term.setBackgroundColor(colours.lightBlue)
    term.setCursorPos(4, 15)
    term.write(" DISCH")
    term.setCursorPos(4, 14)
    term.write(" RPM  ")
    displays_lib.horizontalGauge(15, 14, cbp_1_rpm, 3000, 5, 500)
    displays_lib.horizontalGauge(15, 15, cbp_1_discharge, 4200, 5, 500)

    displays_lib.thickBox(23, 14, 19, 4, colours.orange, colours.brown)
    term.setTextColor(colours.black)
    term.setBackgroundColor(colours.lightBlue)
    term.setCursorPos(24, 15)
    term.write(" DISCH")
    term.setCursorPos(24, 14)
    term.write(" RPM  ")
    displays_lib.horizontalGauge(35, 14, cbp_2_rpm, 3000, 5, 500)
    displays_lib.horizontalGauge(35, 15, cbp_2_discharge, 4200, 5, 500)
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
            fwp_1_rpm = state.fwp_1_rpm
            fwp_1_flow = state.fwp_1_flow
            cbp_1_rpm = state.cbp_1_rpm
            cbp_1_discharge = state.cbp_1_discharge
            cbp_1_flow = state.cbp_1_flow
            condenser_pressure = state.condenser_pressure
            hp_supply_pressure = state.msl_pressure
            lp_supply_pressure = state.crossover_pipe_pressure
        end
    end
end

function main()
    while true do
        parallel.waitForAny(printLoop, interactLoop, readUpdates, annunciatorHandler, alarmSoundHandler)
    end
end

parallel.waitForAll(main, graphing, controls)

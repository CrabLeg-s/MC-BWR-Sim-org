-- CONDENSER MONITOR --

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

-- comm_manager

os.loadAPI("comm_manager.lua")

condenser_pressure = 0
steam_inflow = 0
condensate_outflow = 0
sjae_outflow = 0
hotwell_level = 0
hotwell_temp = 0
steam_temp = 0
car_outflow = 0
vacuum_breaker = 0

mon3.setPaletteColor(colours.brown, 0x3D1C1C)
mon3.setPaletteColor(colours.green, 0x3D3D1C)
mon3.setPaletteColor(colours.lightBlue, 0x1C1C3D)

mon1.setPaletteColor(colours.brown, 0x3D1C1C) --7seg off
mon1.setPaletteColor(colours.blue, 0x0A6B0A) -- mode selector light
mon1.setPaletteColor(colours.green, 0x021702) 

alarms = {
    sjae = {
        condition = function()
            return math.floor(sjae_outflow) <= 0
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "custom:smallalarm1",
        pitch = 1,
        speaker = speaker1,
        delay = 0.3
    },

    high_vacuum = {
        condition = function()
            return math.floor(condenser_pressure) < 4000
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "custom:smallalarm2",
        pitch = 1,
        speaker = speaker1,
        delay = 0.5
    },

    low_vacuum = {
        condition = function()
            return math.floor(condenser_pressure) > 8000
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "custom:smallalarm2",
        pitch = 1,
        speaker = speaker1,
        delay = 0.5
    },

    no_vacuum = {
        condition = function()
            return math.floor(condenser_pressure) > 16000
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "custom:smallalarm4",
        pitch = 0.8,
        speaker = speaker0,
        delay = 1
    },

    vacuum_breaker = {
        condition = function()
            return math.floor(vacuum_breaker) > 0
        end,
        active = false,
        acknowledged = false,
        output = false,

        sound = "custom:smallalarm1",
        pitch = 1,
        speaker = alarmspeaker,
        delay = 0.3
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

    annunciator(10, 3,  "LOW VACUUM", alarms.low_vacuum.output, 1)
    annunciator(31, 3,  "NO VACUUM", alarms.no_vacuum.output, 1)
    annunciator(52, 3,  "VACUUM BREAKER", alarms.vacuum_breaker.output, 1)

    annunciator(10, 5,  "HIGH VACUUM", alarms.high_vacuum.output, 1)
    annunciator(31, 5,  "NO SJAE", alarms.sjae.output, 1)
    annunciator(52, 5,  "", false, 3)

    annunciator(10, 7,  "HOTWELL LEVEL LOW", false, 1)
    annunciator(31, 7,  "", false, 1)
    annunciator(52, 7,  "", false, 3)

    annunciator(10, 9,  "HOTWELL LEVEL HIGH", false, 1)
    annunciator(31, 9,  "CAR IN USE", math.floor(car_outflow) > 0, 2)
    annunciator(52, 9,  "", false, 3)
end


function annunciatorHandler()
    local flash_state = false

    while true do
        flash_state = not flash_state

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
                    alarm.speaker.playSound(alarm.sound, 1.6, alarm.pitch)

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
    term.redirect(mon1)
    -- PRESSURE
    term.setTextColor(colours.white)
    paintutils.drawBox(60, 2, 77, 6, colours.grey)
    term.setCursorPos(62, 2)
    term.setBackgroundColor(colours.black)
    term.write(" PRESS. [kPa] ")
    sevenSeg(condenser_pressure / 1000, 5, 62, 3)

    -- STEAM FLOW
    term.setTextColor(colours.white)
    paintutils.drawBox(38, 2, 57, 6, colours.grey)
    term.setCursorPos(44, 2)
    term.setBackgroundColor(colours.black)
    term.write(" OUTFLOW ")
    term.setTextColor(colours.black)
    paintutils.drawFilledBox(39, 3, 56, 5, colours.lightGrey)
    term.setCursorPos(40, 3)
    term.write("SJAE: "..math.floor(sjae_outflow).." kg/s")
    term.setCursorPos(40, 4)
    term.write("CAR: "..math.floor(car_outflow).." kg/s")
    term.setCursorPos(40, 5)
    term.write("CEP: "..math.floor(condensate_outflow).." kg/s")

    term.setTextColor(colours.white)
    paintutils.drawBox(38, 8, 57, 11, colours.grey)
    term.setCursorPos(44, 8)
    term.setBackgroundColor(colours.black)
    term.write(" INFLOW ")
    term.setTextColor(colours.black)
    paintutils.drawFilledBox(39, 9, 56, 10, colours.lightGrey)
    term.setCursorPos(40, 9)
    term.write("RATE: "..math.floor(steam_inflow).." kg/s")
    term.setCursorPos(40, 10)
    term.write("TEMP: "..math.floor(steam_temp).." °C")

    term.setTextColor(colours.white)
    paintutils.drawBox(60, 8, 77, 11, colours.grey)
    term.setCursorPos(64, 8)
    term.setBackgroundColor(colours.black)
    term.write(" HOTWELL ")
    term.setTextColor(colours.black)
    paintutils.drawFilledBox(61, 9, 76, 10, colours.lightGrey)
    term.setCursorPos(62, 9)
    term.write("LEVEL: "..math.floor(hotwell_level).." m")
    term.setCursorPos(62, 10)
    term.write("TEMP: "..math.floor(hotwell_temp).." °C")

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

function readUpdates()
    while true do
        steam_temp = comm_manager.getOutput("cnd/steam_temp.txt", 1)
        condenser_pressure = comm_manager.getOutput("cnd/condenser_pressure.txt", 1)
        steam_inflow = comm_manager.getOutput("cnd/steam_inflow_rate.txt", 1)
        condensate_outflow = comm_manager.getOutput("cnd/water_outflow_rate.txt", 1)
        sjae_outflow = comm_manager.getOutput("cnd/sjae_suction_flow.txt", 1)
        car_outflow = comm_manager.getOutput("cnd/car_outflow.txt", 1)
        hotwell_level = comm_manager.getOutput("cnd/hotwell_level.txt", 1)
        hotwell_temp = comm_manager.getOutput("cnd/hotwell_temp.txt", 1)
        vacuum_breaker = comm_manager.getInput("cnd/vacuum_breaker.txt", 1)
        sleep(0.08)
    end
end

function main()
    while true do
        parallel.waitForAny(printLoop, interactLoop, readUpdates, annunciatorHandler, alarmSoundHandler)
    end
end

parallel.waitForAll(main, graphing, controls)

mon2 = peripheral.wrap("right")
flash_state = true


condenser_pressure = 0

-- LOAD THESE FROM DISK

cw_pump_1 = true
cw_pump_2 = false
cw_pump_3 = false
cw_pump_4 = false

cp_1 = true
cp_2 = true

sjae_1 = true
sjae_2 = true
sjae_3 = true
sjae_4 = false

sjae_A = true
sjae_B = true

car_1 = false
car_2 = false

hotwell_makeup = true
hotwell_drain = false

vacuum_breaker = 0

--


speaker0 = peripheral.wrap("speaker_8")
speaker1 = peripheral.wrap("speaker_9")


mon2.setPaletteColor(colours.brown, 0x3D1C1C) --7seg off
mon2.setPaletteColor(colours.cyan, 0x0A6B0A) -- mode selector light
mon2.setPaletteColor(colours.green, 0x021702) -- indicator off
mon2.setPaletteColor(colours.yellow, 0x1C1C3D) 

function pump_switch(x, y, name, status, flashoff)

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

function buttonPress()
    speaker0.playSound("custom:smallalarm1", 0.5, 2)
    speaker1.playSound("minecraft:block.lever.click", 0.5, 1.5)
end

function setpointDraw(xpos, ypos, value, digits)
    digits = digits or 5  -- default to 5 digits (ten-thousands)
    local maxValue = 10 ^ digits - 1

    -- top arrows
    term.setTextColor(colours.lightGrey)
    term.setCursorPos(xpos, ypos)
    term.write(string.rep("\x1E", digits) .. " ")

    -- print value
    term.setCursorPos(xpos, ypos + 1)
    term.setTextColor(colours.red)
    term.setBackgroundColor(colours.brown)
    for i = 1, digits - #tostring(math.floor(value)) do
        term.write("0")
    end
    term.write(tostring(math.floor(value)))

    -- bottom arrows
    term.setTextColor(colours.lightGrey)
    term.setBackgroundColor(colours.black)
    term.setCursorPos(xpos, ypos + 2)
    term.write(string.rep("\x1F", digits) .. " ")
    term.setBackgroundColor(colours.black)
end

function setpointInteract(xpos, ypos, clickx, clicky, value, digits)
    digits = digits or 5  -- default to 5 digits (ten-thousands)
    local maxValue = 10 ^ digits - 1

    local digitValues = {}
    local remaining = math.floor(value)
    for i = digits, 1, -1 do
        local place = 10 ^ (i - 1)
        digitValues[digits - i + 1] = math.floor(remaining / place)
        remaining = remaining % place
    end

    if clicky == ypos or clicky == ypos + 2 then
        local delta = (clicky == ypos) and 1 or -1
        local col = clickx - xpos + 1  -- 1-indexed column
        if col >= 1 and col <= digits then
            buttonPress()
            digitValues[col] = digitValues[col] + delta
        end
    end

    -- Reassemble value from digit array
    local newvalue = 0
    for i = 1, digits do
        local place = 10 ^ (digits - i)
        newvalue = newvalue + digitValues[i] * place
    end

    return math.max(0, math.min(maxValue, newvalue))
end

function CW(xpos, ypos)
    term.setTextColor(colours.grey)
    term.setCursorPos(xpos+1, ypos)
    term.write("COND CIRCWATER PUMPS")

    pump_switch(xpos + 1, ypos + 1, "CWP1", cw_pump_1)
    pump_switch(xpos + 6, ypos + 1, "CWP2", cw_pump_2)
    pump_switch(xpos + 11, ypos + 1, "CWP3", cw_pump_3)
    pump_switch(xpos + 16, ypos + 1, "CWP4", cw_pump_4)
end

function SJAE(xpos, ypos)
    term.setTextColor(colours.grey)
    term.setCursorPos(xpos + 1, ypos)
    term.write("SJAE  STAGE 1 OFFGAS")
    pump_switch(xpos + 1, ypos + 1, "SJE1", sjae_1)
    pump_switch(xpos + 6, ypos + 1, "SJE2", sjae_2)
    pump_switch(xpos + 11, ypos + 1, "SJE3", sjae_3)
    pump_switch(xpos + 16, ypos + 1, "SJE4", sjae_4)
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.grey)
    term.setCursorPos(xpos + 21, ypos + 2)
    term.write("\x1A")
    term.setCursorPos(xpos + 23, ypos)
    term.write("STAGE 2 AB")
    pump_switch(xpos + 23, ypos + 1, "SJEA", sjae_A)
    pump_switch(xpos + 28, ypos + 1, "SJEB", sjae_B)
end

function VACBRK(xpos, ypos)
    term.setTextColor(colours.grey)
    term.setCursorPos(xpos + 1, ypos)
    term.write("VACBRK")

    x = xpos + 1
    y = ypos + 1
    -- write pump name
    term.setCursorPos(x, y)
    term.setTextColor(colours.white)
    term.setBackgroundColor(colours.grey)
    term.write("-    +")
    term.setCursorPos(x + 1, y)
    term.setBackgroundColor(colours.brown)
    term.setTextColor(colours.red)
    if vacuum_breaker == 0 then
        term.write("CLSD")
    else
        for i = 1, 4 - #tostring(math.floor(vacuum_breaker)) do
            term.write("0")
        end
        term.write(tostring(math.floor(vacuum_breaker)))
    end
    
    --buttons
    term.setCursorPos(x, y + 1)
    term.setBackgroundColor(colours.grey)
    term.setTextColor(colours.black)
    term.write("\x83\x83")
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.grey)
    term.write("\x94")
    term.setBackgroundColor(colours.grey)
    term.setTextColor(colours.black)
    term.write("\x97\x83\x83")
    term.setCursorPos(x, y + 2)
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.grey)
    term.write("\x8F\x8F\x85\x8A\x8F\x8F")
end

function CAR(xpos, ypos)
    term.setTextColor(colours.grey)
    term.setCursorPos(xpos + 1, ypos)
    term.write("CAR SYSTEM")
    pump_switch(xpos + 1, ypos + 1, "CAR1", car_1, condenser_pressure < 12000)
    pump_switch(xpos + 6, ypos + 1, "CAR2", car_2, condenser_pressure < 12000)
end

function CP(xpos, ypos)
    term.setTextColor(colours.grey)
    term.setCursorPos(xpos + 1, ypos)
    term.write("COND PUMPS")
    pump_switch(xpos + 1, ypos + 1, "CP-1", cp_1)
    pump_switch(xpos + 6, ypos + 1, "CP-2", cp_2)
end

function HW(xpos, ypos)
    term.setTextColor(colours.grey)
    term.setCursorPos(xpos + 1, ypos)
    term.write("HOTWELL  LEVEL")
    pump_switch(xpos + 1, ypos + 1, "HWMU", hotwell_makeup)
    pump_switch(xpos + 6, ypos + 1, "HWDN", hotwell_drain)
end

function calculateValues()
    count = 0
    if sjae_1 then count = count + 1 end
    if sjae_2 then count = count + 1 end
    if sjae_3 then count = count + 1 end
    if sjae_4 then count = count + 1 end
    comm_manager.sendInput("cnd/sjae.txt", 1, count)

    count = 0
    if car_1 then count = count + 1 end
    if car_2 then count = count + 1 end
    comm_manager.sendInput("cnd/car.txt", 1, count)
end

function main()
    while true do
        term.redirect(mon2)
        local w, h = term.getSize(mon2)
        paintutils.drawBox(1, 1, w, 1, colours.grey)
        term.setCursorPos(w - 3, 1)
        term.setTextColor(colours.lightBlue)
        term.write("TTK")
        term.setTextColor(colours.white)
        term.setCursorPos(2, 1)
        term.write("CONDENSER CONTROL PANEL")
        term.setBackgroundColor(colours.black)

        calculateValues()

        sleep(0.1)
    end
end

function draw()
    CW(2, 3)
    SJAE(2, 7)
    VACBRK(23, 3)
    CAR(42, 3)
    CP(31, 3)
    HW(38, 7)
    setpointDraw(50, 8, "100", 3)
end

function interact() -- Button interactions
    while true do
        term.redirect(mon2)
        draw()
        local event, side, x, y = os.pullEvent("monitor_touch")
        if side == "right" then 

            local function checkTouched(pos1, pos2, pos3, pos4, x, y)
                if x >= pos1 and x <= pos3 and y >= pos2 and y <= pos4 then 
                    buttonPress()
                    return true
                else
                    return false
                end
            end
            term.redirect(mon2)


            if checkTouched(3, 9, 4, 10, x, y) then
                sjae_1 = false
            elseif checkTouched(5, 9, 6, 10, x, y) then
                sjae_1 = true
            elseif checkTouched(8, 9, 9, 10, x, y) then
                sjae_2 = false
            elseif checkTouched(10, 9, 12, 10, x, y) then
                sjae_2 = true
            elseif checkTouched(13, 9, 15, 10, x, y) then
                sjae_3 = false
            elseif checkTouched(15, 9, 17, 10, x, y) then
                sjae_3 = true
            elseif checkTouched(18, 9, 20, 10, x, y) then
                sjae_4 = false
            elseif checkTouched(20, 9, 22, 10, x, y) then
                sjae_4 = true

            elseif checkTouched(25, 9, 26, 10, x, y) then
                sjae_A = false
            elseif checkTouched(27, 9, 29, 10, x, y) then
                sjae_A = true
            elseif checkTouched(30, 9, 31, 10, x, y) then
                sjae_B = false
            elseif checkTouched(32, 9, 33, 10, x, y) then
                sjae_B = true

            elseif checkTouched(3, 5, 4, 6, x, y) then
                cw_pump_1 = false
            elseif checkTouched(5, 5, 7, 6, x, y) then
                cw_pump_1 = true
            elseif checkTouched(8, 5, 9, 6, x, y) then
                cw_pump_2 = false
            elseif checkTouched(10, 5, 12, 6, x, y) then
                cw_pump_2 = true
            elseif checkTouched(13, 5, 14, 6, x, y) then
                cw_pump_3 = false
            elseif checkTouched(15, 5, 17, 6, x, y) then
                cw_pump_3 = true
            elseif checkTouched(18, 5, 19, 6, x, y) then
                cw_pump_4 = false
            elseif checkTouched(20, 5, 22, 6, x, y) then
                cw_pump_4 = true


            elseif checkTouched(24, 5, 26, 6, x, y) then
                vacuum_breaker = math.max(0, vacuum_breaker - 10)
            elseif checkTouched(27, 5, 29, 6, x, y) then
                vacuum_breaker = math.min(100, vacuum_breaker + 10)


            elseif checkTouched(43, 5, 44, 6, x, y) then
                car_1 = false
            elseif checkTouched(45, 5, 47, 6, x, y) then
                if condenser_pressure > 12000 then car_1 = true end
            elseif checkTouched(48, 5, 49, 6, x, y) then
                car_2 = false
            elseif checkTouched(50, 5, 52, 6, x, y) then
                if condenser_pressure > 12000 then car_2 = true end


            elseif checkTouched(39, 9, 40, 10, x, y) then
                hotwell_makeup = false
            elseif checkTouched(41, 9, 43, 10, x, y) then
                hotwell_makeup = true
                hotwell_drain = false
            elseif checkTouched(44, 9, 45, 10, x, y) then
                hotwell_drain = false
            elseif checkTouched(46, 9, 48, 10, x, y) then
                hotwell_drain = true
                hotwell_makeup = false


            elseif checkTouched(32, 5, 33, 6, x, y) then
                cp_1 = false
            elseif checkTouched(34, 5, 36, 6, x, y) then
                cp_1 = true
            elseif checkTouched(37, 5, 38, 6, x, y) then
                cp_2 = false
            elseif checkTouched(39, 5, 41, 6, x, y) then
                cp_2 = true
            end
        end
    end
end


-- SEND OUTPUT VALUES TO COMM SERVER
local modem = peripheral.wrap("back") or error("No modem attached", 0)
modem.open(2)

local CHANNEL = 10

local function sendValues()
    local fields = {
        { "input_cw_pump_1", cw_pump_1 },
        { "input_cw_pump_2", cw_pump_2 },
        { "input_cw_pump_3", cw_pump_3 },
        { "input_cw_pump_4", cw_pump_4 },
        { "input_cp_1", cp_1 },
        { "input_cp_2", cp_2 },
        { "input_sjae_1", sjae_1 },
        { "input_sjae_2", sjae_2 },
        { "input_sjae_3", sjae_3 },
        { "input_sjae_4", sjae_4 },
        { "input_sjae_A", sjae_A },
        { "input_sjae_B", sjae_B },
        { "input_car_1", car_1 },
        { "input_car_2", car_2 },
        { "input_hotwell_makeup", hotwell_makeup },
        { "input_hotwell_drain", hotwell_drain },
        { "input_vacuum_breaker", vacuum_breaker },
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
        if condenser_pressure < 12000 then 
            car_1 = false
            car_2 = false 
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
            condenser_pressure = state.condenser_pressure
        end
    end
end



function flashloop()
    while true do
        sleep(0.5)
        flash_state = not flash_state
        term.redirect(mon2)
        draw()
    end
end


parallel.waitForAny(main, interact, flashloop, readUpdates, updateValues)
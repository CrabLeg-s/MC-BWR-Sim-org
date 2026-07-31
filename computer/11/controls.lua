-- turbine controls loop
mon2 = peripheral.wrap("right")
flash_state = true


-- LOAD THESE FROM DISK

msiv = true
trip_button1 = false
trip_button2 = false

rpm = 0
speed_setpoint = 2000
speed_setpoint_temp = 2000

pressure_setpoint = 7100
pressure_setpoint_temp = 7100

bypass_setpoint = 0
bypass_setpoint_temp = 0

ramp_rate = 1

speaker0 = peripheral.wrap("speaker_5")
speaker1 = peripheral.wrap("speaker_6")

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

function trip_button(x, y, status1, status2, reset)

    if status1 then trip1 = colours.red else trip1 = colours.brown end
    if status2 then trip2 = colours.red else trip2 = colours.brown end
    if reset then
        if flash_state then reset = colours.yellow else reset = colours.blue end
    else
        reset = colours.yellow
    end

    term.setCursorPos(x, y)
    term.setTextColor(colours.white)
    term.setBackgroundColor(colours.grey)
    term.write("A B RST")

    term.setTextColor(colours.grey)
    term.setBackgroundColor(colours.black)
    term.write("\x95")

    --TRIP button A
    term.setCursorPos(x, y + 1)
    term.setBackgroundColor(trip1)
    term.setTextColor(colours.black)
    term.write("\x83\x83")
    term.setCursorPos(x, y + 2)
    term.setBackgroundColor(colours.black)
    term.setTextColor(trip1)
    term.write("\x8F\x8F")

    --TRIP button B
    term.setCursorPos(x + 2, y + 1)
    term.setBackgroundColor(trip2)
    term.setTextColor(colours.black)
    term.write("\x97\x83")
    term.setBackgroundColor(colours.black)
    term.setTextColor(trip2)
    term.write("\x94")
    term.setCursorPos(x + 2, y + 2)
    term.write("\x8A\x8F\x85")

    --RESET
    term.setCursorPos(x + 5, y + 1)
    term.setBackgroundColor(reset)
    term.setTextColor(colours.black)
    term.write("\x97\x83")
    term.setBackgroundColor(colours.black)
    term.setTextColor(reset)
    term.write("\x94")
    term.setCursorPos(x + 5, y + 2)
    term.write("\x8A\x8F\x85")
end

function selector_button_3(x, y, name, status)
    local select1 = colours.green
    local select2 = colours.green
    local select3 = colours.green
    if status == 1 then
        select1 = colours.cyan
    elseif status == 2 then
        select2 = colours.cyan
    elseif status == 3 then
        select3 = colours.cyan
    end
    

    term.setCursorPos(x, y)
    term.setTextColor(colours.white)
    term.setBackgroundColor(colours.grey)
    term.write(name)

    --button A
    term.setCursorPos(x, y + 1)
    term.setBackgroundColor(select1)
    term.setTextColor(colours.black)
    term.write("\x83\x83")
    term.setCursorPos(x, y + 2)
    term.setBackgroundColor(colours.black)
    term.setTextColor(select1)
    term.write("\x8F\x8F")

    --button B
    term.setCursorPos(x + 2, y + 1)
    term.setBackgroundColor(select2)
    term.setTextColor(colours.black)
    term.write("\x97\x83")
    term.setBackgroundColor(colours.black)
    term.setTextColor(select2)
    term.write("\x94")
    term.setCursorPos(x + 2, y + 2)
    term.write("\x8A\x8F\x85")

    --button C
    term.setCursorPos(x + 5, y + 1)
    term.setBackgroundColor(select3)
    term.setTextColor(colours.black)
    term.write("\x83\x83")
    term.setCursorPos(x + 5, y + 2)
    term.setBackgroundColor(colours.black)
    term.setTextColor(select3)
    term.write("\x8F\x8F")
end

function buttonPress()
    speaker0.playSound("custom:smallalarm1", 0.5, 2)
    speaker1.playSound("minecraft:block.lever.click", 0.5, 1.5)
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

function turbineValves(xpos, ypos)
    term.setCursorPos(xpos, ypos)
    term.setTextColor(colours.grey)
    term.write("MSIV  TRIP")
    pump_switch(xpos, ypos + 1, "MSIV", msiv)

    if trip_button1 or trip_button2 then reset_flashing = true else reset_flashing = false end
    trip_button(xpos + 6, ypos + 1, trip_button1, trip_button2, reset_flashing)
end

function speedSetpoint(xpos, ypos)
    term.setCursorPos(xpos, ypos)
    term.setTextColor(colours.grey)
    term.write("SPEED SET., RATE")
    setpointDraw(xpos, ypos + 1, speed_setpoint_temp, 4)
    term.setCursorPos(xpos + 5, ypos + 2)

    if speed_setpoint_temp == speed_setpoint then
        term.setBackgroundColor(colours.yellow)
    else -- new selected setpoint isn't SET yet - flash the SET button
        if flash_state then term.setBackgroundColor(colours.yellow) else term.setBackgroundColor(colours.blue) end
    end
    
    term.setTextColor(colours.white)
    term.write("SET")

    selector_button_3(xpos + 9, ypos + 1, "S  M  F", ramp_rate)
    term.setBackgroundColor(colours.black)
end

function pressureSetpoint(xpos, ypos)
    term.setCursorPos(xpos, ypos)
    term.setTextColor(colours.grey)
    term.write("PRESS. & BYP. SET.")
    setpointDraw(xpos, ypos + 1, pressure_setpoint_temp, 4)

    term.setCursorPos(xpos + 5, ypos + 2)

    if pressure_setpoint_temp == pressure_setpoint then
        term.setBackgroundColor(colours.yellow)
    else -- new selected setpoint isn't SET yet - flash the SET button
        if flash_state then term.setBackgroundColor(colours.yellow) else term.setBackgroundColor(colours.blue) end
    end
    
    term.setTextColor(colours.white)
    term.write("SET")
    term.setBackgroundColor(colours.black)
end

function bypassSetpoint(xpos, ypos)
    term.setBackgroundColor(colours.black)
    setpointDraw(xpos, ypos + 1, bypass_setpoint_temp, 3)

    term.setCursorPos(xpos + 4, ypos + 2)

    if bypass_setpoint_temp == bypass_setpoint then
        term.setBackgroundColor(colours.yellow)
    else -- new selected setpoint isn't SET yet - flash the SET button
        if flash_state then term.setBackgroundColor(colours.yellow) else term.setBackgroundColor(colours.blue) end
    end
    
    term.setTextColor(colours.white)
    term.write("SET")
    term.setBackgroundColor(colours.black)
end

function generatorExciter(xpos, ypos)
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.grey)
    term.setCursorPos(xpos, ypos)
    term.write("GEN SYNC, EXCITER CTRL")
    pump_switch(xpos + 6, ypos + 1, "EXCT", exciter)
    setpointDraw(xpos + 12, ypos + 1, bypass_setpoint_temp, 4)

    term.setCursorPos(xpos + 17, ypos + 2)

    if bypass_setpoint_temp == bypass_setpoint then
        term.setBackgroundColor(colours.yellow)
    else -- new selected setpoint isn't SET yet - flash the SET button
        if flash_state then term.setBackgroundColor(colours.yellow) else term.setBackgroundColor(colours.blue) end
    end
    
    term.setTextColor(colours.white)
    term.write("SET")
    term.setBackgroundColor(colours.black)
end

function steamReliefValves(xpos, ypos)
    for i = 1, 6 do
        pump_switch(xpos + (i * 5), ypos + 1, "SRV"..i, srv)
    end
end

function draw()
    turbineValves(3, 3)
    speedSetpoint(18, 3)
    pressureSetpoint(36, 3)
    bypassSetpoint(46, 3)
    generatorExciter(3, 7)
    steamReliefValves(22, 7)
end

function calculateValues()
    if trip_button1 and trip_button2 then 
        manual_trip = true 
        speed_setpoint = 0
        speed_setpoint_temp = 0
    else 
        manual_trip = false 
    end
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
        term.write("TURBINE CONTROL PANEL")
        term.setBackgroundColor(colours.black)

        calculateValues()

        sleep(0.1)
    end
end

function interact()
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

            speed_setpoint_temp = setpointInteract(18, 4, x, y, speed_setpoint_temp, 4)
            pressure_setpoint_temp = setpointInteract(36, 4, x, y, pressure_setpoint_temp, 4)
            bypass_setpoint_temp = math.min(100, setpointInteract(46, 4, x, y, bypass_setpoint_temp, 3))


            if checkTouched(23, 5, 25, 5, x, y) then
                speed_setpoint = speed_setpoint_temp
            elseif checkTouched(41, 5, 43, 5, x, y) then
                pressure_setpoint = pressure_setpoint_temp
            elseif checkTouched(50, 5, 52, 5, x, y) then
                bypass_setpoint = bypass_setpoint_temp
            end

            if checkTouched(27, 5, 28, 6, x, y) then
                ramp_rate = 1
            elseif checkTouched(29, 5, 31, 6, x, y) then
                ramp_rate = 2
            elseif checkTouched(32, 5, 33, 6, x, y) then
                ramp_rate = 3
            end
        
            if checkTouched(3, 5, 4, 6, x, y) then
                msiv = false
            elseif checkTouched(5, 5, 7, 6, x, y) then
                msiv = true
            elseif checkTouched(9, 5, 10, 6, x, y) then
                trip_button1 = true
            elseif checkTouched(11, 5, 13, 6, x, y) then
                trip_button2 = true
            elseif checkTouched(14, 5, 16, 6, x, y) then
                trip_button2 = false
                trip_button1 = false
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
        { "input_msiv", msiv },
        { "input_speed_setpoint", speed_setpoint },
        { "input_pressure_setpoint", pressure_setpoint },
        { "input_bypass_setpoint", bypass_setpoint },
        { "input_ramp_rate", ramp_rate },
        { "input_trip_turbine_manual", manual_trip },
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
        if rpm > speed_setpoint - 25 and rpm < speed_setpoint + 25 and ramp_rate > 2 then
            ramp_rate = 2
        end
        if rpm > speed_setpoint - 10 and rpm < speed_setpoint + 10 and ramp_rate > 1 then
            ramp_rate = 1
        end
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
            turbine_steam_inflow = state.turbine_steam_inflow
            low_vacuum_trip = state.input_trip_turbine_lowvacuum

            if low_vacuum_trip == "true" and turbine_steam_inflow > 1 then
                speed_setpoint_temp = 0
                speed_setpoint = 0
                trip_button1 = true
                trip_button2 = true
            end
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
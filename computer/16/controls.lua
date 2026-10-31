mon2 = peripheral.wrap("right")
flash_state = true



-- LOAD THESE FROM DISK
rr_1_drive = false
rr_2_drive = false

rr_1_demand = 0000
rr_2_demand = 0000

--


speaker0 = peripheral.wrap("speaker_16")
speaker1 = peripheral.wrap("speaker_17")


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

function DRIVE_MOTORS(xpos, ypos)
    term.setTextColor(colours.grey)
    term.setCursorPos(xpos+1, ypos)
    term.write("RR DRIVE M")

    pump_switch(xpos + 1, ypos + 1, "RR-1", rr_1_drive)
    pump_switch(xpos + 6, ypos + 1, "RR-2", rr_2_drive)
end

function PUMP_MOTORS(xpos, ypos)
    term.setTextColor(colours.grey)
    term.setCursorPos(xpos+1, ypos)
    term.write("RR PUMP M")

    pump_switch(xpos + 1, ypos + 1, "RR-1", rr_1_drive)
    pump_switch(xpos + 6, ypos + 1, "RR-2", rr_2_drive)
end

function flow_setpoint(xpos, ypos)
    term.setTextColor(colours.grey)
    term.setCursorPos(xpos+12, ypos)
    term.write(" RR1 - SPEED DEMAND - RR2")

    pump_switch(xpos + 12, ypos + 1, "AUTO", rr_1_drive)
    setpointDraw(xpos + 17, ypos + 1, rr_1_demand, 4)   -- xpos, ypos, value, digits
    term.setCursorPos(xpos + 22, ypos + 2)
    term.setBackgroundColor(colours.yellow)
    term.setTextColor(colours.white)
    term.write("SET")

    pump_switch(xpos + 26, ypos + 1, "AUTO", rr_2_drive)
    setpointDraw(xpos + 31, ypos + 1, rr_2_demand, 4)   -- xpos, ypos, value, digits
    term.setCursorPos(xpos + 36, ypos + 2)
    term.setBackgroundColor(colours.yellow)
    term.setTextColor(colours.white)
    term.write("SET")
    term.setBackgroundColor(colours.black)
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
        term.write("REACTOR RECIRCULATION PANEL")
        term.setBackgroundColor(colours.black)

        sleep(0.1)
    end
end

function draw()
    flow_setpoint(-9, 7)
    DRIVE_MOTORS(2, 3)
    PUMP_MOTORS(13, 3)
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

            if checkTouched(3, 5, 4, 6, x, y) then
                rr_1_drive = false
            elseif checkTouched(5, 5, 7, 6, x, y) then
                rr_1_drive = true
            elseif checkTouched(8, 5, 9, 6, x, y) then
                rr_2_drive = false
            elseif checkTouched(10, 5, 12, 6, x, y) then
                rr_2_drive = true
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
        { "input_rr_1_drive", rr_1_drive },
        { "input_rr_2_drive", rr_2_drive },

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
            -- update values here
            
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
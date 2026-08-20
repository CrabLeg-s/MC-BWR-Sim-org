mon2 = peripheral.wrap("right")
flash_state = true

-- LOAD THESE FROM DISK

cbp_pump_1 = true
cbp_pump_2 = false

fwp_pump_1 = true
fwp_pump_2 = false

fwp_pump_1_lp = true
fwp_pump_2_lp = true
fwp_pump_1_hp = true
fwp_pump_2_hp = true

fwp_pump_1_lp_status = 0
fwp_pump_1_hp_status = 0
fwp_pump_2_lp_status = 0
fwp_pump_2_hp_status = 0

fwp_1_demand = 500
fwp_2_demand = 500

cp_pump_1 = true
cp_pump_2 = false

--


speaker0 = peripheral.wrap("speaker_12")
speaker1 = peripheral.wrap("speaker_13")


mon2.setPaletteColor(colours.brown, 0x3D1C1C) --7seg off
mon2.setPaletteColor(colours.cyan, 0x0A6B0A) -- mode selector light
mon2.setPaletteColor(colours.green, 0x021702) -- indicator off
mon2.setPaletteColor(colours.yellow, 0x1C1C3D) 

function pump_switch(x, y, name, status, flashoff, flashon, color_override)

    local trip
    local start

    if not flashoff and not flashon then
        trip = status and colours.brown or colours.red
        start = status and colours.cyan or colours.green
    elseif flashoff then -- OFF indicator flashing
        trip = flash_state and colours.brown or colours.red
        start = colours.green
    elseif flashon then -- ON indicator flashing
        trip = colours.brown 
        start = flash_state and colours.green or colours.cyan
    end

    if color_override then
        start = status and colours.blue or colours.yellow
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

function CP(xpos, ypos)
    term.setTextColor(colours.grey)
    term.setCursorPos(xpos+1, ypos)
    term.write("COND PUMPS")

    pump_switch(xpos + 1, ypos + 1, "CP-1", cp_pump_1)
    pump_switch(xpos + 6, ypos + 1, "CP-2", cp_pump_2)
end

function CBP(xpos, ypos)
    term.setTextColor(colours.grey)
    term.setCursorPos(xpos+1, ypos)
    term.write("COND BOOST")

    pump_switch(xpos + 1, ypos + 1, "CBP1", cbp_pump_1)
    pump_switch(xpos + 6, ypos + 1, "CBP2", cbp_pump_2)
end

function FWP(xpos, ypos)
    term.setTextColor(colours.grey)
    term.setCursorPos(xpos+1, ypos)
    term.write("FEED PUMPS")

    pump_switch(xpos + 1, ypos + 1, "FWP1", fwp_pump_1, false, false, true)
    pump_switch(xpos + 6, ypos + 1, "FWP2", fwp_pump_2, false, false, true)

    term.setTextColor(colours.grey)
    term.setCursorPos(xpos+12, ypos)
    term.write(" FWP1 - FLOW DEMAND - FWP2")

    pump_switch(xpos + 12, ypos + 1, "AUTO", fwp_pump_1)
    setpointDraw(xpos + 17, ypos + 1, fwp_1_demand, 4)   -- xpos, ypos, value, digits
    term.setCursorPos(xpos + 22, ypos + 2)
    term.setBackgroundColor(colours.yellow)
    term.setTextColor(colours.white)
    term.write("SET")

    pump_switch(xpos + 26, ypos + 1, "AUTO", fwp_pump_1)
    setpointDraw(xpos + 31, ypos + 1, fwp_2_demand, 4)   -- xpos, ypos, value, digits
    term.setCursorPos(xpos + 36, ypos + 2)
    term.setBackgroundColor(colours.yellow)
    term.setTextColor(colours.white)
    term.write("SET")
    term.setBackgroundColor(colours.black)


    term.setTextColor(colours.grey)
    term.setCursorPos(xpos+40, ypos)
    term.write("FWP1 LUBR. FWP2")

    selector_button_3(xpos + 40, ypos + 1, "0  1 EM", 1)
    selector_button_3(xpos + 48, ypos + 1, "0  1 EM", 1)

end

function FWP_SUPPLY(xpos, ypos)
    term.setTextColor(colours.grey)
    term.setCursorPos(xpos+1, ypos)
    term.write("FWPT STEAM SUPPLY V.")

    local fwp1lpOPEN = false
    local fwp2lpOPEN = false
    local fwp1lpCLOSE = false
    local fwp2lpCLOSE = false
    local fwp1hpOPEN = false
    local fwp2hpOPEN = false
    local fwp1hpCLOSE = false
    local fwp2hpCLOSE = false

    if tonumber(fwp_pump_1_lp_status) < 0.99 and tonumber(fwp_pump_1_lp_status) > 0.01 then
        if fwp_pump_1_lp then fwp1lpOPEN = true else fwp1lpCLOSE = true end
    end
    if tonumber(fwp_pump_2_lp_status) < 0.99 and tonumber(fwp_pump_2_lp_status) > 0.01 then
        if fwp_pump_2_lp then fwp2lpOPEN = true else fwp2lpCLOSE = true end
    end

    if tonumber(fwp_pump_1_hp_status) < 0.99 and tonumber(fwp_pump_1_hp_status) > 0.01 then
        if fwp_pump_1_hp then fwp1hpOPEN = true else fwp1hpCLOSE = true end
    end
    if tonumber(fwp_pump_2_hp_status) < 0.99 and tonumber(fwp_pump_2_hp_status) > 0.01 then
        if fwp_pump_2_hp then fwp2hpOPEN = true else fwp2hpCLOSE = true end
    end

    pump_switch(xpos + 1, ypos + 1, "LP-1", fwp_pump_1_lp, fwp1lpCLOSE, fwp1lpOPEN)
    pump_switch(xpos + 6, ypos + 1, "HP-1", fwp_pump_1_hp, fwp1hpCLOSE, fwp1hpOPEN)
    pump_switch(xpos + 11, ypos + 1, "LP-2", fwp_pump_2_lp, fwp2lpCLOSE, fwp2lpOPEN)
    pump_switch(xpos + 16, ypos + 1, "HP-2", fwp_pump_2_hp, fwp2hpCLOSE, fwp2hpOPEN)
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
        term.write("CONDENSATE & FEEDWATER CONTROL PANEL")
        term.setBackgroundColor(colours.black)

        calculateValues()

        sleep(0.1)
    end
end

function draw()
    CP(2, 3)
    CBP(14, 3)
    FWP(2, 7)
    FWP_SUPPLY(57, 7)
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
                cp_pump_1 = false
            elseif checkTouched(5, 5, 7, 6, x, y) then
                cp_pump_1 = true
            elseif checkTouched(8, 5, 9, 6, x, y) then
                cp_pump_2 = false
            elseif checkTouched(10, 5, 12, 6, x, y) then
                cp_pump_2 = true
            end

            if checkTouched(15, 5, 16, 6, x, y) then
                cbp_pump_1 = false
            elseif checkTouched(17, 5, 19, 6, x, y) then
                cbp_pump_1 = true
            elseif checkTouched(20, 5, 21, 6, x, y) then
                cbp_pump_2 = false
            elseif checkTouched(22, 5, 24, 6, x, y) then
                cbp_pump_2 = true
            end

            if checkTouched(3, 9, 4, 10, x, y) then
                fwp_pump_1 = false
            elseif checkTouched(5, 9, 7, 10, x, y) then
                fwp_pump_1 = true
            elseif checkTouched(8, 9, 9, 10, x, y) then
                fwp_pump_2 = false
            elseif checkTouched(10, 9, 12, 10, x, y) then
                fwp_pump_2 = true
            end

            if checkTouched(58, 9, 59, 10, x, y) then
                fwp_pump_1_lp = false
            elseif checkTouched(60, 9, 62, 10, x, y) then
                fwp_pump_1_lp = true
            elseif checkTouched(63, 9, 64, 10, x, y) then
                fwp_pump_1_hp = false
            elseif checkTouched(65, 9, 67, 10, x, y) then
                fwp_pump_1_hp = true
            end

            if checkTouched(68, 9, 69, 10, x, y) then
                fwp_pump_2_lp = false
            elseif checkTouched(70, 9, 72, 10, x, y) then
                fwp_pump_2_lp = true
            elseif checkTouched(73, 9, 74, 10, x, y) then
                fwp_pump_2_hp = false
            elseif checkTouched(75, 9, 77, 10, x, y) then
                fwp_pump_2_hp = true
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
        { "input_cbp_pump_1", cbp_pump_1 },
        { "input_cbp_pump_2", cbp_pump_2 },
        { "input_fwp_pump_1", fwp_pump_1 },
        { "input_fwp_pump_2", fwp_pump_2 },
        { "input_cp_pump_1", cp_pump_1 },
        { "input_cp_pump_2", cp_pump_2 },
        { "input_fwp_pump_1_lp", fwp_pump_1_lp },
        { "input_fwp_pump_1_hp", fwp_pump_1_hp },
        { "input_fwp_pump_2_lp", fwp_pump_2_lp },
        { "input_fwp_pump_2_hp", fwp_pump_2_hp }
        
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

            fwp_pump_1_lp_status = state.fwp_pump_1_lp_status
            fwp_pump_1_hp_status = state.fwp_pump_1_hp_status
            fwp_pump_2_lp_status = state.fwp_pump_2_lp_status
            fwp_pump_2_hp_status = state.fwp_pump_2_hp_status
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
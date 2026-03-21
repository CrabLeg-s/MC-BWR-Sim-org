mon2 = peripheral.wrap("right")

setpoint = 25200
cw_flow = setpoint

cw_pump_1 = false
cw_pump_2 = false
cw_pump_3 = false
sjae_1 = true
sjae_2 = true
sjae_3 = true
sjae_4 = false
car_1 = false
car_2 = false

vacuum_breaker = 0
auto = false


speaker0 = peripheral.wrap("speaker_8")
speaker1 = peripheral.wrap("speaker_9")


mon2.setPaletteColor(colours.brown, 0x3D1C1C) --7seg off
mon2.setPaletteColor(colours.cyan, 0x0A6B0A) -- mode selector light
mon2.setPaletteColor(colours.green, 0x021702) 
mon2.setPaletteColor(colours.yellow, 0x1C1C3D) -- indicator off

function pump_switch(x, y, name, status)
    trip = status and colours.brown or colours.red
    start = status and colours.cyan or colours.green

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

function setpointDraw(xpos,ypos,value)
    term.setTextColor(colours.lightGrey)
    term.setCursorPos(xpos, ypos)
    term.write("\x1E\x1E\x1E\x1E\x1E ")

    if auto then mancolour = colours.yellow else mancolour = colours.blue end
    term.setTextColor(colours.black)
    term.setBackgroundColor(mancolour)
    term.write("\x95")
    term.setTextColor(colours.white)
    term.write("MAN.")

    term.setCursorPos(xpos, ypos + 1)
    term.setTextColor(colours.red)
    term.setBackgroundColor(colours.brown)
    for i = 1, 5 - #tostring(math.floor(value)) do
        term.write("0")
    end
    term.write(tostring(math.floor(value)))
    term.setTextColor(colours.lightGrey)
    term.setBackgroundColor(colours.black)
    term.setCursorPos(xpos, ypos + 2)
    term.write("\x1F\x1F\x1F\x1F\x1F ")

    if auto then autocolour = colours.blue else autocolour = colours.yellow end
    term.setTextColor(colours.black)
    term.setBackgroundColor(autocolour)
    term.write("\x95")
    term.setTextColor(colours.white)
    term.write("AUTO")
    
    term.setBackgroundColor(colours.black)
end

function setpointInteract(xpos,ypos,clickx,clicky,value)
    local tenthousands = math.floor(value / 10000)
    local thousands = math.floor(value % 10000 / 1000)
    local hundreds = math.floor((value % 1000) / 100)
    local tens = math.floor((value % 100) / 10)
    local ones = value % 10

    if clicky == ypos then
        if clickx == xpos then
            buttonPress()
            tenthousands = tenthousands + 1
        elseif clickx == xpos + 1 then
            buttonPress()
            thousands = thousands + 1
        elseif clickx == xpos + 2 then
            buttonPress()
            hundreds = hundreds + 1
        elseif clickx == xpos + 3 then
            buttonPress()
            tens = tens + 1
        elseif clickx == xpos + 4 then
            buttonPress()
            ones = ones + 1
        end
    elseif clicky == ypos + 2 then
        if clickx == xpos then 
            buttonPress()
            tenthousands = tenthousands - 1
        elseif clickx == xpos + 1 then 
            buttonPress()
            thousands = thousands - 1
        elseif clickx == xpos + 2 then
            buttonPress()
            hundreds = hundreds - 1
        elseif clickx == xpos + 3 then
            buttonPress()
            tens = tens - 1
        elseif clickx == xpos + 4 then
            buttonPress()
            ones = ones - 1
        end
    end
    newvalue = math.max(0, math.min(40000, (tenthousands * 10000 + thousands * 1000 + hundreds * 100 + tens * 10 + ones)))
    return newvalue
end

function condenserCirc(xpos, ypos)
    term.setTextColor(colours.grey)
    term.setCursorPos(xpos+1, ypos)
    term.write("CONDENSER CIRCULATION WATER")

    pump_switch(xpos + 1, ypos + 1, "CW_1", cw_pump_1)
    pump_switch(xpos + 6, ypos + 1, "CW_2", cw_pump_2)
    pump_switch(xpos + 11, ypos + 1, "CW_3", cw_pump_3)
end

function SJAE(xpos, ypos)
    term.setTextColor(colours.grey)
    term.setCursorPos(xpos + 1, ypos)
    term.write("SJAE  OFFGAS  SYSTEM")
    pump_switch(xpos + 1, ypos + 1, "SJE1", sjae_1)
    pump_switch(xpos + 6, ypos + 1, "SJE2", sjae_2)
    pump_switch(xpos + 11, ypos + 1, "SJE3", sjae_3)
    pump_switch(xpos + 16, ypos + 1, "SJE4", sjae_4)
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
    pump_switch(xpos + 1, ypos + 1, "CAR1", car_1)
    pump_switch(xpos + 6, ypos + 1, "CAR2", car_2)

end

function calculateValues()
    if setpoint > cw_flow then
        cw_flow = cw_flow + 50
    elseif setpoint < cw_flow then
        cw_flow = cw_flow - 50
    end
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

    comm_manager.sendInput("cnd/vacuum_breaker.txt", 1, vacuum_breaker)
    comm_manager.sendInput("cnd/circulation_water.txt", 4, cw_flow)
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
        term.write("OFGAS | HOTWL")
        term.setBackgroundColor(colours.black)

        calculateValues()

        sleep(0.1)
    end
end

function draw()
    setpointDraw(19, 4, setpoint)
    condenserCirc(2, 3)
    SJAE(2, 7)
    VACBRK(23, 7)
    CAR(31, 7)
end

function interact() -- Button interactions
    while true do
        term.redirect(mon2)
        draw()
        local event, side, x, y = os.pullEvent("monitor_touch")
        if side == "right" then 
            setpoint = setpointInteract(19,4,x,y,setpoint)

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
                draw()
            elseif checkTouched(5, 9, 6, 10, x, y) then
                sjae_1 = true
                draw()
            elseif checkTouched(8, 9, 9, 10, x, y) then
                sjae_2 = false
                draw()
            elseif checkTouched(10, 9, 12, 10, x, y) then
                sjae_2 = true
                draw()
            elseif checkTouched(13, 9, 15, 10, x, y) then
                sjae_3 = false
                draw()
            elseif checkTouched(15, 9, 17, 10, x, y) then
                sjae_3 = true
                draw()
            elseif checkTouched(18, 9, 20, 10, x, y) then
                sjae_4 = false
                draw()
            elseif checkTouched(20, 9, 22, 10, x, y) then
                sjae_4 = true
                draw()
            elseif checkTouched(3, 5, 4, 6, x, y) then
                cw_pump_1 = false
                comm_manager.sendInput("cnd/circulation_water.txt", 1, cw_pump_1)
                draw()
            elseif checkTouched(5, 5, 7, 6, x, y) then
                cw_pump_1 = true
                comm_manager.sendInput("cnd/circulation_water.txt", 1, cw_pump_1)
                draw()
            elseif checkTouched(8, 5, 9, 6, x, y) then
                cw_pump_2 = false
                comm_manager.sendInput("cnd/circulation_water.txt", 2, cw_pump_2)
                draw()
            elseif checkTouched(10, 5, 12, 6, x, y) then
                cw_pump_2 = true
                comm_manager.sendInput("cnd/circulation_water.txt", 2, cw_pump_2)
                draw()
            elseif checkTouched(13, 5, 14, 6, x, y) then
                cw_pump_3 = false
                comm_manager.sendInput("cnd/circulation_water.txt", 3, cw_pump_3)
                draw()
            elseif checkTouched(15, 5, 17, 6, x, y) then
                cw_pump_3 = true
                comm_manager.sendInput("cnd/circulation_water.txt", 3, cw_pump_3)
                draw()
            elseif checkTouched(25, 4, 30, 4, x, y) then
                auto = false
            elseif checkTouched(25, 6, 30, 6, x, y) then
                auto = true
            elseif checkTouched(24, 9, 26, 10, x, y) then
                vacuum_breaker = math.max(0, vacuum_breaker - 10)
            elseif checkTouched(27, 9, 29, 10, x, y) then
                vacuum_breaker = math.min(100, vacuum_breaker + 10)

            elseif checkTouched(32, 9, 33, 10, x, y) then
                car_1 = false
                draw()
            elseif checkTouched(34, 9, 36, 10, x, y) then
                car_1 = true
                draw()
            elseif checkTouched(37, 9, 38, 10, x, y) then
                car_2 = false
                draw()
            elseif checkTouched(39, 9, 41, 10, x, y) then
                car_2 = true
                draw()
            end

        end
    end
end

parallel.waitForAny(main, interact)
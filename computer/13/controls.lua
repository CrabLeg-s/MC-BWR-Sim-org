mon2 = peripheral.wrap("right")

setpoint = 100
cw_pump_1 = false
cw_pump_2 = false

-- color setup
local colors = {
    0x3333AA, -- blue
    0x6666BB,
    0x9999CC,
    0xBBBBDD, -- pale blue (white would be between this and the pale red)
    0xDDBBBB, -- pale red 
    0xCC9999,
    0xBB6666,
    0xAA3333, -- red
}

speaker0 = peripheral.wrap("speaker_8")
speaker1 = peripheral.wrap("speaker_9")

local replacedColors = {
    colours.orange, colours.magenta, colours.lightBlue, colours.yellow, colours.lime, colours.pink, colours.cyan, colours.purple
}

for i = 1, 8 do
    term.setPaletteColor(replacedColors[i], colors[i])
end

mon2.setPaletteColor(colours.brown, 0x3D1C1C) --7seg off
mon2.setPaletteColor(colours.blue, 0x0A6B0A) -- mode selector light
mon2.setPaletteColor(colours.green, 0x021702) 

function buttonPress()
    speaker0.playSound("custom:smallalarm1", 0.5, 2)
    speaker1.playSound("minecraft:block.lever.click", 0.5, 1.5)
end

function setpointDraw(xpos,ypos,value)
    term.setTextColor(colours.lightGrey)
    term.setCursorPos(xpos, ypos)
    term.write("\x1E\x1E\x1E\x1E ")

    term.setTextColor(colours.black)
    term.setBackgroundColor(colours.grey)
    term.write("\x95")
    term.setTextColor(colours.lightGrey)
    term.write("MAN.")

    term.setCursorPos(xpos, ypos + 1)
    term.setTextColor(colours.red)
    term.setBackgroundColor(colours.brown)
    for i = 1, 4 - #tostring(math.floor(value)) do
        term.write("0")
    end
    term.write(tostring(math.floor(value)))
    term.setTextColor(colours.lightGrey)
    term.setBackgroundColor(colours.black)
    term.setCursorPos(xpos, ypos + 2)
    term.write("\x1F\x1F\x1F\x1F ")

    term.setTextColor(colours.black)
    term.setBackgroundColor(colours.grey)
    term.write("\x95")
    term.setTextColor(colours.lightGrey)
    term.write("AUTO")
    
    term.setBackgroundColor(colours.black)
end

function setpointInteract(xpos,ypos,clickx,clicky,value)
    local thousands = math.floor(value / 1000)
    local hundreds = math.floor((value % 1000) / 100)
    local tens = math.floor((value % 100) / 10)
    local ones = value % 10

    if clicky == ypos then
        if clickx == xpos then
            buttonPress()
            thousands = thousands + 1
        elseif clickx == xpos + 1 then
            buttonPress()
            hundreds = hundreds + 1
        elseif clickx == xpos + 2 then
            buttonPress()
            tens = tens + 1
        elseif clickx == xpos + 3 then
            buttonPress()
            ones = ones + 1
        end
    elseif clicky == ypos + 2 then
        if clickx == xpos then 
            buttonPress()
            thousands = thousands - 1
        elseif clickx == xpos + 1 then
            buttonPress()
            hundreds = hundreds - 1
        elseif clickx == xpos + 2 then
            buttonPress()
            tens = tens - 1
        elseif clickx == xpos + 3 then
            buttonPress()
            ones = ones - 1
        end
    end

    newvalue = math.max(0, math.min(3000, (thousands * 1000 + hundreds * 100 + tens * 10 + ones)))
    return newvalue
end

function condenserCirc(xpos, ypos)

    circ1trip = cw_pump_1 and colours.brown or colours.red
    circ1start = cw_pump_1 and colours.brown or colours.red
    circ2trip = cw_pump_1 and colours.brown or colours.red
    circ2start = cw_pump_1 and colours.brown or colours.red

    term.setTextColor(colours.grey)
    term.setCursorPos(xpos+1, ypos)
    term.write("CONDENSER CIRCULATION")

    local function pump_switch(x, y, name, status)
        trip = status and colours.brown or colours.red
        start = status and colours.blue or colours.green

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
    pump_switch(xpos + 1, ypos + 1, "CW_1", cw_pump_1)
    pump_switch(xpos + 6, ypos + 1, "CW_2", cw_pump_2)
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
        sleep(0.1)
    end
end

function draw()
    setpointDraw(14, 4, setpoint)
    condenserCirc(2, 3)
end

function interact() -- Button interactions
    while true do
        term.redirect(mon2)
        draw()
        local event, side, x, y = os.pullEvent("monitor_touch")
        if side == "right" then 
            setpoint = setpointInteract(14,4,x,y,setpoint)
            comm_manager.sendInput("cnd/circulation_water.txt", 3, setpoint)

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
            end
        end
    end
end

parallel.waitForAny(main, interact)
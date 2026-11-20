-- power grid monitor

-- Peripheral setup
mon1 = peripheral.wrap("left")
mon2 = peripheral.wrap("right")

mon1.setBackgroundColor(colors.black)
mon1.setTextScale(0.5)
mon2.setBackgroundColor(colors.black)
mon2.setTextScale(0.5)

mon1.clear()
mon2.clear()

speaker = peripheral.find("speaker")
function buttonPress()
    speaker.playSound("minecraft:block.lever.click", 0.5, 1.5)
end
buttonPress()

pc_term = term.redirect(mon1)

-- APIs
os.loadAPI("comm_manager.lua")
--os.loadAPI("displays_lib.lua")
os.loadAPI("sound_manager.lua")


mon1.setPaletteColor(colours.cyan, 0x0A6B0A) -- mode selector light
mon1.setPaletteColor(colours.green, 0x021702) -- indicator off
mon1.setPaletteColor(colours.yellow, 0x1C1C3D) 
mon1.setPaletteColor(colours.brown, 0x3D1C1C) --7seg off
mon1.setPaletteColor(colours.blue, 0x0A6B0A) -- mode selector light
mon1.setPaletteColor(colours.orange, 0x2E2927)
mon1.setPaletteColor(colours.lightBlue, 0x78452A)
mon1.setPaletteColor(colours.grey, 0x262626)

G1 = false
G2 = false
G3 = false
G4 = false

function breaker_switch(x, y, name, status, flashoff)

    if not flashoff then
        trip = status and colours.green or colours.cyan
        start = status and colours.red or colours.brown
    else
        trip = colours.green
        start = flash_state and colours.brown or colours.red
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


function printDiagram()
    term.redirect(mon1)
    term.setCursorPos(4, 12)
    term.setTextColor(colours.lightGrey)
    term.write("OFFSITE 220kV                 OFFSITE 100kV")
    term.setCursorPos(3, 13)
    term.write("--\x07------------------         -----\x07---------")
    for i = 1, 15 do
        term.setCursorPos(4, i + 13)
        if i == 1 then
            term.write(" |")
        elseif i == 5 then
            term.write(" |")
        elseif i == 6 then
            term.write(" \x07-------    ---\x07")
        elseif i == 7 then
            term.write(" |              |")
        elseif i == 8 then
            term.write("(_) MAIN       (_) NSST")
        elseif i == 9 then
            term.write("(_) XFMR       (_) XFMR")
        elseif i == 10 then
            term.write(" |              |")
        elseif i == 11 then
            term.write(" |              |     \x07----------")
        elseif i == 12 then
            term.write("                |     |")
        elseif i == 13 then
            term.write("                \x07-----)-----\x07")
        elseif i == 14 then
            term.write(" |              |     |     |")
        elseif i == 15 then
            term.write("TG1")
        end
    end

    for i = 1, 14 do
        term.setCursorPos(37, i + 13)
        if i == 1 or i == 5 or i == 6 or i == 7 then
            term.write(" |")
        elseif i == 8 then
            term.write("(_) RSST")
        elseif i == 9 then
            term.write("(_) XFMR") 
        elseif i == 10 then
            term.write(" |")
        elseif i == 11 then
            term.write("-\x07")
        elseif i == 12 then
            term.write(" |")
        elseif i == 13 then
            term.write(" |")
        elseif i == 14 then
            term.write(" |")
        end
    end

    breaker_switch(3, 15, "G_01", G1)
    breaker_switch(13, 18, "G_02", G2)
    breaker_switch(36, 15, "G_02", G2)

    breaker_switch(18, 28, "G_02", G2)
    breaker_switch(24, 28, "G_02", G2)
    breaker_switch(30, 28, "G_02", G2)
    breaker_switch(36, 28, "G_02", G2)

    breaker_switch(3, 24, "G_02", G2)


    term.setCursorPos(13, 31)
    term.setTextColor(colours.lightGrey)
    term.write(" BUS A |     |     |     | BUS B")
    term.setCursorPos(13, 32)
    term.write("-------\x07-----\x07-   -\x07-----\x07-------")

    term.setCursorPos(20, 33)
    term.write("|           |")
    term.setCursorPos(13, 37)
    term.write(" BUS C |           |       BUS D")


    term.setCursorPos(13, 38)
    term.write("-------\x07------    -\x07-------------")

    breaker_switch(18, 34, "G_02", G2)
    breaker_switch(30, 34, "G_02", G2)

end

printDiagram()

function draw()
    term.redirect(mon1)
    --breaker_switch(3, 18, " G1 ", G1) 
    --breaker_switch(10, 24, " G2 ", G2)
    --breaker_switch(20, 24, " G3 ", G3)
    --breaker_switch(20, 18, " G4 ", G4)
end

function main()
    while true do
        sleep(0.1)
    end
end 

function interact()
    while true do
        term.redirect(mon1)
        draw()
        local event, side, x, y = os.pullEvent("monitor_touch")
        if side == "left" or side == "right" then 

            local function checkTouched(pos1, pos2, pos3, pos4, x, y)
                if x >= pos1 and x <= pos3 and y >= pos2 and y <= pos4 then 
                    buttonPress()
                    return true
                else
                    return false
                end
            end

            term.redirect(mon1)
            if checkTouched(20, 25, 21, 26, x, y) then
                G3 = false
                lightsCheck()
            elseif checkTouched(22, 25, 24, 26, x, y) then
                G3 = true
                if G4 then G4 = false end
                lightsCheck()
            end

            if checkTouched(20, 19, 21, 20, x, y) then
                G4 = false
                lightsCheck()
            elseif checkTouched(22, 19, 24, 20, x, y) then
                G4 = true
                if G3 then G3 = false end
                lightsCheck()
            end

            if checkTouched(10, 25, 11, 26, x, y) then
                G2 = false
            elseif checkTouched(12, 25, 14, 26, x, y) then
                G2 = true
            end

            if checkTouched(3, 19, 4, 20, x, y) then
                G1 = false
                comm_manager.sendInput("trb/sync.txt", 2, true) -- sync override command
                draw()
                sleep(1)
            end 
        end
    end
end

function flashloop()
    while true do
        sleep(0.5)
        flash_state = not flash_state
        term.redirect(mon1)
        draw()
    end
end

local lights = true
local lights_old = true

function lightsCheck()
    if G3 or G4 then
        lights = true
    else    
        lights = false
    end

    if lights == true and lights_old == false then
        sound_manager.playSound("custom:lighton", 1, "ambient")
    elseif lights == false and lights_old == true then
        sound_manager.playSound("custom:lightoff", 1, "ambient")
    end
    lights_old = lights
end

function readUpdates()
    while true do
        rpm = tonumber(comm_manager.getOutput("trb/rpm.txt", 1)) -- VERY deprecated
        trip = tostring(comm_manager.getInput("trb/trip.txt", 1))
        generator_power = tonumber(comm_manager.getOutput("trb/gen_load.txt", 1))
        sleep(0.08)

        synchronized = comm_manager.getInput("trb/sync.txt", 1)
        sync_override = comm_manager.getInput("trb/sync.txt", 2)
        if synchronized == "true" then G1 = true else 
            G1 = false 
            G3 = false
            G2 = false
            lightsCheck()
        end
        draw()
    end
end

while true do
    parallel.waitForAny(main, interact, flashloop, readUpdates)
end
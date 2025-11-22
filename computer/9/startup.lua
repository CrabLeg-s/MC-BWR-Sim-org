-- CONTROL RODS CONTROLLER --

-- Peripheral setup
mon = peripheral.wrap("right")
speaker0 = peripheral.wrap("speaker_2")
speaker1 = peripheral.wrap("speaker_3")
alarmspeaker = peripheral.wrap("speaker_4")

speaker0.playSound("custom:smallalarm1", 1, 2)
speaker1.playSound("custom:smallalarm1", 1, 1)

mon.setBackgroundColor(colours.black)
mon.setTextScale(0.5)

mon.clear()

pc_term = term.redirect(mon)

-- colour setup for flashing stuff
mfdmenu = "autocontrol"

local mfd_warn_colours = {colours.grey, colours.red, colours.yellow}
local flashLoopClock = 0

mfdWarning = true

function flashLoop() -- function for flashing lights/buttons
    while true do
        if flashLoopClock == 0 then flashLoopClock = 1 else flashLoopClock = 0 end -- change clock state between 1 and 0 every cycle

        term.redirect(mon)
        term.setCursorPos(10, 1)
        term.setTextColor(colours.white)
        if mfdmenu == "annunciators" then term.setBackgroundColor(colours.lightGrey) elseif mfdWarning then term.setBackgroundColor(mfd_warn_colours[flashLoopClock + 2]) else term.setBackgroundColor(mfd_warn_colours[1]) end -- flashing light when not selected is managed by flashLoop()
        term.write("WARN.")
        term.setBackgroundColor(colours.black)
        sleep(0.3)
    end
end

function mfdLoop() -- Manages the small side monitor - error messages and checklists
    mon2w, mon2h = mon.getSize()

    local function buttonPress()
        speaker0.playSound("custom:smallalarm1", 0.5, 2)
        speaker1.playSound("minecraft:block.lever.click", 0.5, 1.5)
    end

    local function printTopBar()
        term.clear()
        paintutils.drawFilledBox(1, 1, mon2w, 1, colours.grey)
        term.setCursorPos(1, 1)
        term.write("       |       |                 ")
        term.setTextColor(colours.lightBlue)
        term.write("TTK")
        term.setTextColor(colours.white)
        term.setCursorPos(2, 1) -- if menu is selected, set the background color to lightGray
        if mfdmenu == "main" then term.setBackgroundColor(colours.lightGrey) else term.setBackgroundColor(colours.grey) end
        term.write("MAIN.")
        term.setCursorPos(10, 1)
        if mfdmenu == "annunciators" then term.setBackgroundColor(colours.lightGrey) elseif mfdWarning then term.setBackgroundColor(mfd_warn_colours[flashLoopClock + 2]) else term.setBackgroundColor(mfd_warn_colours[1]) end -- flashing light when not selected is managed by flashLoop()
        term.write("WARN.")
        term.setCursorPos(18, 1)
        if mfdmenu == "autocontrol" then term.setBackgroundColor(colours.lightGrey) else term.setBackgroundColor(colours.grey) end
        term.write("AUTOC")
        term.setBackgroundColor(colours.black)
    end

    local function checkTopBar(x, y, side) -- check if top bar pressed
        if side == "right" then
            if y == 1 and x >= 10 and x < 15 then
                mfdmenu = "annunciators"
                buttonPress()
            elseif y == 1 and x >= 18 and x < 23 then
                mfdmenu = "autocontrol"
                buttonPress()
            elseif y == 1 and x >= 2 and x < 7 then
                mfdmenu = "main"
                buttonPress()
            end
        end
    end

    local function mfdAnnunciators()
        printTopBar()
        local event, side, x, y = os.pullEvent("monitor_touch")
        checkTopBar(x, y, side) -- check for menu change
    end

    local function mfdAutocontrol()
        printTopBar()
        local event, side, x, y = os.pullEvent("monitor_touch")
        checkTopBar(x, y, side) -- check for menu change
    end

    local function mfdMain()
        printTopBar()
        local event, side, x, y = os.pullEvent("monitor_touch")
        checkTopBar(x, y, side) -- check for menu change
    end

    while true do
        term.redirect(mon)
        if mfdmenu == "annunciators" then
            mfdAnnunciators()
        elseif mfdmenu == "autocontrol" then
            mfdAutocontrol()
        elseif mfdmenu == "main" then
            mfdMain()
        end
    end
end

function main()
    while true do
        parallel.waitForAny(mfdLoop, flashLoop)
    end
end

parallel.waitForAll(main)
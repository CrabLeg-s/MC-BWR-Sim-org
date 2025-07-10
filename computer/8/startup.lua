-- FUEL RODS MONITOR --

-- Peripheral setup
mon1 = peripheral.wrap("top")
mon2 = peripheral.wrap("right")
mon3 = peripheral.wrap("monitor_0")
speaker0 = peripheral.wrap("speaker_0")
speaker1 = peripheral.wrap("speaker_3")
alarmspeaker = peripheral.wrap("speaker_1")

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

local radial_rods_names = {
       "2x1", "3x1", "4x1",
"1x2", "2x2", "3x2", "4x2", "5x2",
"1x3", "2x3", "3x3", "4x3", "5x3",
"1x4", "2x4", "3x4", "4x4", "5x4",
       "2x5", "3x5", "4x5"
}

local positions = {
    {13, 3},  {18, 3}, {23, 3},
    {8, 7},   {13, 7}, {18, 7}, {23, 7}, {28, 7},
    {8, 11},  {13, 11}, {18, 11}, {23, 11}, {28, 11},
    {8, 15},  {13, 15}, {18, 15}, {23, 15}, {28, 15},
    {13, 19}, {18, 19}, {23, 19},
}

local control_rods = {
     100, 100, 100,
100, 100, 50, 100, 100,
100, 50, 50, 50, 100,
100, 100, 50, 100, 100,
     100, 100, 100
}

local rods_temps = {
    {
        1510, 1240, 1230,
        1300, 1570, 1230, 1380, 1500,
        1600, 1390, 1270, 1490, 1320,
        1350, 1270, 1510, 1480, 1570,
        1320, 1360, 1530
    },
    {
        1270, 1470, 1300,
        1490, 1240, 1350, 1290, 1530,
        1360, 1570, 1240, 1450, 1320,
        1500, 1560, 1250, 1300, 1330,
        1490, 1420, 1310
    },
    {
        1490, 1540, 1410,
        1580, 1300, 1420, 1600, 1380,
        1470, 1260, 1310, 1360, 1500,
        1220, 1590, 1400, 1550, 1260,
        1440, 1570, 1350
    },
    {
        1290, 1470, 1440,
        1300, 1380, 1310, 1490, 1280,
        1240, 1430, 1260, 1480, 1220,
        1550, 1500, 1270, 1460, 1320,
        1520, 1530, 1370
    },
    {
        1230, 1360, 1390,
        1250, 1280, 1490, 1310, 1580,
        1500, 1370, 1570, 1240, 1340,
        1420, 1530, 1330, 1590, 1400,
        1220, 1470, 1350
    }
}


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


local replacedColors = {
    colours.orange, colours.magenta, colours.lightBlue, colours.yellow, colours.lime, colours.pink, colours.cyan, colours.purple
}

for i = 1, 8 do
    term.setPaletteColor(replacedColors[i], colors[i])
end

mon3.setPaletteColor(colours.brown, 0x3D1C1C)
mon3.setPaletteColor(colours.green, 0x3D3D1C)
mon3.setPaletteColor(colours.lightBlue, 0x1C1C3D)

mon1.setPaletteColor(colours.brown, 0x3D1C1C) --7seg off
mon1.setPaletteColor(colours.blue, 0x0A6B0A) -- mode selector light
mon1.setPaletteColor(colours.green, 0x021702) 


temp_tolerance = 50 -- value in ˚C - temperature differential resolution, essentially

function getAverageTemp(vertical_pos)
    local tempSum = 0
    for i = 1, 21 do
        tempSum = tempSum + rods_temps[vertical_pos][i]
    end
    return tempSum / 21
end

-- colour setup for flashing stuff
mfdmenu = "checklists"

local mfd_warn_colours = {colours.grey, colours.red, colours.yellow}
local flashLoopClock = 0

mfdWarning = true

function flashLoop() -- function for flashing lights/buttons
    while true do
        if flashLoopClock == 0 then flashLoopClock = 1 else flashLoopClock = 0 end -- change clock state between 1 and 0 every cycle

        term.redirect(mon2)
        term.setCursorPos(10, 1)
        term.setTextColor(colours.white)
        if mfdmenu == "annunciators" then term.setBackgroundColor(colours.lightGrey) elseif mfdWarning then term.setBackgroundColor(mfd_warn_colours[flashLoopClock + 2]) else term.setBackgroundColor(mfd_warn_colours[1]) end -- flashing light when not selected is managed by flashLoop()
        term.write("WARN.")
        term.setBackgroundColor(colours.black)
        sleep(0.3)
    end
end

function mfdLoop() -- Manages the small side monitor - error messages and checklists
    mon2w, mon2h = mon2.getSize()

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
        if mfdmenu == "checklists" then term.setBackgroundColor(colours.lightGrey) else term.setBackgroundColor(colours.grey) end
        term.write("CLIST")
        term.setCursorPos(10, 1)
        if mfdmenu == "annunciators" then term.setBackgroundColor(colours.lightGrey) elseif mfdWarning then term.setBackgroundColor(mfd_warn_colours[flashLoopClock + 2]) else term.setBackgroundColor(mfd_warn_colours[1]) end -- flashing light when not selected is managed by flashLoop()
        term.write("WARN.")
        term.setCursorPos(18, 1)
        if mfdmenu == "autocontrol" then term.setBackgroundColor(colours.lightGrey) else term.setBackgroundColor(colours.grey) end
        term.write("AUTOC")
        term.setBackgroundColor(colours.black)
    end

    local function checkTopBar(x, y) -- check if top bar pressed
        if y == 1 and x >= 10 and x < 15 then
            mfdmenu = "annunciators"
            buttonPress()
        elseif y == 1 and x >= 18 and x < 23 then
            mfdmenu = "autocontrol"
            buttonPress()
        elseif y == 1 and x >= 2 and x < 7 then
            mfdmenu = "checklists"
            buttonPress()
        end
    end

    local function checklistMenu()
        printTopBar()
        local files = fs.list("checklists")
        for i = 1, #files do -- print checklists list
            file_chars = string.len((files[i]):gsub(".txt", ""))
            term.setCursorPos(mon2w/2 - 10, i + 2)
            term.setBackgroundColor(colours.grey)
            term.write("[                   ]")
            term.setCursorPos(mon2w/2 - file_chars/2, i+2)
            term.write((files[i]):gsub(".txt", ""))
            term.setBackgroundColor(colours.black)
        end
        local event, side, x, y = os.pullEvent("monitor_touch")
        checkTopBar(x, y) -- check for menu change
        if y > 2 and y < #files + 3 and x > mon2w/2 - 11 and x < mon2w/2 + 11 then -- check if monitor_touch is in the x axis boundary
            buttonPress()
            for i = 1, #files do
                if i == y - 2 then -- i (file #) matches y axis of button press
                    term.redirect(mon2)
                    printTopBar()
                    checklistFile = fs.open("checklists/"..files[i], "r")
                    checklistFileContents = checklistFile.readAll()
                    term.setCursorPos(1, 3)
                    write(checklistFileContents)
                    checklistFile.close()
                    local event, side, x, y = os.pullEvent("monitor_touch") -- "press any key to continue" except it's a key press
                    checkTopBar(x, y)
                end
            end
        end
    end

    local function mfdAnnunciators()
        printTopBar()
        local event, side, x, y = os.pullEvent("monitor_touch")
        checkTopBar(x, y) -- check for menu change
    end

    local function mfdAutocontrol()
        printTopBar()
        local event, side, x, y = os.pullEvent("monitor_touch")
        checkTopBar(x, y) -- check for menu change
    end

    while true do
        term.redirect(mon2)
        if mfdmenu == "checklists" then
            checklistMenu()
        elseif mfdmenu == "annunciators" then
            mfdAnnunciators()
        elseif mfdmenu == "autocontrol" then
            mfdAutocontrol()
        end
    end
end

function levelDisplay() -- Prints out the vertical gradient display
    -- Draw the box
    term.setCursorPos(2, 2)
    term.setBackgroundColor(colours.grey)
    term.setTextColor(colours.black)
    term.write("\x95")
    for i = 3, 21 do
        term.setCursorPos(2, i)
        term.write("\x95")
    end
    term.setCursorPos(2, 21)
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.grey)
    term.write("\x8A\x8F\x8F\x8F\x85")
    term.setCursorPos(6, 2)
    term.write("\x95")
    for i = 3, 20 do
        term.setCursorPos(6, i)
        term.write("\x95")
    end

    -- Level text on top
    term.setCursorPos(3, 2)
    term.setBackgroundColor(colours.grey)
    term.setTextColor(colours.white)
    term.write("LVL")
    term.setTextColor(colours.black)


    -- Get vertical slices average temperatures
    local vslices = {getAverageTemp(1), getAverageTemp(2), getAverageTemp(3), getAverageTemp(4), getAverageTemp(5)}
    -- Calculate average temperature of vertical slices
    local vslice_avg = (vslices[1] + vslices[2] + vslices[3] + vslices[4] + vslices[5])/5

    -- Draw axial temperature gradient
    for i = 1, 5 do
        local temp_difference = math.max(1, math.min(8, math.floor(((vslices[i] - vslice_avg + (temp_tolerance/2))/temp_tolerance)*8)+1))
        local colour = replacedColors[temp_difference]
        paintutils.drawFilledBox(3, (i*3), 5, (i*3)+2, colour)
        term.setCursorPos(4, (i*3)+1)
        term.write(string.format("%d", i))
    end

    -- Draw the "selected vertical slice" display on the bottom
    local color = term.getBackgroundColor()
    term.setTextColor(color)
    term.setBackgroundColor(colours.grey)
    term.setCursorPos(3, 18)
    term.write("\x83\x83\x83")

    -- This ensures the top bit above the "SEL" text is the same colour as the lowest part of the gradient
    term.setBackgroundColor(colours.lightGrey)
    term.setTextColor(colours.white)
    term.setCursorPos(3, 19)
    term.write("SEL")
    term.setCursorPos(3, 20)
    term.write(" "..string.format("%d", vertical_pos).." ")
    term.setTextColor(colours.black)
end

function resolutionSelector() -- Prints the resolution selector on the bottom of the radial gradient display
    term.setCursorPos(14, 23)
    term.setTextColor(colours.white)
    term.setBackgroundColor(colours.black)
    term.write("RES:       ")
    term.setCursorPos(19, 23)
    term.write(string.format("%d", temp_tolerance))
    term.setCursorPos(23, 23)
    term.setBackgroundColor(colours.grey)
    term.write(" + ")
    term.setCursorPos(10, 23)
    term.write(" - ")
end

function printTempDisplay(vertical_slice) -- Prints out the radial temperature gradient display
    local average_temp = getAverageTemp(vertical_pos)

    local function drawBorder(pos1, pos2)
        term.setCursorPos(pos1-1, pos2-1)
        term.setBackgroundColor(colours.grey)
        term.setTextColor(colours.black)
        term.write("\x97\x83\x83\x83")
        term.setCursorPos(pos1-1, pos2)
        term.write("\x95")
        term.setCursorPos(pos1-1, pos2+1)
        term.write("\x95")
        term.setBackgroundColor(colours.black)
        term.setTextColor(colours.grey)
        term.setCursorPos(pos1+3, pos2-1)
        term.write("\x94")
        term.setCursorPos(pos1+3, pos2)
        term.write("\x95")
        term.setCursorPos(pos1+3, pos2+1)
        term.write("\x95")
        term.setCursorPos(pos1-1, pos2+2)
        term.setBackgroundColor(colours.black)
        term.setTextColor(colours.grey)
        term.write("\x8A\x8F\x8F\x8F\x85")
    end

    for i, pos in ipairs(positions) do

        -- Pallete Colour YELLOW COLOUR GETS CHANGED !
        local temp_difference = math.max(1, math.min(8, math.floor(((rods_temps[vertical_slice][i] - average_temp + (temp_tolerance/2))/temp_tolerance)*8)+1))
        
        local colour = replacedColors[temp_difference]

        drawBorder(pos[1], pos[2])

        term.setTextColor(colours.black)
        term.setBackgroundColor(colour)
    
        -- Write rod position
        term.setCursorPos(pos[1], pos[2])
        term.write(radial_rods_names[i])
    
        -- Write temperature (temperature in 10s ˚C)
        term.setCursorPos(pos[1], pos[2] + 1)
        term.write(string.format("%d", (rods_temps[vertical_slice][i] / 10)))
    end

    drawBorder(8, 19)

    paintutils.drawFilledBox(8, 19, 10, 20, colours.lightGrey)
    term.setCursorPos(8, 19)
    term.setTextColor(colours.white)
    term.write("_\x18_")
    term.setCursorPos(9, 20)
    term.write("\x19")
end

function printControlRodDisplay() -- Prints the control rod display

    local function drawBorder(pos1, pos2)
        term.setCursorPos(pos1-1, pos2-1)
        term.setBackgroundColor(colours.grey)
        term.setTextColor(colours.black)
        term.write("\x97\x83\x83\x83")
        term.setCursorPos(pos1-1, pos2)
        term.write("\x95")
        term.setCursorPos(pos1-1, pos2+1)
        term.write("\x95")
        term.setBackgroundColor(colours.black)
        term.setTextColor(colours.grey)
        term.setCursorPos(pos1+3, pos2-1)
        term.write("\x94")
        term.setCursorPos(pos1+3, pos2)
        term.write("\x95")
        term.setCursorPos(pos1+3, pos2+1)
        term.write("\x95")
        term.setCursorPos(pos1-1, pos2+2)
        term.setBackgroundColor(colours.black)
        term.setTextColor(colours.grey)
        term.write("\x8A\x8F\x8F\x8F\x85")
    end

    local rods_sum = 0

    for i, pos in ipairs(positions) do
        drawBorder(pos[1]+28, pos[2])

        -- Write rod position
        term.setTextColor(colours.white)
        term.setBackgroundColor(colours.grey)
        term.setCursorPos(pos[1]+28, pos[2])
        term.write(radial_rods_names[i])
        term.setTextColor(colours.black)
        term.setBackgroundColor(colours.lightGrey)
        term.setCursorPos(pos[1]+28, pos[2]+1) term.write("   ") term.setCursorPos(pos[1]+28, pos[2]+1)
        if control_rods[i] == 100 then term.setBackgroundColor(colours.red) elseif control_rods[i] == 0 then term.setBackgroundColor(colours.green) end
        term.write(string.format("%d", control_rods[i]))
        rods_sum = rods_sum + control_rods[i]
    end

    -- average rod position in the bottom left
    local average_position = rods_sum / 21
    drawBorder(36, 19)
    term.setCursorPos(36, 19)
    term.setBackgroundColor(colours.grey)
    term.setTextColor(colours.white)
    term.write("AVG")
    term.setBackgroundColor(colours.lightGrey)
    term.setTextColor(colours.black)
    term.setCursorPos(36, 20) term.write("   ") term.setCursorPos(36, 20)
    term.write(string.format("%d", average_position))
end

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
    ["f"] = {"\x9c\x8c\x84", "\x99\x8c ", "\x85  "}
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

function reactorInstruments() -- APRM, IRM, SRM, period monitoring, control mode
    paintutils.drawBox(63, 2, 83, 6, colours.grey)
    term.setCursorPos(68, 2)
    term.setBackgroundColor(colours.black)
    term.write(" APRM [%] ")
    sevenSeg(8888, 6, 65, 3)

    paintutils.drawBox(86, 2, 106, 6, colours.grey)
    term.setCursorPos(89, 2)
    term.setBackgroundColor(colours.black)
    term.write(" GEN LOAD [MW] ")
    sevenSeg(8888, 6, 88, 3)

    paintutils.drawBox(63, 8, 83, 12, colours.grey)
    term.setCursorPos(66, 8)
    term.setBackgroundColor(colours.black)
    term.write(" PERIOD [sec] ")
    sevenSeg(8888, 6, 65, 9)

    paintutils.drawBox(86, 8, 106, 12, colours.grey)
    term.setCursorPos(91, 8)
    term.setBackgroundColor(colours.black)
    term.write(" CTRL MODE ")
    paintutils.drawFilledBox(87, 9, 92, 11, colours.green) -- SRM
    term.setCursorPos(88, 10)
    term.setTextColor(colours.white)
    term.write("SRM")
    paintutils.drawFilledBox(93, 9, 99, 11, colours.blue) -- IRM
    for i = 1, 3 do -- Draw the "borders" between the light blocks
        term.setTextColor(colours.black)
        term.setCursorPos(93, i + 8)
        term.write("\x95")
        local bg_color = term.getBackgroundColor()
        term.setBackgroundColor(term.getTextColor())
        term.setTextColor(bg_color)
        term.setCursorPos(99, i + 8)
        term.write("\x95")
        term.setBackgroundColor(bg_color)
    end
    term.setCursorPos(95, 10)
    term.setTextColor(colours.white)
    term.write("IRM")
    paintutils.drawFilledBox(100, 9, 105, 11, colours.green) -- RUN
    term.setCursorPos(102, 10)
    term.setTextColor(colours.white)
    term.write("RUN")
end

function printAnnunciators() -- Prints and updates the annunciators on the top monitor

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
        mon3.write("                  ")
        mon3.setCursorPos(x + 9 - (nameLength/2), y)
        mon3.write(name)

        -- switch color and write the bottom border part (2nd line)
        mon3.setTextColor(mon3.getBackgroundColor())
        mon3.setBackgroundColor(colours.black)
        mon3.setCursorPos(x, y+1)
        mon3.write("\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F\x8F")
    end

    -- annunciators:
    annunciator(2,  6,  "LOW PERIOD", false, 1)
    annunciator(2,  8,  "HIGH THERMAL POWER", false, 1)
    annunciator(2,  10, "LOW THERMAL POWER", false, 2)
    annunciator(21, 6,  "TEMP IMBALANCE", true, 1)
    annunciator(21, 8,  "HALF TRIP", false, 1)
    annunciator(21, 10, "REACTOR TRIP", true, 1)
    annunciator(41, 6,  "HIGH WATER LVL", false, 1)
    annunciator(41, 8,  "LOW WATER LEVEL", true, 1)
    annunciator(41, 10, "EXPOSED RODS", true, 1)
    annunciator(60, 6,  "HIGH RPV PRESSURE", false, 1)
    annunciator(60, 8,  "LOW RPV PRESSURE", true, 1)
    annunciator(60, 10, "SCRAM BYPASS", true, 3)
end

vertical_pos = 1
function printLoop() -- Main print/update loop
    while true do
        term.redirect(mon1)
        printControlRodDisplay()
        printTempDisplay(vertical_pos)
        levelDisplay()
        resolutionSelector()
        reactorInstruments()

        printAnnunciators()
        sleep(2)
    end
end

function interactLoop() -- Button interactions

    local function buttonPress()
        speaker0.playSound("custom:smallalarm1", 0.5, 2)
        speaker1.playSound("minecraft:block.lever.click", 0.5, 1.5)
    end

    while true do
        local event, side, x, y = os.pullEvent("monitor_touch")
        local function checkTouched(pos1, pos2, pos3, pos4, x, y)
            if x >= pos1 and x <= pos3 and y >= pos2 and y <= pos4 then 
                buttonPress()
                return true
            else
                return false
            end
        end

        if checkTouched(23, 23, 25, 23, x, y) then -- Increase resolution
            temp_tolerance = math.min(200, temp_tolerance + 10)
            term.redirect(mon1)
            printTempDisplay(vertical_pos)
            levelDisplay()
            resolutionSelector()
        end

        if checkTouched(10, 23, 12, 23, x, y) then -- Decrease resolution
            temp_tolerance = math.max(10, temp_tolerance - 10)
            term.redirect(mon1)
            printTempDisplay(vertical_pos)
            levelDisplay()
            resolutionSelector()
        end

        if checkTouched(8, 20, 10, 20, x, y) then -- Increase vertical slice
            vertical_pos = math.min(5, vertical_pos + 1)
            term.redirect(mon1)
            printTempDisplay(vertical_pos)
            levelDisplay()
        end

        if checkTouched(8, 19, 10, 19, x, y) then -- Decrease vertical slice
            vertical_pos = math.max(1, vertical_pos - 1)
            term.redirect(mon1)
            printTempDisplay(vertical_pos)
            levelDisplay()
        end
    end
end

function graphing()
    term.redirect(pc_term)
    shell.run("term_graphs.lua")
end

function main()
    while true do
        parallel.waitForAny(printLoop, interactLoop, mfdLoop, flashLoop)
    end
end

parallel.waitForAll(main, graphing)

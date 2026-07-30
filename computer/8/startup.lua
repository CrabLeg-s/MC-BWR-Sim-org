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

-- comm_manager

os.loadAPI("comm_manager.lua")


local positions = {
    {17, 3}, {20, 3}, {23, 3}, {26, 3},

    {14, 5}, {17, 5}, {20, 5}, {23, 5}, {26, 5}, {29, 5},

    {11, 7}, {14, 7}, {17, 7}, {20, 7}, {23, 7}, {26, 7}, {29, 7}, {32, 7},

    {8, 9},  {11, 9}, {14, 9}, {17, 9}, {20, 9}, {23, 9}, {26, 9}, {29, 9}, {32, 9}, {35, 9},

    {8, 11}, {11, 11}, {14, 11}, {17, 11}, {20, 11}, {23, 11}, {26, 11}, {29, 11}, {32, 11}, {35, 11},

    {8, 13}, {11, 13}, {14, 13}, {17, 13}, {20, 13}, {23, 13}, {26, 13}, {29, 13}, {32, 13}, {35, 13},

    {8, 15}, {11, 15}, {14, 15}, {17, 15}, {20, 15}, {23, 15}, {26, 15}, {29, 15}, {32, 15}, {35, 15},

    {11, 17}, {14, 17}, {17, 17}, {20, 17}, {23, 17}, {26, 17}, {29, 17}, {32, 17},

    {14, 19}, {17, 19}, {20, 19}, {23, 19}, {26, 19}, {29, 19},

    {17, 21}, {20, 21}, {23, 21}, {26, 21},
}


local control_rods = {
    -- Row 1 (4 values)
    42, 87, 19, 63,

    -- Row 2 (6 values)
    75, 8, 94, 21, 56, 38,

    -- Row 3 (8 values)
    61, 12, 100, 47, 29, 5, 73, 90,

    -- Row 4 (10 values)
    14, 76, 25, 88, 6, 51, 33, 92, 40, 17,

    -- Row 5 (10 values)
    3, 99, 45, 68, 24, 83, 11, 36, 57, 71,

    -- Row 6 (10 values)
    95, 28, 62, 7, 84, 50, 13, 100, 41, 20,

    -- Row 7 (10 values)
    31, 77, 46, 9, 66, 34, 89, 55, 23, 80,

    -- Row 8 (8 values)
    4, 70, 48, 26, 99, 15, 64, 39,

    -- Row 9 (6 values)
    53, 10, 97, 30, 85, 2,

    -- Row 10 (4 values)
    22, 93, 60, 16,
}

local rods_temps = {
    {
        1387, 1421, 1473, 1356,          -- Row 1 (4)
        1305, 1482, 1376, 1410, 1369, 1450,   -- Row 2 (6)
        1392, 1318, 1478, 1425, 1360, 1444, 1333, 1481,   -- Row 3 (8)
        1357, 1462, 1405, 1374, 1490, 1321, 1440, 1386, 1472, 1314,   -- Row 4 (10)
        1339, 1408, 1455, 1370, 1422, 1365, 1488, 1347, 1419, 1395,   -- Row 5 (10)
        1470, 1351, 1403, 1380, 1445, 1327, 1468, 1342, 1412, 1368,   -- Row 6 (10)
        1397, 1453, 1378, 1428, 1340, 1461, 1336, 1406, 1389, 1477,   -- Row 7 (10)
        1362, 1431, 1345, 1401, 1375, 1458, 1329, 1417,              -- Row 8 (8)
        1382, 1466, 1359, 1423, 1371, 1490,                           -- Row 9 (6)
        1405, 1478, 1367, 1439                                      -- Row 10 (4)
    },
    {
        1401, 1353, 1469, 1386,
        1325, 1440, 1378, 1490, 1352, 1410,
        1475, 1330, 1408, 1369, 1451, 1382, 1426, 1497,
        1347, 1415, 1374, 1459, 1329, 1463, 1391, 1405, 1470, 1362,
        1384, 1427, 1356, 1468, 1399, 1412, 1345, 1481, 1375, 1438,
        1367, 1452, 1403, 1339, 1474, 1386, 1421, 1358, 1444, 1392,
        1416, 1335, 1471, 1380, 1455, 1347, 1406, 1369, 1433, 1372,
        1419, 1351, 1460, 1388, 1435, 1326, 1448, 1377,
        1390, 1458, 1336, 1423, 1371, 1487,
        1409, 1364, 1440, 1382
    },
    {
        1367, 1435, 1380, 1472,
        1350, 1408, 1465, 1327, 1442, 1385,
        1412, 1339, 1451, 1378, 1426, 1361, 1480, 1345,
        1393, 1447, 1369, 1418, 1334, 1477, 1386, 1405, 1450, 1362,
        1420, 1348, 1463, 1375, 1409, 1356, 1481, 1391, 1417, 1368,
        1455, 1337, 1403, 1384, 1428, 1369, 1470, 1342, 1410, 1376,
        1389, 1453, 1365, 1412, 1338, 1466, 1372, 1407, 1431, 1351,
        1384, 1472, 1349, 1406, 1370, 1459, 1335, 1415,
        1362, 1429, 1387, 1460, 1345, 1409,
        1378, 1451, 1367, 1413
    },
    {
        1355, 1418, 1372, 1447,
        1329, 1405, 1381, 1472, 1337, 1426,
        1369, 1458, 1345, 1401, 1375, 1463, 1392, 1410,
        1351, 1439, 1386, 1468, 1338, 1412, 1379, 1455, 1342, 1406,
        1365, 1470, 1382, 1427, 1356, 1444, 1391, 1419, 1368, 1452,
        1335, 1403, 1387, 1461, 1348, 1417, 1369, 1441, 1395, 1420,
        1354, 1475, 1380, 1411, 1362, 1459, 1339, 1407, 1378, 1446,
        1392, 1365, 1428, 1347, 1405, 1384, 1451, 1373,
        1416, 1368, 1435, 1349, 1409, 1371,
        1457, 1386, 1412, 1364
    },
    {
        1380, 1442, 1357, 1471,
        1369, 1403, 1386, 1450, 1329, 1417,
        1365, 1472, 1391, 1337, 1410, 1380, 1453, 1367,
        1420, 1350, 1445, 1378, 1468, 1335, 1406, 1384, 1459, 1372,
        1408, 1363, 1470, 1385, 1415, 1349, 1430, 1376, 1451, 1369,
        1427, 1339, 1405, 1389, 1460, 1371, 1412, 1365, 1447, 1382,
        1403, 1378, 1455, 1364, 1417, 1336, 1440, 1387, 1421, 1358,
        1370, 1452, 1345, 1410, 1367, 1435, 1381, 1406,
        1379, 1446, 1361, 1415, 1383, 1457,
        1369, 1420, 1375, 1448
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





local input = 0
local setpoints = {100, 10} -- APRM, Balancer tolerance

function mfdLoop() -- Manages the small side monitor
    mon2w, mon2h = mon2.getSize()

    local function buttonPress()
        speaker0.playSound("custom:smallalarm1", 0.5, 2)
        speaker1.playSound("minecraft:block.lever.click", 0.5, 1.5)
    end

    local function printTopBar()
        term.clear()
        paintutils.drawFilledBox(1, 1, mon2w, 1, colours.grey)
        term.setTextColor(colours.white)
        term.setCursorPos(1, 1)
        term.write("       |       |       |         ")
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
        if mfdmenu == "autocontrolpid" then term.setBackgroundColor(colours.lightGrey) else term.setBackgroundColor(colours.grey) end
        term.write("A.PID")
        term.setCursorPos(26, 1)
        if mfdmenu == "autocontrolset" then term.setBackgroundColor(colours.lightGrey) else term.setBackgroundColor(colours.grey) end
        term.write("A.SET")
        term.setBackgroundColor(colours.black)
    end

    local function checkTopBar(x, y, side) -- check if top bar pressed
        if side == "right" then
            if y == 1 and x >= 10 and x < 15 then
                mfdmenu = "annunciators"
                buttonPress()
            elseif y == 1 and x >= 18 and x < 23 then
                mfdmenu = "autocontrolpid"
                buttonPress()
            elseif y == 1 and x >= 2 and x < 7 then
                mfdmenu = "checklists"
                buttonPress()
            end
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
        checkTopBar(x, y, side) -- check for menu change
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
                    checkTopBar(x, y, side)
                end
            end
        end
    end

    local function mfdAnnunciators()
        printTopBar()
        local warnings = {"MODE MISMATCH", "IPR LVL MISMATCH"}
        for i = 1, #warnings do -- print checklists list
            str_chars = string.len(warnings[i])
            term.setCursorPos(mon2w/2 - 10, i + 2)
            term.setBackgroundColor(colours.grey)
            term.write("[                   ]")
            term.setCursorPos(mon2w/2 - str_chars/2, i+2)
            term.write(warnings[i])
            term.setBackgroundColor(colours.black)
        end
        local event, side, x, y = os.pullEvent("monitor_touch")
        checkTopBar(x, y, side) -- check for menu change
    end

    local function mfdAutocontrolPID()
        printTopBar()

        -- KEYPAD --
        local keypad = { 
        {7, 8, 9},
        {4, 5, 6},
        {1, 2, 3},
        {"\x11", 0, ","}
        }

        for row = 1, #keypad do 
            for column = 1, #keypad[row] do
                term.setBackgroundColor(colours.grey)
                term.setCursorPos(column*3 - 1, row*2 + 1)
                term.write("  ")
                term.setBackgroundColor(colours.black)
                term.setTextColor(colours.grey)
                term.write("\x95")

                if row == 1 then
                    term.setCursorPos(column*3 - 1, row*2)
                    term.setTextColor(colours.black)
                    term.setBackgroundColor(colours.grey)
                    term.write("\x8F\x8F")
                    term.setBackgroundColor(colours.black)
                    term.setTextColor(colours.grey)
                    term.write("\x90")
                end

                term.setCursorPos(column*3 - 1, row*2 + 2)
                if row < 4 then
                    term.setBackgroundColor(colours.grey)
                    term.setTextColor(colours.black)
                    term.write("\x8C\x8C")
                    term.setTextColor(colours.grey)
                    term.setBackgroundColor(colours.black)
                    term.write("\x91")
                else
                    term.setBackgroundColor(colours.black)
                    term.setTextColor(colours.grey)
                    term.write("\x83\x83\x81")
                end
                term.setBackgroundColor(colours.grey)
                term.setTextColor(colours.white)

                term.setCursorPos(column*3, row*2 + 1)
                term.write(tostring(keypad[row][column]))
            end 
        end
        -- KEYPAD --

        local boxes = 4
        term.setCursorPos(11, 3)
        term.setTextColor(colours.lightGrey)
        term.setBackgroundColor(colours.black)
        term.write("--\x10")

        local setpoint = comm_manager.getPID("APRM.txt", 1)

        for i = 1, boxes do 
            if i == 1 then
            else
                term.setBackgroundColor(colours.grey)
                term.setTextColor(colours.lightGrey)
                term.setCursorPos(11, i*2 + 1)
                if i == 2 then
                    term.write(" P ")
                elseif i == 3 then
                    term.write(" I ")
                elseif i == 4 then
                    term.write(" D ")
                end
            end
            
            --number displays
            if i == 1 then 
                val = input 
            elseif i > 1 then 
                val = comm_manager.getPID("APRM.txt", i - 1) 
                if val - math.floor(val) == 0 then
                    val = tostring(math.floor(val))
                end
            end 

           


            term.setCursorPos(mon2w - 21, i*2)
            term.setBackgroundColor(colours.grey)
            term.setTextColor(colours.black)
            if i == 1 then for i = 1, 10 do term.write("\x8F") end else
                for i = 1, 10 do term.write("\x8C") end
            end
            term.setCursorPos(mon2w - 21, i*2 + 1)
            term.setBackgroundColor(colours.grey)
            term.setTextColor(colours.white)
            term.write("          ")
            term.setCursorPos(mon2w - 20, i*2+1)
            term.setBackgroundColor(colours.black)
            term.setTextColor(colours.green)
            term.write(tostring(val))
            for i = 1, 8 - #tostring(val) do
                term.write(" ")
            end
            term.setBackgroundColor(colours.black)
            term.setTextColor(colours.grey)
            if i == boxes then term.setCursorPos(mon2w - 21, i*2+ 2)
                for i = 1, 10 do term.write("\x83") end
            end
        end

        local files = fs.list("setpoints") -- Change this to read the network attached disk
        for i = 1, #files do 
            file_chars = string.len((files[i]):gsub(".txt", ""))
            term.setCursorPos(mon2w - 10, i*2)
            term.setBackgroundColor(colours.grey)
            term.setTextColor(colours.black)
            if i == 1 then for i = 1, 10 do term.write("\x8F") end else
                for i = 1, 10 do term.write("\x8C") end
            end
            term.setCursorPos(mon2w - 10, i*2 + 1)
            term.setBackgroundColor(colours.grey)
            term.setTextColor(colours.white)
            term.write("          ")
            term.setCursorPos(mon2w - 9, i*2+1)
            term.write((files[i]):gsub(".txt", ""))
            term.setBackgroundColor(colours.black)
            term.setTextColor(colours.grey)
            if i == #files then term.setCursorPos(mon2w - 10, i*2+ 2)
                for i = 1, 10 do term.write("\x83") end
            end
        end
        local event, side, x, y = os.pullEvent("monitor_touch")
        checkTopBar(x, y, side) -- check for menu change
        

        -- Button presses handler vvv
        if side == "right" then

            if x > 10 and x < 14 then
                if y == 5 then -- P
                    local value = tonumber(input)
                    if value ~= nil then
                        buttonPress()
                        comm_manager.sendPID("APRM.txt", 1, value)
                    end
                elseif y == 7 then -- I
                    local value = tonumber(input)
                    if value ~= nil then
                        buttonPress()
                        comm_manager.sendPID("APRM.txt", 2, value)
                    end
                elseif y == 9 then -- D
                    local value = tonumber(input)
                    if value ~= nil then
                        buttonPress()
                        comm_manager.sendPID("APRM.txt", 3, value)
                    end
                end
            end

            local keypadButtons = {
                {7, 8, 9},
                {4, 5, 6},
                {1, 2, 3},
                {"return", 0, "."},
            }

            local buttonPressed = 0
            local column = 0
            function checkxAxis(row)
                if x > 1 and x < 5 then
                    column = 1
                    buttonPress()
                elseif x > 4 and x < 8 then
                    column = 2
                    buttonPress()
                elseif x > 7 and x < 11 then
                    column = 3
                    buttonPress()
                end

                if keypadButtons[row][column] == "return" then
                    input = input:sub(1, -2)
                elseif x > 1 and x < 11 and #tostring(input) < 8 then
                    input = input..keypadButtons[row][column]
                end
            end
            if y > 2 and y < 5 then
                checkxAxis(1)
            elseif y > 4 and y < 7 then
                checkxAxis(2)
            elseif y > 6 and y < 9 then
                checkxAxis(3)
            elseif y > 8 and y < 11 then
                checkxAxis(4)
            end
        end 
    end

    while true do
        term.redirect(mon2)
        if mfdmenu == "checklists" then
            checklistMenu()
        elseif mfdmenu == "annunciators" then
            mfdAnnunciators()
        elseif mfdmenu == "autocontrolpid" then
            mfdAutocontrolPID()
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
    term.setCursorPos(6, 21)
    term.setTextColor(colours.grey)
    term.setBackgroundColor(colours.black)
    term.write("\x95")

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
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.white)
    term.setCursorPos(3, 19)
    term.write("SEL")
    term.setCursorPos(3, 20)
    term.setBackgroundColor(colours.green)
    term.write(" "..string.format("%d", vertical_pos).." ")
    term.setTextColor(colours.black)
end

function resolutionSelector() -- Prints the resolution selector on the bottom of the radial gradient display
    term.setCursorPos(18, 23)
    term.setTextColor(colours.white)
    term.setBackgroundColor(colours.black)
    term.write("RES:       ")
    term.setCursorPos(23, 23)
    term.write(string.format("%d", temp_tolerance))
    term.setCursorPos(27, 23)
    term.setBackgroundColor(colours.grey)
    term.write(" + ")
    term.setCursorPos(14, 23)
    term.write(" - ")
end

function printTempDisplay(vertical_slice) -- Prints out the radial temperature gradient display
    local average_temp = getAverageTemp(vertical_pos)

    local function drawBorder(pos1, pos2, color)
        term.setCursorPos(pos1-1, pos2-1)
        term.setBackgroundColor(color)
        term.setTextColor(colours.black)
        term.write("\x83\x83")
        term.setBackgroundColor(colours.black)
        term.setTextColor(color)
        term.write("\x94")
        term.setCursorPos(pos1-1, pos2)
        term.setBackgroundColor(color)
        term.setTextColor(colours.black)
        term.write("  ")
        term.setBackgroundColor(colours.black)
        term.setTextColor(color)
        term.write("\x95")
    end

    for i, pos in ipairs(positions) do

        -- Pallete Colour YELLOW COLOUR GETS CHANGED !
        local temp_difference = math.max(1, math.min(8, math.floor(((rods_temps[vertical_slice][i] - average_temp + (temp_tolerance/2))/temp_tolerance)*8)+1))
        
        local colour = replacedColors[temp_difference]

        drawBorder(pos[1], pos[2], colour)

        term.setTextColor(colours.black)
        term.setBackgroundColor(colour)
    
        -- Write rod position
    
        -- Write temperature (temperature in 10s ˚C)
        term.setCursorPos(pos[1]-1, pos[2])
        term.write(string.format("%d", (math.abs(rods_temps[vertical_slice][i] - average_temp)/10)))
    end

    -- select up arrow down arrow border
    term.setCursorPos(2, 22)
    term.setBackgroundColor(colours.grey)
    term.setTextColor(colours.black)
    term.write("\x95")

    term.setCursorPos(2, 23)
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.grey)
    term.write("\x8A\x8F\x8F\x8F\x85")
    term.setCursorPos(6, 22)
    term.write("\x95")


    -- up down arrows
    paintutils.drawFilledBox(3, 20, 5, 22, colours.black)
    term.setCursorPos(3, 21)
    term.setTextColor(colours.white)
    term.write("_\x18_")
    term.setCursorPos(4, 22)
    term.write("\x19")
end

function printControlRodDisplay() -- Prints the control rod display

    local function drawBorder(pos1, pos2, color)
        term.setCursorPos(pos1-1, pos2-1)
        term.setBackgroundColor(color)
        term.setTextColor(colours.black)
        term.write("\x83\x83")
        term.setBackgroundColor(colours.black)
        term.setTextColor(color)
        term.write("\x94")
        term.setCursorPos(pos1+1, pos2)
        term.write("\x95")
        term.setBackgroundColor(color)
        term.setTextColor(colours.black)
    end

    local rods_sum = 0

    for i, pos in ipairs(positions) do
        -- Write rod position
        term.setTextColor(colours.black)
        term.setBackgroundColor(colours.lightGrey)
        term.setCursorPos(pos[1]+32, pos[2]) term.write("  ") 
        if control_rods[i] == 100 then 
            drawBorder(pos[1]+33, pos[2], colours.red)
            term.setCursorPos(pos[1]+32, pos[2])
            term.setBackgroundColor(colours.red) 
            term.write("XX")
        elseif control_rods[i] == 0 then 
            drawBorder(pos[1]+33, pos[2], colours.green)
            term.setCursorPos(pos[1]+32, pos[2])
            term.setBackgroundColor(colours.green) 
            term.write("IN")
        else
            drawBorder(pos[1]+33, pos[2], colours.lightGrey)
            term.setCursorPos(pos[1]+32, pos[2])
            term.write(string.format("%d", control_rods[i]))
        end
        rods_sum = rods_sum + control_rods[i]
    end

    -- average rod position in the bottom left
    local average_position = rods_sum / 76
    term.setCursorPos(41, 19)
    term.write("\x83\x83\x83")
    term.setTextColor(term.getBackgroundColor())
    term.setBackgroundColor(colours.black)
    term.write("\x94")
    term.setCursorPos(41, 20)
    term.setBackgroundColor(colours.lightGrey)
    term.setTextColor(colours.black)
    term.write("AVG")
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.lightGrey)
    term.write("\x95")
    term.setBackgroundColor(colours.lightGrey)
    term.setTextColor(colours.black)
    term.setCursorPos(41, 21) term.write("   ") term.setCursorPos(41, 21)
    term.write(string.format("%d", average_position))
    term.setCursorPos(44, 21)
    term.setTextColor(term.getBackgroundColor())
    term.setBackgroundColor(colours.black)
    term.write("\x95")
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

function reactorInstruments() -- APRM, IRM, SRM, period monitoring, control mode, coordinates
    --horizontal coordinates (X)
    term.setCursorPos(8, 1)
    term.setBackgroundColor(colours.black)
    term.write("1  2  3  4  5  6  7  8  9  0")

    term.setCursorPos(41, 1)
    term.write("1  2  3  4  5  6  7  8  9  0")

    --vertical coordinates (Y)

    for i = 1, 9 do
        term.setCursorPos(38, 1 + (i*2))
        term.write(tostring(i))
    end
    term.setCursorPos(38, 1 + (10*2))
    term.write("0")


    paintutils.drawBox(71, 2, 91, 6, colours.grey)
    term.setCursorPos(76, 2)
    term.setBackgroundColor(colours.black)
    term.write(" APRM [%] ")
    sevenSeg(8888, 6, 73, 3)

    paintutils.drawBox(94, 2, 114, 6, colours.grey)
    term.setCursorPos(97, 2)
    term.setBackgroundColor(colours.black)
    term.write(" GEN LOAD [MW] ")
    sevenSeg(8888, 6, 96, 3)

    paintutils.drawBox(71, 8, 91, 12, colours.grey)
    term.setCursorPos(74, 8)
    term.setBackgroundColor(colours.black)
    term.write(" PERIOD [sec] ")
    sevenSeg(8888, 6, 73, 9)

    paintutils.drawBox(94, 8, 114, 12, colours.grey)
    term.setCursorPos(99, 8)
    term.setBackgroundColor(colours.black)
    term.write(" CTRL MODE ")
    paintutils.drawFilledBox(95, 9, 100, 11, colours.green) -- SRM
    term.setCursorPos(96, 10)
    term.setTextColor(colours.white)
    term.write("SRM")
    paintutils.drawFilledBox(101, 9, 107, 11, colours.blue) -- IRM
    for i = 1, 3 do -- Draw the "borders" between the light blocks
        term.setTextColor(colours.black)
        term.setCursorPos(101, i + 8)
        term.write("\x95")
        local bg_color = term.getBackgroundColor()
        term.setBackgroundColor(term.getTextColor())
        term.setTextColor(bg_color)
        term.setCursorPos(107, i + 8)
        term.write("\x95")
        term.setBackgroundColor(bg_color)
    end
    term.setCursorPos(103, 10)
    term.setTextColor(colours.white)
    term.write("IRM")
    paintutils.drawFilledBox(108, 9, 113, 11, colours.green) -- RUN
    term.setCursorPos(110, 10)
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
    annunciator(2,  2,  "A1", false, 1)
    annunciator(2,  4,  "B1", false, 1)
    annunciator(2,  6,  "C1", false, 1)
    annunciator(2,  8,  "D1", false, 1)
    annunciator(2,  10, "E1", false, 2)
    annunciator(21, 2,  "A2", false, 1)
    annunciator(21, 4,  "B2", false, 1)
    annunciator(21, 6,  "C2", false, 1)
    annunciator(21, 8,  "D2", false, 1)
    annunciator(21, 10, "E2", false, 1)
    annunciator(41, 2,  "A3", false, 1)
    annunciator(41, 4,  "B3", false, 1)
    annunciator(41, 6,  "C3", false, 1)
    annunciator(41, 8,  "D3", false, 1)
    annunciator(41, 10, "E3", false, 1)
    annunciator(60, 2,  "A4", false, 1)
    annunciator(60, 4,  "B4", false, 1)
    annunciator(60, 6,  "C4", false, 1)
    annunciator(60, 8,  "D4", false, 1)
    annunciator(60, 10, "E4", false, 1)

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

        if checkTouched(27, 23, 29, 23, x, y) then -- Increase resolution
            temp_tolerance = math.min(200, temp_tolerance + 10)
            term.redirect(mon1)
            printTempDisplay(vertical_pos)
            levelDisplay()
            resolutionSelector()
        end

        if checkTouched(14, 23, 16, 23, x, y) then -- Decrease resolution
            temp_tolerance = math.max(10, temp_tolerance - 10)
            term.redirect(mon1)
            printTempDisplay(vertical_pos)
            levelDisplay()
            resolutionSelector()
        end

        if checkTouched(3, 21, 5, 21, x, y) then -- Increase vertical slice
            vertical_pos = math.min(5, vertical_pos + 1)
            term.redirect(mon1)
            printTempDisplay(vertical_pos)
            levelDisplay()
        end

        if checkTouched(3, 22, 5, 22, x, y) then -- Decrease vertical slice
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

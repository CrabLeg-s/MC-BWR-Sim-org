selected = false

local speaker = peripheral.wrap("speaker_11")

local function buttonPress()
    --speaker0.playSound("custom:smallalarm1", 0.5, 3)
    speaker.playSound("minecraft:block.lever.click", 0.5, 2)
end

resolution = 1 -- 1 -> scale 1-100, 2 -> scale 1-200 etc...
time_multiplier = 1 -- 1 -> 20 seconds for cycle
pause = false

vertical_offset = 0
horizontal_offset = 0

local graphTitles = {
    {17, 1, colours.red, "RPM [n]"},
    {17, 2, colours.green, "BYPASS [kg/s]"},
    {34, 1, colours.blue, "HP INFLOW [kg/s]"},
    {34, 2, colours.cyan, "MAIN PRS [10kPa]"},
}

function drawVolume()
	paintutils.drawBox(26,1,47,1,colors.lightGray)
	local width = math.floor(21 * (volume / 3) + 0.5)-1
	if not (width == -1) then
		paintutils.drawBox(26,1,27+width,1,colors.white)
	end
	if volume < 0.6 then
		term.setCursorPos(27+width+2,1)
		term.setBackgroundColor(colors.lightGray)
		term.setTextColor(colors.white)
	else
		term.setCursorPos(27+width-3-(volume == 3 and 1 or 0),1)
		term.setBackgroundColor(colors.white)
		term.setTextColor(colors.black)
	end
	term.write(math.floor(100 * (volume / 3) + 0.5) .. "%")
	term.setBackgroundColor(colours.black)
	term.setTextColor(colours.white)
end

function topBar()
    local w, h = term.getSize()
    -- OS level bar (windows)

    term.setCursorPos(1, 1)
	paintutils.drawFilledBox(1, 1, 25, 1, colours.grey)
	paintutils.drawFilledBox(47, 1, w, 1, colours.grey)
    drawVolume()
    term.setTextColor(colours.white)
	term.setBackgroundColor(colours.lightGrey)
	term.setCursorPos(2, 1)
	term.write("->")
	term.setCursorPos(5, 1)
	term.write(" LOGS ")
	term.setCursorPos(12, 1)
	term.write(" GRPH ")
	term.setCursorPos(19, 1)
	term.write(" JKBX ")


    -- Program level bar
    paintutils.drawFilledBox(1, 2, w, 3, colours.lightBlue)
    term.setCursorPos(1, 2)
    term.setTextColor(colours.black)
    term.write(" TIKTEK | CO2")
    term.setCursorPos(1, 3)
    term.write(" CRABOS 4.0")
    term.setBackgroundColor(colours.black)
    for i = 1, #graphTitles do
        term.setCursorPos(graphTitles[i][1], graphTitles[i][2] + 1)
        term.setTextColor(graphTitles[i][3])
        term.setBackgroundColor(colours.lightBlue)
        term.write("\x8F")
        term.setBackgroundColor(colours.lightBlue)
        term.setTextColor(colours.white)
        term.write(" "..graphTitles[i][4])
    end
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.white)
    term.setCursorPos(1, 4)
    term.write(" \x19  |   |   |   |   \x19   |   |   |   |   \x19") 
    if #tostring(resolution * 100 + (horizontal_offset * resolution)) > 3 then
        term.setCursorPos(41 - #tostring(resolution * 100 + (horizontal_offset * resolution)), 4)
    end
    term.write(resolution * 100 + (horizontal_offset * resolution))
    term.setCursorPos(22, 4)
    term.write(resolution * 50 + (horizontal_offset * resolution))
    term.setCursorPos(3, 4)
    term.write(horizontal_offset * resolution)
end

function timeBar()
    local w, h = term.getSize()
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.white)
    term.setCursorPos(1, 5)
    term.write("0")

    for i = 6, h, 3 do
        term.setCursorPos(1, i + 1)
        term.write("\xAF")
    end
end

function sideBar()
    local w, h = term.getSize()
    paintutils.drawFilledBox(w - 6, 4, w, h, colours.grey)

    term.setCursorPos(w - 5, 5)
    term.write("XAXIS")

    term.setCursorPos(w - 5, 6)
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.green)
    term.write("     ")
    local len1 = tostring(resolution * 100)
    local len2 = #len1
    term.setCursorPos(w - 3 - math.floor(len2 / 2), 6)
    term.write(tostring(resolution * 100))

    term.setBackgroundColor(colours.lightGrey)
    term.setTextColor(colours.white)
    term.setCursorPos(w - 5, 7)
    term.write(" \xAB")
    term.setCursorPos(w - 2, 7)
    term.write("\xBB ")
    term.setBackgroundColor(colours.grey)

    term.setCursorPos(w - 5, 9)
    term.write("YAXIS")

    term.setCursorPos(w - 5, 10)
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.green)
    term.write("     ")
    local len1 = tostring(time_multiplier * 20)
    local len2 = #len1
    term.setCursorPos(w - 3 - math.floor(len2 / 2), 10)
    term.write(tostring(time_multiplier * 20))

    term.setBackgroundColor(colours.lightGrey)
    term.setTextColor(colours.white)
    term.setCursorPos(w - 5, 11)
    term.write(" \xAB")
    term.setCursorPos(w - 2, 11)
    term.write("\xBB ")


    term.setCursorPos(w - 5, 13)
    term.setTextColor(colours.grey)
    term.write("__")
    term.setTextColor(colours.white)
    term.write("\x1E")
    term.setTextColor(colours.grey)
    term.write("__")
    term.setBackgroundColor(colours.lightGrey)
    term.setTextColor(colours.white)
    term.setCursorPos(w - 5, 14)
    term.write(" \xAB")
    term.setCursorPos(w - 2, 14)
    term.write("\xBB ")
    term.setCursorPos(w - 5, 15)
    term.setTextColor(colours.grey)
    term.write("\xAF\xAF")
    term.setTextColor(colours.white)
    term.write("\x1F")
    term.setTextColor(colours.grey)
    term.write("\xAF\xAF")



    local colour = 0
    if pause then colour = colours.green else colour = colours.red end
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.green)
    term.setCursorPos(w - 5, 18)
    realtime = textutils.formatTime(time, true)
    if #realtime == 4 then write("0") end
    term.write(realtime)
    term.setCursorPos(w - 5, 19)
    term.setTextColor(colours.white)
    term.setBackgroundColor(colour)
    if pause then term.write(" RUN ") else term.write("PAUSE") end

    term.setBackgroundColor(colours.black)
end

local raw_graphs = {{}, {}, {}, {}}

local graphs = {{}, {}, {}, {}}

for i = 1, 10 do
    raw_graphs[1][i] = 0
    raw_graphs[2][i] = 0
    raw_graphs[3][i] = 0
    raw_graphs[4][i] = 0
end

for i = 1, 10 do
    graphs[1][i] = 0
    graphs[2][i] = 0
    graphs[3][i] = 0
    graphs[4][i] = 0
end

local function updateGraphs()
    latesttime = time
    for i = 1, #raw_graphs, 1 do
        for j = 1, #raw_graphs[i] - 1, 1 do
            graphs[i][j] = raw_graphs[i][j]
        end
    end
end

local function addHistory(id, value)
    table.insert(raw_graphs[id], 1, value) -- insert at the start
    while #raw_graphs[id] > (20 * 21) do
      table.remove(raw_graphs[id]) -- remove the oldest value at the end
    end
    if pause == false then
        updateGraphs()
    end
end

function printGraphs()
    for j = 1, #graphs, 1 do

        local bitMap = {
            [0] = { [0] = 1,  [1] = 2  },
            [1] = { [0] = 4,  [1] = 8  },
            [2] = { [0] = 16, [1] = 32 },
        }

        local char_set = {
            "\x80","\x81","\x82","\x83","\x84","\x85","\x86","\x87",
            "\x88","\x89","\x8A","\x8B","\x8C","\x8D","\x8E","\x8F",
            "\x90","\x91","\x92","\x93","\x94","\x95","\x96","\x97",
            "\x98","\x99","\x9A","\x9B","\x9C","\x9D","\x9E","\x9F"
        }

        local function binaryTranslate(data)
            local output = {}

            for i = 1, #data do
                local startValue = data[i - 1] or data[i]
                local endValue = data[i]

                local step = startValue < endValue and 1 or -1

                for value = startValue, endValue, step do
                    grid_x = math.floor((value - 1) / 2) + 1
                    grid_y = math.floor((i - 1) / 3) + 1

                    pixel_x = (math.floor(value) - 1) % 2
                    pixel_y = (i - 1) % 3

                    local bit = bitMap[pixel_y][pixel_x]

                    local key = grid_x .. "," .. grid_y

                    if not output[key] then
                        output[key] = {
                            grid_x = grid_x,
                            grid_y = grid_y,
                            litBits = {}
                        }
                    end

                    output[key].litBits[bit] = true
                end
            end

            local pixelarray = {}

            for _, cell in pairs(output) do
                local rawValue = 0
                for bit, _ in pairs(cell.litBits) do
                    rawValue = rawValue + bit
                end

                local charIndex, inverted

                if rawValue >= 32 then
                    local flipped = 0
                    for _, b in ipairs({1, 2, 4, 8, 16, 32}) do
                        if not cell.litBits[b] then
                            flipped = flipped + b
                        end
                    end
                    charIndex = flipped % 32
                    inverted = true
                else
                    charIndex = rawValue
                    inverted = false
                end

                pixelarray[#pixelarray + 1] = {
                    cell.grid_x,   -- [1] character x
                    cell.grid_y,   -- [2] character y
                    charIndex, -- [3] binary counter value (0–31)
                    inverted,  -- [4] colours inverted?
                }
            end

            return pixelarray
        end

        local raw_history = graphs[j]
        local history = {}
        local max_entries = 60

        for a = 1 + vertical_offset, #raw_history - 10, (1 * time_multiplier) do
            if #history >= max_entries then break end
            adjusted_val = (((raw_history[a]) * 0.4 + (2*resolution)) - ((horizontal_offset+2)*resolution*0.4))/resolution * 2

            if adjusted_val < 4 then adjusted_val = 4
            elseif adjusted_val > 86 then adjusted_val = 86 end

            table.insert(history, adjusted_val) -- inserts the values into "history"
        end

        local translated = binaryTranslate(history)

        for i = 1, #translated do
            
            term.setBackgroundColor(colours.black)
            term.setTextColor(graphTitles[j][3])
            term.setCursorPos(translated[i][1], translated[i][2] + 4)
            local function flipColours()
                term.setBackgroundColor(term.getTextColor())
                term.setTextColor(colours.black)
            end
            local function unflipColours()
                term.setTextColor(term.getBackgroundColor())
                term.setBackgroundColor(colours.black)
            end
    
            if translated[i][4] then flipColours() end
            term.write(char_set[translated[i][3] + 1])
            if translated[i][4] then unflipColours() end

            local posx, posy = term.getCursorPos()
            local increment = time_multiplier
            if posy == 6 or posy == 11 or posy == 16 then
                term.setCursorPos(21, posy + 1)
                term.setTextColor(colours.grey)
               
                adjustedtime = (latesttime - (vertical_offset/60) -(i*time_multiplier*0.02))%24

                term.write(textutils.formatTime(adjustedtime, true)) 
            end
        end
    end
end

-- COMM SERVER FETCH
local modem = peripheral.find("modem") or error("No modem attached", 0)
modem.open(2)

function updateValues()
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
            rpm = state.rpm or 0
            addHistory(1, rpm)
            steam_flow = state.turbine_steam_inflow or 0
            addHistory(3, steam_flow)
            bypass_flow = math.abs(state.bypass_flow)
            addHistory(2, bypass_flow)
            steam_pressure = state.msl_pressure / 10
            addHistory(4, steam_pressure)
            sleep(1)
        end
    end
end

function main() 
    while true do
        time = os.time()

        if _G.selected == "graphs" then
            term.clear()
            topBar()
            timeBar()
            sideBar()
            printGraphs()
            sleep(0.2)
        else
            sleep(0)
        end
    end
end

function handleClick(x, y)
    local w, h = term.getSize()
    
    if x >= 46 and x <= 50 and y > 16 and y < 19 then -- pause/run
        buttonPress()
        if pause then pause = false else pause = true end
    elseif x > w - 6 and x < w - 3 then -- left
        if y == 6 then -- scale
            if resolution <= 1 then
                local x = resolution * 50 + (horizontal_offset * resolution)
                resolution = math.max(0.125, resolution / 2)
                horizontal_offset = (x/resolution) - 50
            else
                local x = resolution * 50 + (horizontal_offset * resolution)
                resolution = math.max(1, resolution - 1)
                horizontal_offset = (x/resolution) - 50
            end
            buttonPress()

        elseif y == 10 then -- speed
            time_multiplier = math.max(1, time_multiplier - 1)
            buttonPress()
        end
    elseif x > w - 3 and x < w then -- right
        if y == 6 then -- scale
            if resolution < 1 then
                local x = resolution * 50 + (horizontal_offset * resolution)
                resolution = resolution * 2
                horizontal_offset = (x/resolution) - 50
            else
                local x = resolution * 50 + (horizontal_offset * resolution)
                resolution = math.min(40, resolution + 1)
                horizontal_offset = (x/resolution) - 50
            end
            buttonPress()
        elseif y == 10 then -- speed
            time_multiplier = math.min(100, time_multiplier + 1)
            buttonPress()
        end
    end

    if x >= w - 5 and x <= w - 1 then
        if y == 12 then -- up
            vertical_offset = math.max(0, vertical_offset - 5)
            buttonPress()
        elseif y == 14 then -- down
            vertical_offset = math.min(400, vertical_offset + 5)
            buttonPress()
        end
    end
    if x >= w - 5 and x <= w - 4 and y == 13 then -- left
        horizontal_offset = horizontal_offset - 5
        buttonPress()
    end
    if x >= w - 2 and x <= w - 1 and y == 13 then -- right
        horizontal_offset = horizontal_offset + 5
        buttonPress()
    end

    term.clear()
    topBar()
    timeBar()
    sideBar()
    printGraphs()
end

function clickHandle()
    local w, h = term.getSize(pc_term)
    local held = false
    local heldButton, heldX, heldY
    local timerId = nil

    local function isAutoclickRegion(x, y, w, h)
        return x > w - 6 and y > 3 and y < h - 4
    end

    while true do
        local event, p1, p2, p3 = os.pullEvent()

        if event == "mouse_click" and _G.selected == "graphs" then
            heldButton, heldX, heldY = p1, p2, p3
            -- fire immediately
            handleClick(p2, p3 - 1)
            -- start initial delay timer
            if isAutoclickRegion(heldX, heldY, w, h) then
                held = true
                initialDelay = true
                timerId = os.startTimer(0.2)
            else
                held = false
                timerId = nil
            end

        elseif event == "mouse_up" then
            held = false

        elseif event == "timer" and p1 == timerId then
            if held then
                handleClick(heldX, heldY - 1)
                initialDelay = false 
                timerId = os.startTimer(0.02) -- repeat after initial delay
            end
        end
    end
end

parallel.waitForAny(main, clickHandle, updateValues)
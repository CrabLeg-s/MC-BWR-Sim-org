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

popupActive = false
waiting_for_input = false
state = {}
scroll = 0
variable_clicked = nil
entry_name_new = nil
entry_key_new = nil

local drive = peripheral.wrap("drive_0") 
local mount = drive.getMountPath()
local path = mount .. "/variable_names.json"
local var_names_file = fs.open(path, "r")
var_names = textutils.unserialiseJSON(var_names_file.readAll()) or {}
var_names_file.close()

local var_lookup = {}

for _, var in ipairs(var_names) do
    var_lookup[var.key] = var.name
end

_G.graph_titles = {}
_G.raw_graphs = {{}, {}, {}, {}} -- global for bot integration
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

function saveGraphSettings()
    local file = fs.open("graph_titles.txt", "w")
    file.write(textutils.serialise(graph_titles))
    file.close()
end

function loadGraphSettings()
    local file = fs.open("graph_titles.txt", "r")
    _G.graph_titles = textutils.unserialise(file.readAll()) or {}
    file.close()
end

loadGraphSettings()

function drawVolume()
	paintutils.drawBox(33,1,47,1,colors.lightGray)
	local width = math.floor(14 * (volume / 3) + 0.5)-1
	if not (width == -1) then
		paintutils.drawBox(33,1,34+width,1,colors.white)
	end
	if volume < 0.6 then
		term.setCursorPos(34+width+2,1)
		term.setBackgroundColor(colors.lightGray)
		term.setTextColor(colors.white)
	else
		term.setCursorPos(34+width-3-(volume == 3 and 1 or 0),1)
		term.setBackgroundColor(colors.white)
		term.setTextColor(colors.black)
	end
	term.write(math.floor(100 * (volume / 3) + 0.5) .. "%")
	term.setBackgroundColor(colours.black)
	term.setTextColor(colours.white)
end

function topBar()
    local w, h = term.getSize()

    -- OS level bar
    term.setCursorPos(1, 1)
	paintutils.drawFilledBox(1, 1, 32, 1, colours.grey)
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
    term.setCursorPos(26, 1)
    term.write(" DBOT ")


    -- Program level bar
    paintutils.drawFilledBox(1, 2, w, 3, colours.lightBlue)
    term.setCursorPos(1, 2)
    term.setTextColor(colours.black)
    term.write(" TIKTEK | CO2")
    term.setCursorPos(1, 3)
    term.write(" CRABOS 4.0")
    term.setBackgroundColor(colours.black)
    for i = 1, #graph_titles do
        term.setCursorPos(graph_titles[i][1], graph_titles[i][2] + 1)
        term.setTextColor(graph_titles[i][3])
        term.setBackgroundColor(colours.lightBlue)
        term.write("\x8F")
        term.setBackgroundColor(colours.lightBlue)
        term.setTextColor(colours.white)
        term.write(" "..graph_titles[i][4])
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
            term.setTextColor(graph_titles[j][3])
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
        local _, _, channel, _, message = os.pullEvent("modem_message")

        if channel == 2 then
            for pair in string.gmatch(message, "[^;]+") do
                local key, value = string.match(pair, "([^:]+):([^:]+)")
                if key and value then
                    state[key] = tonumber(value) or value
                end
            end
            

            for i = 1, 4 do
                local key = graph_titles[i][5]
                local value = state[key] or 0
                addHistory(i, value)
            end
            sleep(1)
        end
    end
end

local function modifyEntryPopup()
    local w, h = term.getSize(pc_term)
    paintutils.drawFilledBox(10,6,w - 10,h - 1, colours.lightGrey)

    local entry_name = graph_titles[modifiedValue][4]
    local entry_key = tostring(graph_titles[modifiedValue][5])

    if not entry_name_new then
        entry_name_new = entry_name
        entry_key_new = entry_key
    end

    term.setTextColor(colours.white)

    if not waiting_for_input then
        paintutils.drawFilledBox(11, 7, w - 11, 8, colours.grey)
        term.setCursorPos(w/2 - #entry_name_new/2, 7)
        term.write(entry_name_new)
        term.setCursorPos(w/2 - #entry_key_new/2, 8)
        term.write(entry_key_new)
    elseif variable_clicked then
        -- Build a sorted list of entries
        local entries = {}

        for key in pairs(state) do
            if string.sub(key, 1, 6) ~= "input_" then
                table.insert(entries, {
                    key = key,
                    name = var_lookup[key] or key
                })
            end
        end

        table.sort(entries, function(a, b)
            return string.lower(a.name) < string.lower(b.name)
        end)

        local selected = entries[variable_clicked]

        if selected then
            entry_name_new = selected.name
            entry_key_new = selected.key
        end

        waiting_for_input = false
        variable_clicked = nil
    else
        -- Build a sorted list of entries
        local entries = {}

        for key in pairs(state) do
            if string.sub(key, 1, 6) ~= "input_" then
                table.insert(entries, {
                    key = key,
                    name = var_lookup[key] or key
                })
            end
        end

        table.sort(entries, function(a, b)
            return string.lower(a.name) < string.lower(b.name)
        end)

        -- Draw visible entries
        local visible = math.min(10, #entries - scroll)

        for i = 1, visible do
            local entry = entries[i + scroll]

            term.setCursorPos(11, i + 6)
            term.write(entry.name)
        end
    end


    term.setBackgroundColor(colours.red)
    term.setCursorPos(16, h - 2)
    term.write("[CANCEL]")
    term.setBackgroundColor(colours.green)
    term.setCursorPos(w - 20, h - 2)
    term.write("[OK]")
    term.setBackgroundColor(colours.black)
end

function handleClick(x, y)
    local w, h = term.getSize()
    
    if popupActive == false then
        if x >= 46 and x <= 50 and y > 16 and y < 19 then -- pause/run
            buttonPress()
            if pause then pause = false else pause = true end
        elseif x > w - 6 and x < w - 3 then -- left
            if y == 6 then -- scale
                if resolution <= 1 then
                    local x = (50 + horizontal_offset) * resolution
                    resolution = math.max(0.125, resolution / 2)
                    horizontal_offset = (x/resolution) - 50
                else
                    local x = (50 + horizontal_offset) * resolution
                    resolution = math.max(1, resolution - 1)
                    horizontal_offset = (x/resolution) - 50
                end

                if math.abs(horizontal_offset) < 1e-5 then
                    horizontal_offset = 0
                end

                buttonPress()

            elseif y == 10 then -- speed
                time_multiplier = math.max(1, time_multiplier - 1)
                buttonPress()
            end
        elseif x > w - 3 and x < w then -- right
            if y == 6 then -- scale
                if resolution < 1 then
                    local x = (50 + horizontal_offset) * resolution
                    resolution = resolution * 2
                    horizontal_offset = (x/resolution) - 50
                else
                    local x = (50 + horizontal_offset) * resolution
                    resolution = math.min(40, resolution + 1)
                    horizontal_offset = (x/resolution) - 50
                end

                if math.abs(horizontal_offset) < 1e-5 then
                    horizontal_offset = 0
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

        if y == 1 then
            if x > 16 and x < 33 then
                popupActive = true
                scroll = 0
                modifiedValue = 1
                -- top left
                modifyEntryPopup()
                buttonPress()
            elseif x > 33 then
                popupActive = true
                scroll = 0
                modifiedValue = 3
                -- top right
                modifyEntryPopup()
                buttonPress()
            end
        elseif y == 2 then
            if x > 16 and x < 33 then
                popupActive = true
                scroll = 0
                modifiedValue = 2
                -- bottom left
                modifyEntryPopup()
                buttonPress()
            elseif x > 33 then
                popupActive = true
                scroll = 0
                modifiedValue = 4
                -- bottom right
                modifyEntryPopup()
                buttonPress()
            end
        end
    else -- popup active
        if y == 6 and not waiting_for_input then
            waiting_for_input = true
            buttonPress()
        elseif y == h - 3 and x > 15 and x < 24 then -- cancel
            popupActive = false
            waiting_for_input = false
            variable_clicked = nil
            entry_name_new = nil
            buttonPress()
        elseif y == h - 3 and x < w - 16 and x > w - 21 then -- ok
            popupActive = false
            waiting_for_input = false

            graph_titles[modifiedValue][4] = entry_name_new
            graph_titles[modifiedValue][5] = entry_key_new

            saveGraphSettings()

            entry_key_new = nil
            entry_name_new = nil

            buttonPress()
        elseif waiting_for_input and y > 5 and y < h - 3 then
            variable_clicked = y - 5 + scroll
            buttonPress()
            --sleep(0.1)
        end
    end

    if popupActive == false then
        term.clear()
        topBar()
        timeBar()
        sideBar()
        printGraphs()
    end
end

function clickHandle()
    local w, h = term.getSize(pc_term)
    local held = false
    local heldButton, heldX, heldY
    local timerId = nil

    local function isAutoclickRegion(x, y, w, h)
        return x > w - 6 and y > 3 and y < h - 3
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

function scrollHandle()
    while true do
        local maxScroll = -10


        for key, value in pairs(state) do
            if string.sub(key, 1, 6) == "input_" then
                -- do nothing i guess
            else
                maxScroll = maxScroll + 1
            end
        end

        local event, dir = os.pullEvent("mouse_scroll")

        if dir == 1 then
            scroll = math.max(0, (math.min(scroll + 1, maxScroll)))
        else
            scroll = math.max(scroll - 1, 0)
        end

        if popupActive then
            modifyEntryPopup()
        end
    end
end

function main() 
    while true do
        time = os.time()

        if _G.selected == "graphs" then
            if popupActive then
                modifyEntryPopup()
                sleep(0.2)
            else 
                term.clear()
                topBar()
                timeBar()
                sideBar()
                printGraphs()
                sleep(0.2)
            end
        else
            sleep(0)
        end
    end
end

parallel.waitForAny(main, clickHandle, updateValues, scrollHandle)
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

function topBar()
    local w, h = term.getSize()
    -- OS level bar (windows)

    term.setCursorPos(1, 1)
    term.setTextColor(colours.lightGrey)
    term.write(" \xAE | LOGS | GRPH")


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

local raw_graphs = {{}, {}, {}, {}}

local graphs = {{}, {}, {}, {}}

for i = 1, 10 do
    raw_graphs[1][i] = {0, 0}
    raw_graphs[2][i] = {0, 0}
    raw_graphs[3][i] = {0, 0}
    raw_graphs[4][i] = {0, 0}
end

for i = 1, 10 do
    graphs[1][i] = {0, 0}
    graphs[2][i] = {0, 0}
    graphs[3][i] = {0, 0}
    graphs[4][i] = {0, 0}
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

local function addHistory(id, value, decimal)
    local values = {value, decimal}
    table.insert(raw_graphs[id], 1, values) -- insert at the start
    while #raw_graphs[id] > (20 * 21) do
      table.remove(raw_graphs[id]) -- remove the oldest value at the end
    end
    if pause == false then
        updateGraphs()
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
            local val = math.floor(rpm)
            local decimal = math.floor((rpm - val) * 2)
            addHistory(1, val, decimal)
            steam_flow = state.turbine_steam_inflow or 0
            local val = math.floor(steam_flow)
            local decimal = math.floor((steam_flow - val) * 2)
            addHistory(3, val, decimal)
            bypass_flow = math.abs(state.bypass_flow)
            local val = math.floor(bypass_flow)
            local decimal = math.floor((bypass_flow - val) * 2)
            addHistory(2, val, decimal)
            steam_pressure = state.msl_pressure / 10
            local val = math.floor(steam_pressure)
            local decimal = math.floor((steam_pressure - val) * 2)
            addHistory(4, val, decimal)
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

function printGraphs()
    for j = 1, #graphs, 1 do

        local raw_history = graphs[j]
        local history = {}
        local max_entries = 20

        for a = 1 + vertical_offset, #raw_history - 10, (1 * time_multiplier) do
            if #history >= max_entries then break end
            full_value = (((raw_history[a][1] + raw_history[a][2] / 2) * 0.4 + (2*resolution)) - ((horizontal_offset+2)*resolution*0.4))/resolution

            local val = math.floor(full_value) 
            local decimal = math.floor(((full_value) - val) * 2)

            if val < 2 then val = 2 decimal = 0
            elseif val > 43 then val = 43 decimal = 1 end

            values = {val, decimal}

            table.insert(history, values) -- inserts the values into "history"
        end

        for i = 1, #history - 1 do
            term.setCursorPos(history[i][1], i + 4)
            term.setBackgroundColor(colours.black)
            term.setTextColor(graphTitles[j][3])
            local function flipColours()
                term.setBackgroundColor(term.getTextColor())
                term.setTextColor(colours.black)
            end
            local function unflipColours()
                term.setTextColor(term.getBackgroundColor())
                term.setBackgroundColor(colours.black)
            end
    
            -- FIRST LINE
            if i == 1 then
                term.write("\x1F")

            -- History i + 1 is +1 or -1
            elseif (history[i + 1][1] == history[i][1]) or (history[i + 1][1] == history[i][1] + 1 and history[i + 1][2] == 0 and history[i][2] == 1) or (history[i + 1][1] == history[i][1] - 1 and history[i + 1][2] == 1 and history[i][2] == 0) then
                if history[i][2] == 1 then  -- right side
                    flipColours()
                    term.write("\x95")
                    unflipColours()
                else                        -- left side
                    term.write("\x95")
                end
    
            -- History i + 1 is -1, decimal is equal
            elseif (history[i + 1][1] == history[i][1] + 1 and history[i + 1][2] == history[i][2]) then
                if history[i][2] == 0 then -- both left
                    flipColours()
                    term.write("\x96")
                    unflipColours()
                else -- both right
                    term.write("\x82")
                    term.write("\x94")
                end
    
            -- History i + 1 is +1, decimal is equal
            elseif (history[i + 1][1] == history[i][1] - 1 and history[i + 1][2] == history[i][2]) then
                if history[i][2] == 0 then -- both left
                    local x,y = term.getCursorPos()
                    term.setCursorPos(x - 1, y + 1)
                    flipColours()
                    term.write("\x97")
                    unflipColours()
                    term.write("\x81")
                else -- both right
                    term.write("\x96")
                end
    
            -- History i + 1 is +2 or more
            elseif (history[i + 1][1] >= history[i][1] + 1) then
                if history[i][2] == 0 then
                    term.write("\x89")
                else
                    term.write("\x83")
                end
                local historyDiff = (history[i + 1][1]) - (history[i][1] + 2)
                for i = 0, historyDiff do
                    term.write("\x8C")
                end
                term.write("\x90")
            
            -- History i + 1 is -2 or more
            elseif (history[i + 1][1] <= history[i][1] - 1) then
                local historyDiff = (history[i][1] - history[i + 1][1] - 2)
                local x,y = term.getCursorPos()
                term.setCursorPos(x - historyDiff - 2, y + 1)
                flipColours()
                term.write("\x9F")
                unflipColours()
                for i = 0, historyDiff do
                    term.write("\x8C")
                end
                if history[i][2] == 0 then
                    term.write("\x81")
                else
                    term.write("\x86")
                end
            end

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
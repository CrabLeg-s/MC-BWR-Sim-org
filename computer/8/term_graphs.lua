term.clear()
term.setCursorPos(1,1)
mon1 = peripheral.wrap("top")
pc_term = term.redirect(mon1)

speaker0 = peripheral.wrap("speaker_0")
speaker1 = peripheral.wrap("speaker_3")

local function buttonPress()
    speaker0.playSound("custom:smallalarm1", 0.5, 3)
    speaker1.playSound("minecraft:block.lever.click", 0.5, 1.5)
end

resolution = 1 -- 1 -> scale 1-100, 2 -> scale 1-200 etc...
time_multiplier = 1 -- 1 -> 15 seconds for cycle
pause = false

local graphTitles = {
    {20, 1, colours.red, "APR"},
    {20, 2, colours.green, "PERIOD"},
    {30, 1, colours.blue, "GEN LOAD"},
    {30, 2, colours.cyan, "SIN X"},
}

function topBar()
    local w, h = term.getSize()
    paintutils.drawFilledBox(1, 1, w, 2, colours.lightBlue)
    term.setCursorPos(1, 1)
    term.setTextColor(colours.black)
    term.write(" TIKTEK | CO2")
    term.setCursorPos(1, 2)
    term.write(" CRABOS 4.0")
    term.setBackgroundColor(colours.black)
    for i = 1, #graphTitles do
        term.setCursorPos(graphTitles[i][1], graphTitles[i][2])
        term.setTextColor(graphTitles[i][3])
        term.setBackgroundColor(colours.lightBlue)
        term.write("\x8F")
        term.setBackgroundColor(colours.lightBlue)
        term.setTextColor(colours.white)
        term.write(" "..graphTitles[i][4])
    end
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.white)
    term.setCursorPos(1, 3)
    term.write(" 0   |   |   |   |   |    |   |   |   | ")
    term.write(resolution * 100)
    term.setCursorPos(22, 3)
    term.write(resolution * 50)
end

function timeBar()
    local w, h = term.getSize()
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.white)
    term.setCursorPos(1, 4)
    term.write("0")

    for i = 6, h, 3 do
        term.setCursorPos(1, i)
        term.write("-")
    end

    term.setCursorPos(1, h)
    term.write("x")
end

local raw_graphs = {{}, {}, {}}

local graphs = {{}, {}, {}}

for i = 1, 10 do
    raw_graphs[1][i] = {0, 0}
    raw_graphs[2][i] = {0, 0}
    raw_graphs[3][i] = {0, 0}
end

for i = 1, 10 do
    graphs[1][i] = {0, 0}
    graphs[2][i] = {0, 0}
    graphs[3][i] = {0, 0}
end

function sideBar()
    local w, h = term.getSize()
    paintutils.drawFilledBox(w - 6, 3, w, h, colours.grey)

    term.setCursorPos(w - 5, 4)
    term.write("XAXIS")

    term.setCursorPos(w - 5, 5)
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.green)
    term.write("     ")
    local len1 = tostring(resolution * 100)
    local len2 = #len1
    term.setCursorPos(w - 3 - math.floor(len2 / 2), 5)
    term.write(tostring(resolution * 100))

    term.setBackgroundColor(colours.lightGrey)
    term.setTextColor(colours.white)
    term.setCursorPos(w - 5, 6)
    term.write(" \xAB")
    term.setCursorPos(w - 2, 6)
    term.write("\xBB ")
    term.setBackgroundColor(colours.grey)

    term.setCursorPos(w - 5, 8)
    term.write("YAXIS")

    term.setCursorPos(w - 5, 9)
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.green)
    term.write("     ")
    local len1 = tostring(time_multiplier * 15)
    local len2 = #len1
    term.setCursorPos(w - 3 - math.floor(len2 / 2), 9)
    term.write(tostring(time_multiplier * 15))

    term.setBackgroundColor(colours.lightGrey)
    term.setTextColor(colours.white)
    term.setCursorPos(w - 5, 10)
    term.write(" \xAB")
    term.setCursorPos(w - 2, 10)
    term.write("\xBB ")

    local colour = 0
    if pause then colour = colours.green else colour = colours.red end
    term.setBackgroundColor(colour)
    term.setTextColor(colours.grey)
    term.setCursorPos(w - 5, 12)
    term.write("\x8F\x8F\x8F\x8F\x8F")
    term.setCursorPos(w - 5, 13)
    term.setTextColor(colours.white)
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
    while #raw_graphs[id] > (20 * 21 * 100) do
      table.remove(raw_graphs[id]) -- remove the oldest value at the end
    end
    if pause == false then
        updateGraphs()
    end
end

i = 0.002
j = 0.005
k = 0.001
x = 0
z = 2.1
w = 4.2
-- sine wave for testing
function wave()
    if x > 6.283185 then x = 0 end
    x = x + i
    local y = (math.sin(x) + 1) * 500

    local val = math.floor(y)
    local decimal = math.floor((y - val) * 2)
    addHistory(1, val, decimal)
end

function wave2()
    if z > 6.283185 then z = 0 end
    z = z + j
    local y = (math.sin(z) + 1) * 50

    local val = math.floor(y)
    local decimal = math.floor((y - val) * 2)
    addHistory(2, val, decimal)
end

function wave3()
    if w > 6.283185 then w = 0 end
    w = w + k
    local y = (math.sin(w) + 1) * 50

    local val = math.floor(y)
    local decimal = math.floor((y - val) * 2)
    addHistory(3, val, decimal)
end


function printGraphs()
    for j = 1, #graphs, 1 do

        local raw_history = graphs[j]
        local history = {}

        for a = 1, #raw_history - 10, (10 * time_multiplier) do
            full_value = (raw_history[a][1] + raw_history[a][2] / 2) / 100 * 42 + 2

            local val = math.floor(full_value / resolution) 
            local decimal = math.floor(((full_value / resolution) - val) * 2)

            if val < 2 then val = 2 decimal = 0
            elseif val > 43 then val = 43 decimal = 1 end

            values = {val, decimal}

            table.insert(history, values) -- inserts the values into "history"
        end

        for i = 1, #history - 1 do
            term.setCursorPos(history[i][1], i + 3)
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
                    term.setCursorPos(x - 1, y)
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
                term.setCursorPos(x - historyDiff - 2, y)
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
                term.setCursorPos(21, posy)
                term.setTextColor(colours.grey)
                if latesttime-(i*time_multiplier*0.02) < 0 then
                    adjustedtime = 24 + latesttime - (i*time_multiplier*0.02)
                else
                    adjustedtime = latesttime-(i*time_multiplier*0.02)
                end

                term.write(textutils.formatTime(adjustedtime, true)) -- "magic number" = 0.1 - sleep() delay => if sleep delay is 0.08, then 0.02
            end
        end
    end
end

function main() 
    while true do
        time = os.time()
        term.redirect(pc_term)
        term.clear()
        topBar()
        timeBar()
        sideBar()
        wave()
        wave2()
        wave3()
        printGraphs()
        sleep(0.08)
    end
end

function clickHandle()
    while true do
        local w, h = term.getSize(pc_term)
        local event, button, x, y = os.pullEvent("mouse_click")
        term.redirect(pc_term)
        if button == 1 then
            if x > w - 6 and x < w and y > 11 and y < 14 then -- pause/run
                buttonPress()
                if pause then pause = false else pause = true end
            elseif x > w - 6 and x < w - 3 then -- left
                if y == 6 then -- scale
                    resolution = math.max(1, resolution - 1)
                    buttonPress()
                elseif y == 10 then -- speed
                    time_multiplier = math.max(1, time_multiplier - 1)
                    buttonPress()
                end
            elseif x > w - 3 and x < w then -- right
                if y == 6 then -- scale
                    resolution = math.min(40, resolution + 1)
                    buttonPress()
                elseif y == 10 then -- speed
                    time_multiplier = math.min(100, time_multiplier + 1)
                    buttonPress()
                end
            end
        end
    end
end

parallel.waitForAny(main, clickHandle)
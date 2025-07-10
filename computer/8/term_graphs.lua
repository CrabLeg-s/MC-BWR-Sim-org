term.clear()
term.setCursorPos(1,1)
mon1 = peripheral.wrap("top")
pc_term = term.redirect(mon1)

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
    term.write("0   |   |   |   |   |   |   |   |   |   100")
end

function sideBar()
    local w, h = term.getSize()
    paintutils.drawFilledBox(w - 6, 3, w, h, colours.grey)
    term.setCursorPos(w - 4, 4)
    term.write("RES")
end

local graphs = {{}, {}, {}}

for i = 1, 17 do
    graphs[1][i] = {0, 0}
    graphs[2][i] = {0, 0}
    graphs[3][i] = {0, 0}
end

local function addHistory(id, value, decimal)
  values = {value, decimal}
  table.insert(graphs[id], values) -- inserts the value into "history"
  if #graphs[id] > 18 then -- if there's too many items in the table ...
    table.remove(graphs[id], 1) -- remove the oldest value
  end
end

i = 0.1
j = 0.05
k = 0.01
x = 0
z = 2.1
w = 4.2
-- sine wave for testing
function wave()
    if x > 6.283185 then x = 0 end
    x = x + i
    local y = math.sin(x) * 20 + 23

    local val = math.floor(y)
    local decimal = math.floor((y - val) * 2)
    addHistory(1, val, decimal)
end

function wave2()
    if z > 6.283185 then z = 0 end
    z = z + j
    local y = math.sin(z) * 20 + 23

    local val = math.floor(y)
    local decimal = math.floor((y - val) * 2)
    addHistory(2, val, decimal)
end

function wave3()
    if w > 6.283185 then w = 0 end
    w = w + k
    local y = math.sin(w) * 20 + 23

    local val = math.floor(y)
    local decimal = math.floor((y - val) * 2)
    addHistory(3, val, decimal)
end


function printGraphs()
    for j = 1, #graphs do
        local history = graphs[j]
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
    
            -- History i + 1 is +1 or -1
            if (history[i + 1][1] == history[i][1]) or (history[i + 1][1] == history[i][1] + 1 and history[i + 1][2] == 0 and history[i][2] == 1) or (history[i + 1][1] == history[i][1] - 1 and history[i + 1][2] == 1 and history[i][2] == 0) then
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
        end
    end
end

while true do
    term.redirect(pc_term)
    term.clear()
    topBar()
    sideBar()
    wave()
    wave2()
    wave3()

    printGraphs()
    sleep(0.01)
end
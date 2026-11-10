-- Discord bot interface

local modem = peripheral.wrap("right") or error("No modem attached", 0)
local speaker = peripheral.wrap("speaker_11")
local printer = peripheral.wrap("bottom")
modem.open(2)

waiting_for_input = false
message_background_index = true -- used for printing alternating background colours for discord messages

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

local function printTop()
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
    paintutils.drawFilledBox(1, 2, w, 3, colours.purple)
    term.setCursorPos(1, 2)
    term.setTextColor(colours.black)
    term.write(" TIKTEK | CO2  Discord Bot Interface")
    term.setCursorPos(1, 3)
    term.write(" CRABOS 4.0")
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.white)
end

local API = "http://127.0.0.1:8080"
local ID = os.getComputerID()
local name = "MAIN CONTROL ROOM"









local function writeToLog(msg)
    message_background_index = not message_background_index
    local path = "discord_log.txt"
 
    --read all lines and put them in a table
    local lines = {}
    if fs.exists(path) then
       local r = fs.open(path, "r")
       for l in r.readLine do
          table.insert(lines, l)
       end
       r.close()
    end
 
    --modify the specified line in the table
    table.insert(lines, 1, msg)
    while #lines > 104 do
        table.remove(lines) -- remove the oldest value at the end
    end
 
    --rewrite all lines
    local w = fs.open(path, "w")
    for _, l in ipairs(lines) do
       w.writeLine(l)
    end
    w.close()
end

local function fetchData(name, variable)
    while true do
        local _, _, channel, _, message = os.pullEvent("modem_message")

        if channel == 2 then
            local state = {}

            for pair in string.gmatch(message, "[^;]+") do
                local key, value = string.match(pair, "([^:]+):([^:]+)")

                if key and value then
                    state[key] = tonumber(value) or value
                end
            end

            local var = state[variable] or 0
            local str = ("Current "..name..": "..var)

            return str
        end
    end
end

local function receiveMessageLoop()
    while true do
        if waiting_for_input == false then
            local response = http.get(
                API .. "/next?computer=" .. ID
            )

            if response then

                local raw = response.readAll()
                response.close()

                local data = textutils.unserializeJSON(raw)

                if data.action == "ping" then
                    http.post(
                        API .. "/reply",
                        textutils.serializeJSON({
                            channelId = data.channelId,
                            timestamp = data.timestamp,
                            message = "pong"
                        }),
                        {
                            ["Content-Type"] = "application/json"
                        }
                    )

                elseif data.action == "get" then
                    local output = fetchData(data.name, data.variable)
                    http.post(
                        API .. "/reply",
                        textutils.serializeJSON({
                            channelId = data.channelId,
                            timestamp = data.timestamp,
                            message = output
                        }),
                        {
                            ["Content-Type"] = "application/json"
                        }
                    )

                elseif data.action == "logprint" then

                    local output = {}
                    local path = "log.txt"

                    if fs.exists(path) then
                        local r = fs.open(path, "r")
                    
                        while true do
                            local line = r.readLine()
                        
                            if line == nil then
                                break
                            end
                        
                            table.insert(output, 1, line)
                        end
                    
                        r.close()
                    end

                    local logContents = table.concat(output, "\n")

                    http.post(
                        API .. "/reply",
                        textutils.serializeJSON({
                            channelId = data.channelId,
                            timestamp = data.timestamp,
                            message = logContents,
                            type = "log"
                        }),
                        {
                            ["Content-Type"] = "application/json"
                        }
                    )

                elseif data.action == "graphs" then
                    local graphs = {}
                    for i = 1, 4 do
                        graphs[i] = {
                            key = _G.graph_titles[i][5],   -- state variable this graph tracks
                            values = _G.raw_graphs[i] or {} -- newest value first
                        }
                    end
                
                    http.post(
                        API .. "/reply",
                        textutils.serializeJSON({
                            channelId = data.channelId,
                            timestamp = data.timestamp,
                            graphs = graphs,
                            type = "graphs"
                        }),
                        {
                            ["Content-Type"] = "application/json"
                        }
                    )



                elseif data.action == "message" then
                    speaker.playSound("custom:ping")
                    writeToLog("[" .. data.author .. "] " .. data.message)
                end



            end

            sleep(1)
        end
        sleep(0.1)
    end
end








local function sendDiscordMessage(message)
    local sendError = true

    local data = {
        computer = ID,
        message = message,
        author = name
    }

    local response, err = http.post(
        API .. "/message",
        textutils.serializeJSON(data),
        {
            ["Content-Type"] = "application/json"
        }
    )

    if response then
        response.close()
        sendError = false -- message sent successfully
    end

    return sendError
end

local function sendMessageLoop()
    while true do
        local event, key =  os.pullEvent("key")
        if key == keys.enter and _G.selected == "bot_interface" then
            sleep(0.01) -- slight delay, wait for user to lift the enter key
            local x, y = term.getCursorPos()
            term.setCursorPos(1, y)
            term.clearLine()
            term.write("> ")

            waiting_for_input = true
            local message = read()
            waiting_for_input = false

            local sendError = sendDiscordMessage(message)
        end
    end
end






local function printLogFile() -- print from log file
    if _G.selected == "bot_interface" then
        term.clear()
        printTop()

        local path = "discord_log.txt"
        
        --read all lines and put them in a table
        local lines = {}
        if fs.exists(path) then
            local r = fs.open(path, "r")
            for l in r.readLine do
            table.insert(lines, l)
            end
            r.close()
        end

        local w, h = term.getSize()

        local wrappedLines = {}
        local lineBgs = {}

        for index, line in ipairs(lines) do
            local bg
            if message_background_index then
                bg = (index % 2 == 0) and colours.grey or colours.black
            else
                bg = (index % 2 == 0) and colours.black or colours.grey
            end
            if #line == 0 then
                table.insert(wrappedLines, "")
                table.insert(lineBgs, bg)
            else
                if #line <= w then
                    table.insert(wrappedLines, line)
                    table.insert(lineBgs, bg)
                else
                    local chunks = {}
                    local remaining = line
                
                    while #remaining > w do
                        local splitPos = remaining:sub(1, w):match(".*()%s")
                    
                        if not splitPos then
                            splitPos = w -- Word longer than terminal width
                        end
                    
                        table.insert(chunks, remaining:sub(1, splitPos - 1))
                        remaining = remaining:sub(splitPos + 1)
                    end
                
                    if #remaining > 0 then
                        table.insert(chunks, remaining)
                    end
                
                    -- Reverse chunks so that the last chunk is printed first or something like that
                    for i = #chunks, 1, -1 do
                        table.insert(wrappedLines, chunks[i])
                        table.insert(lineBgs, bg)
                    end
                end
            end
        end

        for i = 1, h - 4 do 
            term.setCursorPos(1, i + 3)
            local idx = (h - 3) - i
            if wrappedLines[(h - 3) - i] then
                term.setBackgroundColor(lineBgs[idx])
                term.clearLine()
                term.write(wrappedLines[(h - 3) - i])
                term.setBackgroundColor(colours.black)
            end
        end

        term.setCursorPos(1, h)
        term.setTextColor(colours.green)
        term.write("> PRESS ENTER TO WRITE...")
    end
end

function mainLoop() 
    while true do
        if _G.selected == "bot_interface" then
            if waiting_for_input == false then
                printLogFile()
                sleep(0.2)
            end
            sleep(0.1)
        else
            sleep(0)
        end
    end
end

while true do
    parallel.waitForAny(mainLoop, receiveMessageLoop, sendMessageLoop)
end



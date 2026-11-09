-------------
-- PRINTER --
-------------

local modem = peripheral.wrap("right") or error("No modem attached", 0)
local speaker = peripheral.wrap("speaker_11")
local printer = peripheral.wrap("bottom")
modem.open(2)

-- RECEIVE VALUES FROM COMM SERVER
local previousState = {}
local queue = {}
local lastline = ""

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
    paintutils.drawFilledBox(1, 2, w, 3, colours.yellow)
    term.setCursorPos(1, 2)
    term.setTextColor(colours.black)
    term.write(" TIKTEK | CO2  Logs")
    term.setCursorPos(1, 3)
    term.write(" CRABOS 4.0")
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.white)
end

local function writeToLog(msg)
    local path = "log.txt"
 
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

local function printLogFile() -- initial print from log file
    if _G.selected == "logs" then
        term.clear()
        printTop()


        local path = "log.txt"
        term.setCursorPos(1, 1)
        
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



        for i = 1, h - 4 do 
            term.setCursorPos(1, i + 3)
            term.write(lines[(h - 3) - i])
        end

        term.setCursorPos(1, h)
        term.write(lastline)
    end
end

local function updateValues() -- read & log operator input changes
    while true do
        local currentState = {}

        local _, _, channel, _, message = os.pullEvent("modem_message")

        if channel == 2 then
            for pair in string.gmatch(message, "[^;]+") do -- decode message into state table
                local key, value = string.match(pair, "([^:]+):([^:]+)")
                if key and value then
                    currentState[key] = tonumber(value) or value
                end
            end

            -- compare with previous state
            for key, newValue in pairs(currentState) do
                if string.sub(key, 1, 6) == "input_" then
                    local oldValue = previousState[key]

                    if (oldValue ~= newValue) and (oldValue ~= nil) then
                        local messageData = {key, oldValue, newValue, os.time()}
                        table.insert(queue, messageData)
                        os.queueEvent("queue_updated")
                    end
                end
            end

            previousState = currentState
        end
    end
end

local function printLine()
    local messageData = table.remove(queue, 1) -- key, oldvalue, newvalue, time

    -- remove "input_" from key
    local cleanKey = messageData[1]:gsub("^input_", "") 
    local normalPrint = true
    local proceedPrint = true

    -- shorten/replace certain names
    if cleanKey == "vacuum_breaker" then cleanKey = "VACBRK" end
    if cleanKey == "hotwell_makeup" then cleanKey = "HWMU" end
    if cleanKey == "hotwell_drain" then cleanKey = "HWDN" end
    if cleanKey == "bypass_setpoint" then cleanKey = "BYP_SET" end
    if cleanKey == "speed_setpoint" then cleanKey = "RPM_SET" end
    if cleanKey == "pressure_setpoint" then cleanKey = "PRS_SET" end
    if cleanKey == "synchronized" then cleanKey = "GEN_SYNC" end


    -- don't print a normal message for "input_trip_" keys
    if cleanKey:match("^trip_") then 
        proceedPrint = false
    end

    -- abnormal print for turbine trip
    if cleanKey == "turbine_trip" then 
        normalPrint = false
        cleanKey = "TURBINE TRIP" 
    end

    -- print normal log messages, write to log when written
    if normalPrint and proceedPrint then
        local realtime = textutils.formatTime(messageData[4], true)
        local msg = "[" .. realtime .. "] " .. cleanKey .. " " .. messageData[2] .. " -> " .. messageData[3]
        speaker.playSound("custom:printer")
        local w, h = term.getSize()
        for i = 1, #msg do
            lastline = lastline..(msg:sub(i, i))
            printLogFile()
            sleep(0.01)
        end
        lastline = ""
        writeToLog(msg)
        
    -- abnormal messages -> trips, events
    elseif proceedPrint then 
        writeToLog("----------------------------") -- draw top border
        printLogFile()

        local realtime = textutils.formatTime(messageData[4], true)
        local cleared = ""
        if messageData[3] == "false" then
            cleared = "CLEARED"
        end
        local msg = "[" .. realtime .. "] " .. cleanKey.." "..cleared
        speaker.playSound("custom:printer")
        for i = 1, #msg do
            lastline = lastline..(msg:sub(i, i))
            printLogFile()
            sleep(0.01)
        end
        lastline = ""
        writeToLog(msg)

        if cleared == "" then
            local description = "[REASON:] "..messageData[3]
            speaker.playSound("custom:printer")
            for i = 1, #description do
                lastline = lastline..(description:sub(i, i))
                printLogFile()
                sleep(0.01)
            end
            lastline = ""
            writeToLog(description)
        end

        writeToLog("----------------------------")
        printLogFile()
    end        
end

function mainLoop() 
    while true do
        if _G.selected == "logs" then
            printLogFile()
            sleep(0.2)
        else
            sleep(0)
        end
    end
end

function processQueue()
    while true do
        os.pullEvent("queue_updated")

        while #queue > 0 do
            printLine()
        end
    end
end

while true do
    parallel.waitForAny(mainLoop, updateValues, processQueue)
end
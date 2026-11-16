-------------
-- PRINTER --
-------------

local modem = peripheral.wrap("right") or error("No modem attached", 0)
local speaker = peripheral.wrap("speaker_11")
local printer = peripheral.wrap("bottom")
modem.open(2)
modem.open(3)

pause = false
scroll = 0

local function buttonPress()
    --speaker0.playSound("custom:smallalarm1", 0.5, 3)
    speaker.playSound("minecraft:block.lever.click", 0.5, 2)
end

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


local function writeToLog(msg) -- write TO log file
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

local function printLogFile() -- initial print FROM log file
    if _G.selected == "logs" then
        term.clear()
        printTop()
        sideBar()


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
            local index = ((h - 3) - i ) + scroll
            local str = lines[index]

            term.setCursorPos(1, i + 3)
            if str == nil then term.write(" ") else term.write(str) end -- print an empty line instead of writing nil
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


        elseif channel == 3 then -- message sent to be logged, probably should use this for trip handling as well
            local messageData = {message, 0, 0, os.time(), "logMessage"}
            table.insert(queue, messageData)
            os.queueEvent("queue_updated")
        end
    end
end


local function printLine()
    if pause == false then messageData = table.remove(queue, 1) end -- key, oldvalue, newvalue, time

    if pause == true then
        -- do nothing
    elseif messageData[5] == "logMessage" then
        local realtime = textutils.formatTime(messageData[4], true)
        local msg = "[" .. realtime .. "] " .. messageData[1]
        speaker.playSound("custom:printer")
        local w, h = term.getSize()
        for i = 1, #msg do
            lastline = lastline..(msg:sub(i, i))
            printLogFile()
            sleep(0.01)
        end
        lastline = ""
        writeToLog(msg)
    else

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
end

function sideBar()
    local w, h = term.getSize()
    paintutils.drawFilledBox(w - 6, 4, w, h, colours.grey)

    term.setCursorPos(w - 5, 5)
    term.write("SCRLL")

    term.setCursorPos(w - 5, 6)
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.green)
    term.write("     ")
    local len1 = tostring(scroll)
    local len2 = #len1
    term.setCursorPos(w - 3 - math.floor(len2 / 2), 6)
    term.write(tostring(scroll))

    term.setBackgroundColor(colours.lightGrey)
    term.setCursorPos(w - 5, 7)
    term.setTextColor(colours.grey)
    term.write("__")
    term.setTextColor(colours.white)
    term.write("\x1E")
    term.setTextColor(colours.grey)
    term.write("__")
    term.setBackgroundColor(colours.lightGrey)
    term.setTextColor(colours.white)
    term.setCursorPos(w - 5, 8)
    term.write("  \x1F  ")
    term.setBackgroundColour(colours.grey)


    term.setCursorPos(w - 5, 10) -- queue buffer length
    term.write("BUFFR")

    term.setCursorPos(w - 5, 11)
    term.setBackgroundColor(colours.black)
    term.setTextColor(colours.green)
    term.write("     ")
    local len1 = tostring(#queue)
    local len2 = #len1
    term.setCursorPos(w - 3 - math.floor(len2 / 2), 11)
    term.write(tostring(#queue))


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

function handleClick(x, y)
    local w, h = term.getSize()
    
    if x >= 46 and x <= 50 and y > 16 and y < 19 then -- pause/run
        buttonPress()
        if pause then pause = false else pause = true end
        sideBar()
        
    elseif x > w - 6 and x < w then
        if y == 6 then -- scroll up
            scroll = math.min(100, (scroll + 1))
            sideBar()
            printLogFile()
            buttonPress()
        elseif y == 7 then -- scroll down
            scroll = math.max(0, (scroll - 1))
            sideBar()
            printLogFile()
            buttonPress()
        end
    
    end
end

function clickHandle()
    local w, h = term.getSize(pc_term)
    local held = false
    local heldButton, heldX, heldY
    local timerId = nil

    local function isAutoclickRegion(x, y, w, h)
        return x > w - 6 and y > 3 and y > 6 
    end

    while true do
        local event, p1, p2, p3 = os.pullEvent()

        if event == "mouse_click" and _G.selected == "logs" then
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

function processQueue()
    while true do
        os.pullEvent("queue_updated")

        while #queue > 0 do
            printLine()
            sleep(0.1) -- prevent the umm death
        end
    end
end

function main() 
    while true do
        time = os.time()
        if _G.selected == "logs" then
            printLogFile()
            sideBar()
            sleep(0.2)
        else
            sleep(0)
        end
    end
end

while true do
    parallel.waitForAny(main, updateValues, processQueue, clickHandle)
end
-------------
-- PRINTER --
-------------

local modem = peripheral.wrap("right") or error("No modem attached", 0)
local speaker = peripheral.wrap("speaker_11")
local printer = peripheral.wrap("bottom")
modem.open(2)

term.clear()
term.setCursorPos(1, 1)
print(" LOGS PRINTER V1.0   CLICK SCREEN TO PRINT LOG")

-- RECEIVE VALUES FROM COMM SERVER
local previousState = {}
local queue = {}

function writeLog(msg)
    -- handle log to .txt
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

local function printLoop()
    while true do
        if #queue > 0 then
            local messageData = table.remove(queue, 1) -- key, oldvalue, newvalue, time

            local cleanKey = messageData[1]:gsub("^input_", "") 
            local normalPrint = true
            local proceedPrint = true

            if cleanKey == "vacuum_breaker" then cleanKey = "VACBRK" end
            if cleanKey == "hotwell_makeup" then cleanKey = "HWMU" end
            if cleanKey == "hotwell_drain" then cleanKey = "HWDN" end
            if cleanKey == "bypass_setpoint" then cleanKey = "BYP_SET" end
            if cleanKey == "speed_setpoint" then cleanKey = "RPM_SET" end
            if cleanKey == "pressure_setpoint" then cleanKey = "PRS_SET" end
            if cleanKey == "synchronized" then cleanKey = "GEN_SYNC" end

            if cleanKey:match("^trip_") then 
                proceedPrint = false -- don't write anything
            end

            if cleanKey == "turbine_trip" then 
                normalPrint = false
                cleanKey = "TURBINE TRIP" 
            end

            if normalPrint and proceedPrint then
                local realtime = textutils.formatTime(messageData[4], true)
                local msg = "[" .. realtime .. "] " .. cleanKey .. " " .. messageData[2] .. " -> " .. messageData[3]
                local logmsg = "[" .. realtime .. "] " .. cleanKey .. " -> " .. messageData[3]
                speaker.playSound("custom:printer")
                writeLog(logmsg)
                for i = 1, #msg do
                    write(msg:sub(i, i))
                    sleep(0.01)
                end
                print()
            elseif proceedPrint then -- abnormal messages -> trips, events
                writeLog("----------------------------") -- draw top border
                print("----------------------------")


                local realtime = textutils.formatTime(messageData[4], true)
                local cleared = ""
                if messageData[3] == "false" then
                    cleared = "CLEARED"
                end
                local msg = "[" .. realtime .. "] " .. cleanKey.." "..cleared
                speaker.playSound("custom:printer")
                writeLog(msg)
                for i = 1, #msg do
                    write(msg:sub(i, i))
                    sleep(0.01)
                end
                print()

                if cleared == "" then
                    local description = "[REASON:] "..messageData[3]
                    speaker.playSound("custom:printer")
                    writeLog(description)
                    for i = 1, #description do
                        write(description:sub(i, i))
                        sleep(0.01)
                    end
                    print()
                end

                print("----------------------------") -- draw bottom border
                writeLog("----------------------------")
            end
        
        else
            sleep(0)
        end
    end
end


function readUpdates() -- read & log operator input changes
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
                    end
                end
            end

            previousState = currentState
        end
    end
end

function physicalPrintLoop()
    while true do
        local event = os.pullEvent("mouse_click")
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

        if not printer.newPage() then
            error("Check printer")
        end
        printer.setPageTitle("PAGE 1")
        local pages = 1

        for i = 1, #lines do
            printer.setCursorPos(1, i - (pages-1) * 21)
            printer.write(lines[#lines - i])
            if i == (pages * 21) then
                pages = pages + 1
                printer.newPage()
                printer.setPageTitle("PAGE "..pages)
                sleep(0.01)
            end
        end

        if not printer.endPage() then
            error("Cannot end page")
        end
    end
end

while true do
    parallel.waitForAny(readUpdates, printLoop)
end
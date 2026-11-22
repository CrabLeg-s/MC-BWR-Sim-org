-- COMMUNICATION & STORAGE SERVER

savefile = "SAVE_1.txt"
allow_saving = true

if savefile == "SAVE_DEFAULT.txt" then
    allow_saving = false
end

local drivePath
local drive = peripheral.wrap("drive_0")

local modem = peripheral.find("modem") or error("No modem attached", 0)
modem.open(10)
modem.open(11)

local state = {}

-- normal syntax:           key["condenser"]:value[6000]
-- syntax for inputs:       key["input_cw_pump"]:value[true/false]
-- syntax for trip inputs:  key["input_trip_turbine_manual"]:value[true/false]
-- syntax for trip output:  key["input_turbine_trip"]:value["Manual trip"]  OR  key["input_turbine_trip"]:value["0"] for no trip

function saveGraphSettings()
    local keys = {}

    for key in pairs(state) do
        table.insert(keys, key)
    end

    table.sort(keys, function(a, b)
        return tostring(a) < tostring(b)
    end)

    local file = fs.open(savefile, "w")

    file.write("{\n")

    for i, key in ipairs(keys) do
        local value = textutils.serialize(state[key])

        file.write("    [" .. textutils.serialize(key) .. "] = " .. value)

        if i < #keys then
            file.write(",")
        end

        file.write("\n")
    end

    file.write("}")

    file.close()


    local log = fs.open("log.txt", "a")
    log.writeLine("[" .. os.epoch("utc") .. "] AUTOSAVE")
    log.close()

    -- modem.transmit(3, 0, "AUTOSAVE") ------------- AUTOSAVE LOGGING
end

function loadGraphSettings()
    local file = fs.open(savefile, "r")
    state = textutils.unserialise(file.readAll()) or {}
    file.close()
end

loadGraphSettings()



local function writeFile(path, contents)
    local file = fs.open(path, "w")
    if not file then return false end
    file.write(contents)
    file.close()
    return true
end

function updateKeysNamesList()
    local output = {}

    for key, value in pairs(state) do
        if type(value) ~= "table" and string.sub(key, 1, 6) ~= "input_" then
            table.insert(output, {
                key = key,
                name = string.upper((string.gsub(key, "_", " ")))
            })
        end
    end

    table.sort(output, function(a, b)
        return a.key < b.key
    end)

    local json = textutils.serialiseJSON(output)

    -- Local copy
    writeFile("variable_names.json", json)

    -- Copy on the drive (the path the reader uses)
    if drive then
        local mount = drive.getMountPath()
        if mount then
            drivePath = mount .. "/variable_names.json"
        end
    end

    local driveOk = drivePath and writeFile(drivePath, json)

    local log = fs.open("log.txt", "a")
    log.writeLine("[" .. os.epoch("utc") .. "] UPDATED NAMES LIST JSON" ..
        (driveOk and "" or " (DRIVE WRITE FAILED)"))
    log.close()
end



local function listener()
    while true do
        local _, _, channel, _, message = os.pullEvent("modem_message")

        local newKeyAdded = false

        if channel == 10 then -- deprecated
            for pair in string.gmatch(message, "[^;]+") do
                local key, value = string.match(pair, "([^:]+):([^:]+)")
                if key and value then
                    if state[key] == nil then
                        newKeyAdded = true
                    end

                    state[key] = tonumber(value) or value
                end
            end
        elseif channel == 11 then
            for key, value in pairs(message) do
                if state[key] == nil then
                    newKeyAdded = true
                end
            
                state[key] = value
            end
        end
            

        if newKeyAdded then
            updateKeysNamesList()
        end

        if os.clock() % 1 < 0.08 then
            for k, v in pairs(state) do
                print(k, v)
            end
        end
    end
end


local function sender()
    while true do
        local parts = {} -- DEPRECATED

        for k, v in pairs(state) do
            parts[#parts + 1] = k .. ":" .. tostring(v)
        end

        local msg = table.concat(parts, ";")

        if next(state) then
            modem.transmit(2, 0, msg)
        end

        -- new protocol:

        modem.transmit(5, 0, state)

        sleep(0.04)
    end
end

function autosave()
    while true do
        if allow_saving == true then
            saveGraphSettings()
        end
        sleep(60)
    end
end 

parallel.waitForAny(listener, sender, autosave)
-- FX HANDLER

os.loadAPI("comm_manager.lua")
local modem = peripheral.find("modem") or error("No modem attached", 0)
modem.open(1)
modem.open(2)

ambience_sounds = false
alarm_sounds = false

local NUM_WORKERS = 5

local queue = {}
local activeAlarms = {} -- alarm conditions that are active
local playingAlarms = {} -- alarms that are actually playing (highest priority on each panel)

local source_map = {
    device_turbine = "0 -60 -17",
    device_cbp_1 = "-17 -58 -2",
    device_cp_1 = "-17 -58 -10",
    device_cw_1 = "20 -60 -6",

    -- CR panels
    condenser = "7.5 -59 -7",
    turbine   = "5 -59 -9.5",
    ambient = "0 -50 0",
    powergrid = "7 -59 13",
    feedwater = "-8.5 -59 -6.5"
}

local function customPlaySound(source, sound, pitch, volume)
    local volume = volume or 1.5
    local position = source_map[source]

    if not position then
        print("Unknown source:", source)
        return
    end

    if source == "ambient" then volume = 10 end

    commands.exec("/playsound " .. sound .. " ambient @a " .. position .. " " .. volume .. " " .. pitch)
end

local rpm = 0
local function listener()
    while true do
        local _, _, channel, _, message = os.pullEvent("modem_message")

        local state = {}

        if channel == 1 then
            -- Validate message format
            if type(message) == "table" and message[1] and message[2] and message[3] and type(message[4]) == "boolean" then


                if string.sub(message[1], 1, 6) == "alarm_" then
                    local cleanMessage = message[1]:gsub("^alarm_", "")
                    local alarm = message[2]
                    local priority = message[3]
                    local status = message[4]

                    if not activeAlarms[cleanMessage] then activeAlarms[cleanMessage] = {} end

                    activeAlarms[cleanMessage][alarm] = { priority, status }
                    --print(cleanMessage.." "..alarm.." "..priority.." "..tostring(status))
                end


            else
                print("Invalid message received")
            end
        elseif channel == 2 then
            for pair in string.gmatch(message, "[^;]+") do
                local key, value = string.match(pair, "([^:]+):([^:]+)")
                if key and value then
                    state[key] = tonumber(value) or value
                end
            end
            rpm = state.rpm or 0
            cbp_1_rpm = state.cbp_1_rpm or 0
            cbp_2_rpm = state.cbp_2_rpm or 0
            cbp_1_current = state.cbp_1_current or 0
            cbp_2_current = state.cbp_2_current or 0
            cp_1_rpm = state.cp_1_rpm or 0
            cp_2_rpm = state.cp_2_rpm or 0
            cp_1_current = state.cp_1_current or 0
            cp_2_current = state.cp_2_current or 0
            cbp_pump_1 = state.input_cbp_pump_1 or "true"
            cbp_pump_2 = state.input_cbp_pump_2 or "true"
            cp_pump_1 = state.input_cp_pump_1 or "true"
            cp_pump_2 = state.input_cp_pump_2 or "true"

            cw_1_rpm = state.cw_1_rpm
            cw_1_current = state.cw_1_current

            cw_2_rpm = state.cw_2_rpm
            cw_2_current = state.cw_2_current

            cw_3_rpm = state.cw_3_rpm
            cw_3_current = state.cw_3_current

            cw_4_rpm = state.cw_4_rpm
            cw_4_current = state.cw_4_current

            cw_pump_1 = state.input_cw_pump_1
            cw_pump_2 = state.input_cw_pump_2
            cw_pump_3 = state.input_cw_pump_3
            cw_pump_4 = state.input_cw_pump_4
        end
    end
end

local alarmDelays = {
    [1] = 3, -- 1.0 seconds
    [2] = 20,  -- 0.5 seconds
    [3] = 18   -- 0.2 seconds
}

local alarmTimers = {}
local previousPriorities = {}


local function alarmSoundScheduler()
    local function saveActiveAlarms()
        local file = fs.open("activeAlarms.json", "w")
        file.write(textutils.serialise(activeAlarms))
        file.close()
    end 

    while true do
        -- saveActiveAlarms()  -- debug
        for source, alarms in pairs(activeAlarms) do
            local maxPriority = 0
            for alarm, entry in pairs(alarms) do
                local priority = tonumber(entry[1])
                local status = entry[2]
                print(source.." "..alarm.." "..tostring(status)) -- debug
                if status and priority > maxPriority then
                    maxPriority = priority
                end
            end
            playingAlarms[source] = maxPriority
            print(source.." "..maxPriority) -- debug
        end


        for source, priority in pairs(playingAlarms) do
            local sound
            if priority == 1 then -- low
                sound = "custom:smallalarm1"
                pitch = 1
            elseif priority == 2 then -- medium
                sound = "custom:smallalarm14"
                pitch = 1
            elseif priority == 3 then -- high
                sound = "custom:smallalarm14"
                pitch = 1.1
            end


            
            -- Reset timer when priority changes
            if priority ~= previousPriorities[source] then
                alarmTimers[source] = 0
                previousPriorities[source] = priority
            end

            if sound then
                local delay = alarmDelays[priority]

                alarmTimers[source] = alarmTimers[source] or 0

                -- Play immediately at timer 0
                if alarmTimers[source] == 0 then
                    table.insert(queue, {source, sound, pitch})
                end

                alarmTimers[source] = alarmTimers[source] + 1

                -- Reset after the required number of 0.1 s ticks
                if alarmTimers[source] >= delay then
                    alarmTimers[source] = 0
                end
            else
                alarmTimers[source] = 0
            end
        end
        sleep(0.1)
    end
end 


-- Worker thread (process queue)
local function worker(id)
    while true do
        if #queue > 0 then
            local msg = table.remove(queue, 1)

            if msg then
                local source, sound, pitch = msg[1], msg[2], msg[3]
                customPlaySound(source, sound, pitch)
            end
        else
            os.sleep(0) -- Yield to other workers
        end
    end
end

local threads = {}

table.insert(threads, listener)
table.insert(threads, alarmSoundScheduler)

for i = 1, NUM_WORKERS do
    table.insert(threads, function()
        worker(i)
    end)
end







local cr_lights = {
    "5 -54 -8",
    "-1 -54 -8",
    "-7 -54 -8",

    "5 -54 -2",
    "-1 -54 -2",
    "-7 -54 -2",

    "5 -54 4",
    "-1 -54 4",
    "-7 -54 4",

    "5 -54 10",
    "-1 -54 10",
    "-7 -54 10",

    "5 -54 16",
    "-1 -54 16",
    "-7 -54 16",
}

local function lights_toggle(block)
    for i = 1, #cr_lights do
        commands.exec("/setblock "..cr_lights[i].." "..block)
    end
end

function turbineAudio()
    local pitch
    while true do
        if rpm > 10 and ambience_sounds == true then
            pitch = rpm / 3000 + 0.5
            customPlaySound("device_turbine", "custom:turbines_ambient", pitch, 4)
            --print(pitch)
            --print("rpm: "..rpm)
        end
        sleep(0.5)
    end
end 

cbp_pump_1_previous = "false"
function cbpAudio()
    local pitch
    while true do
        if cbp_1_rpm ~= nil and ambience_sounds == true then
            local main_pitch = cbp_1_rpm / 3000 + 0.5
            local hum_volume = (cbp_1_current / 1600) * 3
            local main_volume = (cbp_1_rpm / 3000) * 2

            local sync_rpm = 3000
            local slip = (sync_rpm - cbp_1_rpm) / sync_rpm

            local rotor_growl_volume = slip * 3
            local rotor_growl_pitch = 0.8 + (1 - slip) * 0.2

            if cbp_pump_1 == "true" then
                customPlaySound("device_cbp_1", "custom:electrical_hum", rotor_growl_pitch, rotor_growl_volume)
                customPlaySound("device_cbp_1", "custom:motor_growl", 1, hum_volume)
            end
            if cbp_1_rpm > 0 then
                customPlaySound("device_cbp_1", "custom:motor_ambient", main_pitch, main_volume)
            end

            if cbp_pump_1 ~= cbp_pump_1_previous then
                cbp_pump_1_previous = cbp_pump_1
                customPlaySound("device_cbp_1", "custom:lightoff", 1, 0.5)
            end
            print(cbp_1_current)
        end
        sleep(0.125)
    end
end

cp_pump_1_previous = "false"
function cpAudio()
    local pitch
    while true do
        if cp_1_rpm ~= nil and ambience_sounds == true then
            local main_pitch = cp_1_rpm / 3000 + 0.5
            local hum_volume = (cp_1_current / 1600) * 3
            local main_volume = (cp_1_rpm / 3000) * 2

            local sync_rpm = 3000
            local slip = (sync_rpm - cp_1_rpm) / sync_rpm

            local rotor_growl_volume = slip * 3
            local rotor_growl_pitch = 0.8 + (1 - slip) * 0.2

            if cp_pump_1 == "true" then
                customPlaySound("device_cp_1", "custom:electrical_hum", rotor_growl_pitch, rotor_growl_volume)
                customPlaySound("device_cp_1", "custom:motor_growl", 1, hum_volume)
            end
            if cp_1_rpm > 0 then
                customPlaySound("device_cp_1", "custom:motor_ambient", main_pitch, main_volume)
            end

            if cp_pump_1 ~= cp_pump_1_previous then
                cp_pump_1_previous = cp_pump_1
                customPlaySound("device_cp_1", "custom:lightoff", 1, 0.5)
            end
        end
        sleep(0.125)
    end
end


cw_pump_1_previous = "false"
cw_pump_2_previous = "false"
cw_pump_3_previous = "false"
cw_pump_4_previous = "false"
function cwAudio(status, status_previous, pump_rpm, current)
    local pitch
    if pump_rpm ~= nil and ambience_sounds == true then
        local main_pitch = pump_rpm / 3000 + 0.5
        local hum_volume = (current / 1600) * 3
        local main_volume = (pump_rpm / 3000) * 2
        local sync_rpm = 3000
        local slip = (sync_rpm - pump_rpm) / sync_rpm

        local rotor_growl_volume = slip * 3
        local rotor_growl_pitch = 0.8 + (1 - slip) * 0.2

        if status == "true" then
            customPlaySound("device_cw_1", "custom:electrical_hum", rotor_growl_pitch, rotor_growl_volume)
            customPlaySound("device_cw_1", "custom:motor_growl", 1, hum_volume)
        end
        if pump_rpm > 0 then
            customPlaySound("device_cw_1", "custom:motor_ambient", main_pitch, main_volume)
        end

        if status ~= status_previous then
            status_previous = status
            customPlaySound("device_cw_1", "custom:lightoff", 1, 0.5)
        end
        return status_previous
    end
end


function cwAudioHandle()
    while true do
        cw_pump_1_previous = cwAudio(cw_pump_1, cw_pump_1_previous, cw_1_rpm, cw_1_current)
        --cw_pump_2_previous = cwAudio(cw_pump_2, cw_pump_2_previous, cw_2_rpm, cw_2_current)
        --cw_pump_3_previous = cwAudio(cw_pump_3, cw_pump_3_previous, cw_3_rpm, cw_3_current)
        --cw_pump_4_previous = cwAudio(cw_pump_4, cw_pump_4_previous, cw_4_rpm, cw_4_current)

        sleep(0.125)
    end
end


function alarmSounds()
    parallel.waitForAll(table.unpack(threads))
end

function hardwareSounds()
    parallel.waitForAny(turbineAudio, cpAudio, cbpAudio, cwAudioHandle)
end

parallel.waitForAny(hardwareSounds, alarmSounds)

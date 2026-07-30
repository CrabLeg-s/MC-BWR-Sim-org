-- FX HANDLER

os.loadAPI("comm_manager.lua")
local modem = peripheral.find("modem") or error("No modem attached", 0)
modem.open(1)
modem.open(2)

ambience_sounds = false
alarm_sounds = true

local NUM_WORKERS = 5

local queue = {}

local source_map = {
    device_turbine = "0 -60 -17",
    device_cbp_1 = "-17 -58 -2",
    device_cp_1 = "-17 -58 -10",
    condenser = "7.5 -59 -7",
    turbine   = "5 -59 -9.5",
    ambient = "0 -50 0",
    powergrid = "7 -59 13",
    feedwater = "-8.5 -59 -6.5"
}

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

local function customPlaySound(source, sound, pitch, volume)
    local volume = volume or 1.5
    local position = source_map[source]

    if not position then
        print("Unknown source:", source)
        return
    end

    if source == "ambient" then volume = 10 end

    commands.exec("/playsound " .. sound .. " ambient @a " .. position .. " " .. volume .. " " .. pitch)


    
    --if sound == "custom:lightoff" then
    --    lights_toggle("minecraft:stone")
    --elseif sound == "custom:lighton" then
    --    lights_toggle("minecraft:sea_lantern")
    --end
end

local rpm = 0
local function listener()
    while true do
        local _, _, channel, _, message = os.pullEvent("modem_message")

        local state = {}

        if channel == 1 then
            -- Validate message format
            if type(message) == "table" and message[1] and message[2] then
                table.insert(queue, message)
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
        end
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

for i = 1, NUM_WORKERS do
    table.insert(threads, function()
        worker(i)
    end)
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

function alarmSounds()
    parallel.waitForAll(table.unpack(threads))
end

function hardwareSounds()
    parallel.waitForAny(turbineAudio, cpAudio, cbpAudio)
end

parallel.waitForAny(hardwareSounds, alarmSounds)
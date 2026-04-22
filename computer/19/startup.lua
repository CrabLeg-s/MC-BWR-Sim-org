-- COMMUNICATION & STORAGE SERVER

local modem = peripheral.find("modem") or error("No modem attached", 0)
modem.open(10)

local computer_ids = {
    main_sim = 10,
    turbine = 0,
    condenser = 0,
    powergrid = 0
}

local state = {}

local function handleTelemetry(payload)
    for pair in string.gmatch(payload, "[^;]+") do
        local key, value = string.match(pair, "([^:]+):([^:]+)")
        if key and value then
            state[key] = tonumber(value) or value
        end
    end
end

local function listener()
    while true do
        local _, _, channel, _, message = os.pullEvent("modem_message")


        if channel == 10 then
            handleTelemetry(message)
        end


        if os.clock() % 1 < 0.08 then
            for k, v in pairs(state) do
                print(k, v)
            end
        end
    end
end

function sender()
    while true do
        sleep(1)
    end
end

parallel.waitForAny(listener, sender)
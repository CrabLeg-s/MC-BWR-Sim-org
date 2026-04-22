-- COMMUNICATION & STORAGE SERVER

local modem = peripheral.find("modem") or error("No modem attached", 0)
modem.open(10)

local state = {}

local function decode(payload)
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
            decode(message)
        end


        if os.clock() % 1 < 0.08 then
            for k, v in pairs(state) do
                print(k, v)
            end
        end
    end
end

local function encode(state)
    local parts = {}

    for k, v in pairs(state) do
        parts[#parts + 1] = k .. ":" .. tostring(v)
    end

    return table.concat(parts, ";")
end

function sender()
    while true do
        local msg = encode(state)

        if next(state) then
            modem.transmit(2, 10, msg)
        end

        sleep(0.04)
    end
end

parallel.waitForAny(listener, sender)
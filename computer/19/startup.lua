-- COMMUNICATION & STORAGE SERVER

local modem = peripheral.find("modem") or error("No modem attached", 0)
modem.open(10)

local state = {}

local function listener()
    while true do
        local _, _, channel, _, message = os.pullEvent("modem_message")


        if channel == 10 then
            for pair in string.gmatch(message, "[^;]+") do
                local key, value = string.match(pair, "([^:]+):([^:]+)")
                if key and value then
                    state[key] = tonumber(value) or value
                end
            end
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
        local parts = {}

        for k, v in pairs(state) do
            parts[#parts + 1] = k .. ":" .. tostring(v)
        end

        local msg = table.concat(parts, ";")

        if next(state) then
            modem.transmit(2, 0, msg)
        end

        sleep(0.04)
    end
end

parallel.waitForAny(listener, sender)
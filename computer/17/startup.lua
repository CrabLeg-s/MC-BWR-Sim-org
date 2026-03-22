local modem = peripheral.find("modem") or error("No modem attached", 0)
modem.open(1)

local NUM_WORKERS = 5

local queue = {}

local source_map = {
    condenser = "7.5 -59 -7",
    turbine   = "5 -59 -9.5",
}


local source_map = {
    condenser = "7.5 -59 -7",
    turbine   = "5 -59 -9.5",
}

local function customPlaySound(source, sound, pitch)
    local position = source_map[source]

    if not position then
        print("Unknown source:", source)
        return
    end

    commands.exec("/playsound " .. sound .. " ambient @a " .. position .. " 1.5 " .. pitch)
end

local function listener()
    while true do
        local _, _, channel, _, message = os.pullEvent("modem_message")

        if channel == 1 then
            -- Validate message format
            if type(message) == "table" and message[1] and message[2] then
                table.insert(queue, message)
            else
                print("Invalid message received")
            end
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

parallel.waitForAll(table.unpack(threads))
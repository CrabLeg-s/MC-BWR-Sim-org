-- MAIN SIMULATION LOOP

trbdata = 0
cnddata = 1
fwpdata = 0
rctdata = 0

os.loadAPI("comm_manager.lua")
os.loadAPI("steam_properties.lua")

local modem = peripheral.find("modem") or error("No modem attached", 0)
modem.open(10)

dT = 0.08
time = 1

function mainLoop()
    while true do
        time = time + dT
        sleep(dT)
    end
end

function trbSimLoop()
    while true do
        shell.run("turbine.lua", tostring(dT), trbdata)
        sleep(1)
    end
end

function cndSimLoop()
    while true do
        shell.run("condenser.lua", tostring(dT), cnddata)
        sleep(1)
    end
end

function fwpSimLoop()
    while true do
        shell.run("feedwater.lua", tostring(dT), fwpdata)
        sleep(1)
    end
end

function rctSimLoop()
    while true do
        shell.run("reactor.lua", tostring(dT), rctdata)
        sleep(1)
    end
end

while true do
    parallel.waitForAny(mainLoop,  cndSimLoop, trbSimLoop, fwpSimLoop, rctSimLoop)
end
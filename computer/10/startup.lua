-- MAIN SIMULATION LOOP
os.loadAPI("comm_manager.lua")
os.loadAPI("steam_properties.lua")

dT = 0.08
time = 0


while true do
    --shell.run("reactor", tostring(dT))
    --shell.run("turbine", tostring(dT))
    shell.run("condenser", tostring(dT))
    shell.run("turbine", tostring(dT))

    time = time + dT
    sleep(dT)
end


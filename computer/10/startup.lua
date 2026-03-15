-- MAIN SIMULATION LOOP
os.loadAPI("comm_manager.lua")
os.loadAPI("steam_properties.lua")

dT = 0.08
time = 0

i = 0.01
x = 3.14
function turbine()

    function temprpm()
      if x > 6.283185 then x = 0 end
      x = x + i
     rpm = (math.sin(x)) * 500 + 3000
    end
    temprpm()
    comm_manager.sendOutput("trb/rpm.txt", 1, rpm)

end


while true do
    --shell.run("reactor", tostring(dT))
    --shell.run("turbine", tostring(dT))
    shell.run("condenser", tostring(dT))

    turbine()

    time = time + dT
    sleep(dT)
end


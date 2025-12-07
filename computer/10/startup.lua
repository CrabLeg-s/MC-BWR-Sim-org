-- MAIN SIMULATION LOOP
os.loadAPI("comm_manager.lua")
time = 0

while true do
    sleep(0.08)
    time = time + 0.08
    comm_manager.sendOutput("time.txt", 1, time)
    shell.run("reactor.lua")

    print(time)
end


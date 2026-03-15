arguments = { ... }
os.loadAPI("comm_manager.lua")
os.loadAPI("steam_properties.lua")

dT = tonumber(arguments[1])

rpm = 0

--constants

--read variables
trb_steam_inflow = comm_manager.getOutput("trb/steam_inflow.txt", 1)

trb_steam_outflow = trb_steam_inflow


--save new variables
comm_manager.sendOutput("trb/steam_inflow.txt", 1, trb_steam_inflow)
comm_manager.sendOutput("trb/steam_outflow.txt", 1, trb_steam_outflow)

print("TRB SteamIn: "..trb_steam_inflow)
print("TRB SteamOut: "..trb_steam_outflow)


i = 0.2
x = 3.14
function wave()
    if x > 6.283185 then x = 0 end
    x = x + i
    rpm = (math.sin(x) + 1) * 60 + 2940
end
wave()

comm_manager.sendOutput("trb/rpm.txt", 1, rpm)
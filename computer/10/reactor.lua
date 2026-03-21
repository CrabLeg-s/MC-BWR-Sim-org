arguments = { ... }

os.loadAPI("comm_manager.lua")
os.loadAPI("steam_properties.lua")

--constants
dT = tonumber(arguments[1])

--read variables
rct_feed_flow = comm_manager.getOutput("rct/water_inflow.txt", 1)
rct_water_mass = comm_manager.getOutput("rct/water_mass.txt", 1)

rct_steam_flow = rct_feed_flow - 1

--volume 339m³
rct_water_mass = rct_water_mass - (rct_steam_flow - rct_feed_flow) *dT

--save new variables
comm_manager.sendOutput("rct/steam_outflow.txt", 1, rct_steam_flow)
comm_manager.sendOutput("rct/water_mass.txt", 1, rct_water_mass)

--write turbine input
comm_manager.sendOutput("trb/steam_inflow.txt", 1, rct_steam_flow)

print("Feedwater flow: "..rct_feed_flow)
print("Water mass: "..rct_water_mass)
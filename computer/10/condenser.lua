arguments = { ... }

condenser_volume = 1176 -- m³ 24*7*7
condenser_steam_temperature = 310 -- K
steam_R = 461.5 -- J/(kg*K)

os.loadAPI("comm_manager.lua")
--constants
dT = tonumber(arguments[1])

--read variables
steam_inflow_rate = comm_manager.getOutput("cnd/steam_inflow_rate.txt", 1)
steam_inflow_quality = comm_manager.getOutput("cnd/steam_inflow_quality.txt", 1)
water_outflow_rate = comm_manager.getOutput("cnd/water_outflow_rate.txt", 1)
hotwell_water_mass = comm_manager.getOutput("cnd/hotwell_water_mass.txt", 1)
condenser_steam_mass = comm_manager.getOutput("cnd/condenser_steam_mass.txt", 1)
condenser_pressure = comm_manager.getOutput("cnd/condenser_pressure.txt", 1)

steam_condensation_rate = steam_inflow_rate*steam_inflow_quality - 0.1

hotwell_water_mass = hotwell_water_mass + ((steam_inflow_rate*(1-steam_inflow_quality)) - water_outflow_rate + steam_condensation_rate) *dT
condenser_steam_mass = condenser_steam_mass + ((steam_inflow_rate*steam_inflow_quality) - steam_condensation_rate) * dT

condenser_pressure = (condenser_steam_mass*steam_R*condenser_steam_temperature)/condenser_volume --mRT/V -> Pa

--save new variables
comm_manager.sendOutput("cnd/hotwell_water_mass.txt", 1, hotwell_water_mass)
comm_manager.sendOutput("cnd/condenser_steam_mass.txt", 1, condenser_steam_mass)
comm_manager.sendOutput("cnd/condenser_pressure.txt", 1, condenser_pressure)


print("Hotwell water mass: "..hotwell_water_mass)
print("steam cond rate: "..steam_condensation_rate)
print("cond steam mass: "..condenser_steam_mass)
print("cond pressure: "..condenser_pressure/1000 .." kPa")
print("----------------------------------------")
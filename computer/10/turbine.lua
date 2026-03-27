arguments = { ... }
os.loadAPI("comm_manager.lua")
os.loadAPI("steam_properties.lua")

dT = tonumber(arguments[1])

--constants
isentropic_efficiency = 0.92
steam_R = 461.5 -- J/(kg*K)
crossover_pipe_volume = 100 -- m³

--read variables
trb_steam_inflow = comm_manager.getOutput("trb/steam_inflow.txt", 1)
crossover_pipe_mass = tonumber(comm_manager.getOutput("trb/crossover_pipe.txt", 1))
crossover_pipe_pressure = tonumber(comm_manager.getOutput("trb/crossover_pipe.txt", 2))

hp_trb_inlet_pressure = 7100 -- inlet pressure, kpa
hp_trb_outlet_pressure = crossover_pipe_pressure

lp_trb_outlet_pressure = tonumber(comm_manager.getOutput("cnd/condenser_pressure.txt", 1)/1000)



-- HP turbine sim
hp_trb_inlet_enthalpy = steam_properties.getVaporEnthalpy(hp_trb_inlet_pressure)
hp_trb_inlet_entropy = steam_properties.getSatVaporEntropy(hp_trb_inlet_pressure)
hp_trb_outlet_entropy = hp_trb_inlet_entropy --  the turbine is an isentropic process, so inlet and outlet entropy are equal

-- isentropic outlet quality from entropy conservation
hp_trb_outlet_sf = steam_properties.getSatLiquidEntropy(hp_trb_outlet_pressure)
hp_trb_outlet_sfg = steam_properties.getSatVaporEntropy(hp_trb_outlet_pressure) - hp_trb_outlet_sf
hp_trb_outlet_quality_isentropic = (hp_trb_inlet_entropy -  hp_trb_outlet_sf) / hp_trb_outlet_sfg

-- isentropic outlet enthalpy from that quality
hp_trb_outlet_hf  = steam_properties.getSatLiquidEnthalpy(hp_trb_outlet_pressure)
hp_trb_outlet_hfg = steam_properties.getLatentHeat(hp_trb_outlet_pressure)
hp_trb_outlet_enthalpy_isentropic = hp_trb_outlet_hf + hp_trb_outlet_quality_isentropic * hp_trb_outlet_hfg

-- actual outlet enthalpy
hp_trb_outlet_enthalpy = hp_trb_inlet_enthalpy - isentropic_efficiency * (hp_trb_inlet_enthalpy - hp_trb_outlet_enthalpy_isentropic)

-- actual outlet quality
hp_trb_outlet_steam_quality = (hp_trb_outlet_enthalpy - hp_trb_outlet_hf) / hp_trb_outlet_hfg





crossover_pipe_inflow = trb_steam_inflow * hp_trb_outlet_steam_quality

C = 14.2 -- turbine design coefficient
local steam_T = steam_properties.antoineT(crossover_pipe_pressure) + 273.15

crossover_pipe_pressure = ((crossover_pipe_mass*steam_R*(steam_T))/crossover_pipe_volume)/1000 -- convert to kpa
if crossover_pipe_pressure < lp_trb_outlet_pressure then crossover_pipe_pressure = lp_trb_outlet_pressure end

crossover_pipe_outflow = C * math.sqrt(((crossover_pipe_pressure^2) - (lp_trb_outlet_pressure^2))/steam_T)


crossover_pipe_mass = crossover_pipe_mass + (crossover_pipe_inflow - crossover_pipe_outflow) * dT

comm_manager.sendOutput("trb/crossover_pipe.txt", 2, crossover_pipe_pressure)
comm_manager.sendOutput("trb/crossover_pipe.txt", 1, crossover_pipe_mass)


if crossover_pipe_outflow < 1 then
    lp_trb_inlet_enthalpy = steam_properties.getVaporEnthalpy(lp_trb_outlet_pressure)
    lp_trb_outlet_enthalpy = steam_properties.getVaporEnthalpy(lp_trb_outlet_pressure)
    lp_trb_outlet_steam_quality = 1
else
    -- LP turbine sim
    lp_trb_inlet_pressure = crossover_pipe_pressure

    lp_trb_inlet_enthalpy = steam_properties.getVaporEnthalpy(lp_trb_inlet_pressure)
    lp_trb_inlet_entropy = steam_properties.getSatVaporEntropy(lp_trb_inlet_pressure)
    lp_trb_outlet_entropy = lp_trb_inlet_entropy --  the turbine is an isentropic process, so inlet and outlet entropy are equal

    -- isentropic outlet quality from entropy conservation
    lp_trb_outlet_sf = steam_properties.getSatLiquidEntropy(lp_trb_outlet_pressure)
    lp_trb_outlet_sfg = steam_properties.getSatVaporEntropy(lp_trb_outlet_pressure) - lp_trb_outlet_sf
    lp_trb_outlet_quality_isentropic = (lp_trb_inlet_entropy -  lp_trb_outlet_sf) / lp_trb_outlet_sfg

    -- isentropic outlet enthalpy from that quality
    lp_trb_outlet_hf  = steam_properties.getSatLiquidEnthalpy(lp_trb_outlet_pressure)
    lp_trb_outlet_hfg = steam_properties.getLatentHeat(lp_trb_outlet_pressure)
    lp_trb_outlet_enthalpy_isentropic = lp_trb_outlet_hf + lp_trb_outlet_quality_isentropic * lp_trb_outlet_hfg

    -- actual outlet enthalpy
    lp_trb_outlet_enthalpy = lp_trb_inlet_enthalpy - isentropic_efficiency * (lp_trb_inlet_enthalpy - lp_trb_outlet_enthalpy_isentropic)

    -- actual outlet quality
    lp_trb_outlet_steam_quality = (lp_trb_outlet_enthalpy - lp_trb_outlet_hf) / lp_trb_outlet_hfg
end


hp_deltah = hp_trb_inlet_enthalpy-hp_trb_outlet_enthalpy
lp_deltah = lp_trb_inlet_enthalpy-lp_trb_outlet_enthalpy

hp_power = hp_deltah * trb_steam_inflow
lp_power = lp_deltah * crossover_pipe_outflow


--save new variables
comm_manager.sendOutput("trb/steam_inflow.txt", 1, trb_steam_inflow)
comm_manager.sendOutput("trb/steam_outflow.txt", 1, trb_steam_outflow)

print("HP turbine inflow: "..trb_steam_inflow.." kg/s")
print("HP enthalpy inlet: "..hp_trb_inlet_enthalpy)
print("HP enthalpy outlet: "..hp_trb_outlet_enthalpy)
print("HP quality: "..hp_trb_outlet_steam_quality)
print("HP power MW: "..hp_power / 1000)

print("LP turbine inflow: "..trb_steam_inflow * hp_trb_outlet_steam_quality.." kg/s")
print("LP enthalpy inlet: "..lp_trb_inlet_enthalpy)
print("LP enthalpy outlet: "..lp_trb_outlet_enthalpy)
print("LP quality: "..lp_trb_outlet_steam_quality)
print("LP power MW: "..lp_power / 1000)

print("Turbine power MW: "..(hp_power + lp_power)/1000)

print("Crossover pressure: "..crossover_pipe_pressure.." kPa")
print(crossover_pipe_mass)
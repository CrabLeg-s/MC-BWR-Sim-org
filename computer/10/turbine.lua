arguments = { ... }
os.loadAPI("comm_manager.lua")
os.loadAPI("steam_properties.lua")

dT = tonumber(arguments[1])

--constants
isentropic_efficiency = 0.92

--read variables
trb_steam_inflow = comm_manager.getOutput("trb/steam_inflow.txt", 1)
lp_trb_inlet_pressure = 2100 -- inlet pressure, kpa
lp_trb_outlet_pressure = comm_manager.getOutput("cnd/condenser_pressure.txt", 1) / 1000 -- convert to kpa

lp_trb_inlet_enthalpy = steam_properties.getVaporEnthalpy(lp_trb_inlet_pressure)
lp_trb_inlet_entropy = steam_properties.getSatVaporEntropy(lp_trb_inlet_pressure)
lp_trb_outlet_entropy = lp_trb_inlet_entropy --  the turbine is an isentropic process, so inlet and outlet entropy are equal

-- isentropic outlet quality from entropy conservation
lp_trb_outlet_sf = steam_properties.getSatLiquidEntropy(lp_trb_outlet_pressure)
lp_trb_outlet_sfg = steam_properties.getSatVaporEntropy(lp_trb_outlet_pressure) - lp_trb_outlet_sf
lp_trb_outlet_quality_isentropic = (lp_trb_inlet_entropy - lp_trb_outlet_sf) / lp_trb_outlet_sfg

-- isentropic outlet enthalpy from that quality
lp_trb_outlet_hf  = steam_properties.getSatLiquidEnthalpy(lp_trb_outlet_pressure)
lp_trb_outlet_hfg = steam_properties.getLatentHeat(lp_trb_outlet_pressure)
lp_trb_outlet_enthalpy_isentropic = lp_trb_outlet_hf + lp_trb_outlet_quality_isentropic * lp_trb_outlet_hfg

-- actual outlet enthalpy
lp_trb_outlet_enthalpy = lp_trb_inlet_enthalpy - isentropic_efficiency * (lp_trb_inlet_enthalpy - lp_trb_outlet_enthalpy_isentropic)

-- actual outlet quality
lp_trb_outlet_steam_quality = (lp_trb_outlet_enthalpy - lp_trb_outlet_hf) / lp_trb_outlet_hfg



--save new variables
comm_manager.sendOutput("trb/steam_inflow.txt", 1, trb_steam_inflow)
comm_manager.sendOutput("trb/steam_outflow.txt", 1, trb_steam_outflow)

print("enthalpy inlet: "..lp_trb_inlet_enthalpy)
print("enthalpy: "..lp_trb_outlet_enthalpy)
print("quality: "..lp_trb_outlet_steam_quality)



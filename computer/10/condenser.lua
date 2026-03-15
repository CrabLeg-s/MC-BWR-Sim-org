arguments = { ... }

condenser_volume = 1176 -- m³ 24*7*7
condenser_steam_temperature = 310 -- K
steam_R = 461.5 -- J/(kg*K)

condenser_tube_ID = 0.020 -- inner diameter
condenser_tube_OD = 0.022 -- outer diameter
condenser_tube_length = 48 -- length, m. Condenser length is half of this.
n_condenser_tubes = 30000
condenser_one_tube_crosssection = 0.00031415 -- one tube area
condenser_tube_crosssection = condenser_one_tube_crosssection*n_condenser_tubes -- total area for all tubes
condenser_tube_area = math.pi * condenser_tube_ID * condenser_tube_length * n_condenser_tubes
cooling_water_temp_inflow = 10 -- °C
condenser_tube_ID_temp = 30

os.loadAPI("comm_manager.lua")
os.loadAPI("steam_properties.lua")

--constants
dT = tonumber(arguments[1])

--read variables

--condenser sim values
steam_inflow_rate = comm_manager.getOutput("cnd/steam_inflow_rate.txt", 1)
steam_inflow_quality = comm_manager.getOutput("cnd/steam_inflow_quality.txt", 1)
water_outflow_rate = comm_manager.getOutput("cnd/water_outflow_rate.txt", 1)
hotwell_water_mass = comm_manager.getOutput("cnd/hotwell_water_mass.txt", 1)
condenser_steam_mass = comm_manager.getOutput("cnd/condenser_steam_mass.txt", 1)
condenser_pressure = comm_manager.getOutput("cnd/condenser_pressure.txt", 1)

--input values (pump...)
circ_water_pump1 = comm_manager.getInput("cnd/circulation_water.txt", 1) -- boolean
circ_water_pump2 = comm_manager.getInput("cnd/circulation_water.txt", 2) -- boolean
circ_water_setpoint = comm_manager.getInput("cnd/circulation_water.txt", 3) -- number setpoint



cooling_water_density = steam_properties.getWaterProperties(cooling_water_temp_inflow, "density")
cooling_water_dynamic_viscosity = steam_properties.getWaterProperties(cooling_water_temp_inflow, "viscosity")
cooling_water_thermal_conductivity = steam_properties.getWaterProperties(cooling_water_temp_inflow, "conductivity")
cooling_water_specific_heat = (steam_properties.getWaterProperties(cooling_water_temp_inflow, "specificheat"))

cooling_water_temp_outflow = math.min(condenser_tube_ID_temp - 0.1, (comm_manager.getOutput("cnd/cw_outflow_temp.txt", 1)))

inflow_DT = condenser_tube_ID_temp - cooling_water_temp_inflow
outflow_DT = condenser_tube_ID_temp - cooling_water_temp_outflow
LMTD = (inflow_DT - outflow_DT) / math.log(inflow_DT / outflow_DT)

-- Water side heat transfer, replace circ_water_setpoint with actual mass flow
cooling_water_flow_velocity = circ_water_setpoint / (cooling_water_density * condenser_tube_crosssection)

Reynold = (cooling_water_density * cooling_water_flow_velocity * condenser_tube_ID) / cooling_water_dynamic_viscosity
Prandtl = (cooling_water_specific_heat * cooling_water_dynamic_viscosity) / cooling_water_thermal_conductivity

-- Dittus–Boelter equation is most suitable for turbulent flow. Low (laminar) flow at Re < 10000 results in (supposedly) inaccurate heat transfer coefficients.
-- The Gnielinski correlation is preferable for laminar flow (not used)
Nusselt = 0.023 * Reynold^0.8 * Prandtl^0.4
cw_heat_transfer_coeff = Nusselt*(cooling_water_thermal_conductivity/condenser_tube_ID)
cw_heat_transfer = cw_heat_transfer_coeff * condenser_tube_area * LMTD

alpha = 0.1 -- damping factor
cooling_water_temp_outflow = alpha * (cooling_water_temp_inflow + (cw_heat_transfer / (circ_water_setpoint * cooling_water_specific_heat))) + (1 - alpha) * cooling_water_temp_outflow
cooling_water_temp_outflow = math.min(condenser_tube_ID_temp, cooling_water_temp_outflow)








steam_condensation_rate = steam_inflow_rate*steam_inflow_quality - 0.1

hotwell_water_mass = hotwell_water_mass + ((steam_inflow_rate*(1-steam_inflow_quality)) - water_outflow_rate + steam_condensation_rate) *dT
condenser_steam_mass = condenser_steam_mass + ((steam_inflow_rate*steam_inflow_quality) - steam_condensation_rate) * dT

condenser_pressure = (condenser_steam_mass*steam_R*condenser_steam_temperature)/condenser_volume --mRT/V -> Pa

--save new variables
comm_manager.sendOutput("cnd/cw_outflow_temp.txt", 1, cooling_water_temp_outflow)
comm_manager.sendOutput("cnd/hotwell_water_mass.txt", 1, hotwell_water_mass)
comm_manager.sendOutput("cnd/condenser_steam_mass.txt", 1, condenser_steam_mass)
comm_manager.sendOutput("cnd/condenser_pressure.txt", 1, condenser_pressure)


print("Hotwell water mass: "..hotwell_water_mass)
print("steam cond rate: "..steam_condensation_rate)
print("cond steam mass: "..condenser_steam_mass)
print("cond pressure: "..condenser_pressure/1000 .." kPa")
print("circ water flow: "..circ_water_setpoint)
print("flow velocity "..cooling_water_flow_velocity.." m/s")
print(Reynold.."   "..Prandtl.."   "..Nusselt)
print("Heat transfer coeff: "..cw_heat_transfer_coeff)
print("Heat transfer: "..cw_heat_transfer /1000000000 .." GW")
print("T1: "..cooling_water_temp_outflow)
print("LMTD: "..LMTD)
print("----------------------------------------")
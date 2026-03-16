arguments = { ... }

condenser_volume = 1176 -- m³ 24*7*7
--condenser_steam_temperature = 310 -- K
steam_R = 461.5 -- J/(kg*K)

condenser_tube_ID = 0.019 -- inner diameter
condenser_tube_OD = 0.020 -- outer diameter
condenser_tube_length = 48 -- length, m. Condenser length is half of this.
n_condenser_tubes = 30000
n_vertical_tubes = 200

condenser_one_tube_crosssection = math.pi*(condenser_tube_ID/2)^2
condenser_tube_crosssection = condenser_one_tube_crosssection*n_condenser_tubes -- total crosssectional area for all tubes
condenser_tube_ID_area = math.pi * condenser_tube_ID * condenser_tube_length * n_condenser_tubes
condenser_tube_OD_area = math.pi * condenser_tube_OD * condenser_tube_length * n_condenser_tubes

cooling_water_temp_inflow = 20 -- °C

wall_thermal_conductivity = 17 -- Grade 7 Titanium (Ti-0.2Pd) - used for seawater
Rwall = (math.log(condenser_tube_OD/condenser_tube_ID))/(2*math.pi*wall_thermal_conductivity*condenser_tube_length*n_condenser_tubes)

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
circ_water_pump3 = comm_manager.getInput("cnd/circulation_water.txt", 3) -- boolean
circ_water_setpoint = comm_manager.getInput("cnd/circulation_water.txt", 4) -- number setpoint

-- wall temps
condenser_tube_ID_temp = comm_manager.getOutput("cnd/tube_ID_temp.txt", 1)
condenser_tube_OD_temp = comm_manager.getOutput("cnd/tube_OD_temp.txt", 1)

-- shell side steam stuff
steam_satP = comm_manager.getOutput("cnd/steam_satP.txt", 1)
steam_latent_heat = steam_properties.getLatentHeat(condenser_pressure/1000)
steam_satT = steam_properties.antoineT(steam_satP/1000)
steam_condensation_rate = comm_manager.getOutput("cnd/steam_condensation_rate.txt", 1)

-- Can add superheated steam temp...
condenser_steam_temperature = steam_satT



-- Tube side heat transfer
-- Use average temp between inflow & outflow to calculate values below !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
cooling_water_temp_outflow = math.min(condenser_tube_ID_temp - 0.1, (comm_manager.getOutput("cnd/cw_outflow_temp.txt", 1)))
cooling_water_temp_average = (cooling_water_temp_inflow + cooling_water_temp_outflow) / 2

cooling_water_density = steam_properties.getWaterProperties(cooling_water_temp_average, "density")
cooling_water_dynamic_viscosity = steam_properties.getWaterProperties(cooling_water_temp_average, "viscosity")
cooling_water_thermal_conductivity = steam_properties.getWaterProperties(cooling_water_temp_average, "conductivity")
cooling_water_specific_heat = (steam_properties.getWaterProperties(cooling_water_temp_average, "specificheat"))



-- Water side heat transfer, replace circ_water_setpoint with actual mass flow
cooling_water_flow_velocity = circ_water_setpoint / (cooling_water_density * condenser_tube_crosssection)

Reynold = (cooling_water_density * cooling_water_flow_velocity * condenser_tube_ID) / cooling_water_dynamic_viscosity
Prandtl = (cooling_water_specific_heat * cooling_water_dynamic_viscosity) / cooling_water_thermal_conductivity

-- Dittus–Boelter equation is most suitable for turbulent flow. Low (laminar) flow at Re < 10000 results in (supposedly) inaccurate heat transfer coefficients.
-- The Gnielinski correlation is preferable for laminar flow (supposedly) (not used)
Nusselt = 0.023 * Reynold^0.8 * Prandtl^0.4
cw_heat_transfer_coeff = Nusselt*(cooling_water_thermal_conductivity/condenser_tube_ID)





-- Shell side heat transfer
condensate_film_density = steam_properties.getWaterProperties(steam_satT, "density")
steam_density = condenser_steam_mass/condenser_volume
steam_specific_heat = steam_properties.getSpecificHeat(condenser_pressure/1000)
condensate_film_thermal_conductivity = steam_properties.getWaterProperties(steam_satT, "conductivity")
condensate_film_viscosity = steam_properties.getWaterProperties(steam_satT, "viscosity")
condensate_film_specific_heat = steam_properties.getWaterProperties(steam_satT, "specificheat")

steam_sat_condenser_OD_dT = math.max(steam_satT - condenser_tube_OD_temp, 0.01) -- prevent division by 0 
h_fg_eff = steam_latent_heat + 0.68 * (condensate_film_specific_heat/1000) * steam_sat_condenser_OD_dT

g_constant = 9.81
steam_heat_transfer_coefficient = n_vertical_tubes^(-1/6) * 0.725 * ((condensate_film_density*(condensate_film_density-steam_density) * g_constant * h_fg_eff * 1000 * (condensate_film_thermal_conductivity)^3)/(condensate_film_viscosity*condenser_tube_OD*(steam_sat_condenser_OD_dT)))^(1/4)





-- Shell & Tube side heat transfer coupling (Wall temp)
Rshell = 1/(steam_heat_transfer_coefficient*condenser_tube_OD_area)
--Rwall = (math.log(condenser_tube_OD/condenser_tube_ID))/(2*math.pi*wall_thermal_conductivity*condenser_tube_length*n_condenser_tubes)
--Rwall is constant, scroll up :3
Rtube = 1/(cw_heat_transfer_coeff*condenser_tube_ID_area)

heat_transfer = (steam_satT - cooling_water_temp_average) / (Rshell + Rwall + Rtube)

condenser_tube_OD_temp = steam_satT - heat_transfer * Rshell
condenser_tube_ID_temp = cooling_water_temp_average + heat_transfer * Rtube

alpha = 0.3 -- damping factor
cooling_water_temp_outflow = alpha * (cooling_water_temp_inflow + (heat_transfer / (circ_water_setpoint * cooling_water_specific_heat))) + (1 - alpha) * cooling_water_temp_outflow
cooling_water_temp_outflow = math.min(condenser_tube_ID_temp, cooling_water_temp_outflow)


Q_superheat = steam_inflow_rate * steam_inflow_quality * steam_specific_heat * (condenser_steam_temperature - steam_satT)

alpha = 0.3 -- damping factor
steam_condensation_rate = math.max(0, (alpha * ((heat_transfer - (Q_superheat*1000)) / (steam_latent_heat * 1000)) + (1 - alpha) * steam_condensation_rate))
hotwell_water_mass = hotwell_water_mass + ((steam_inflow_rate*(1-steam_inflow_quality)) - water_outflow_rate + steam_condensation_rate) * dT
condenser_steam_mass = math.max(0.1, (condenser_steam_mass + ((steam_inflow_rate*steam_inflow_quality) - steam_condensation_rate) * dT))

steam_satP = (condenser_steam_mass*steam_R*(steam_satT + 273.15))/condenser_volume
condenser_pressure = (condenser_steam_mass*steam_R*(condenser_steam_temperature + 273.15))/condenser_volume --mRT/V -> Pa





--save new variables
comm_manager.sendOutput("cnd/steam_condensation_rate.txt", 1, steam_condensation_rate)
comm_manager.sendOutput("cnd/cw_outflow_temp.txt", 1, cooling_water_temp_outflow)
comm_manager.sendOutput("cnd/hotwell_water_mass.txt", 1, hotwell_water_mass)
comm_manager.sendOutput("cnd/condenser_steam_mass.txt", 1, condenser_steam_mass)
comm_manager.sendOutput("cnd/condenser_pressure.txt", 1, condenser_pressure)
comm_manager.sendOutput("cnd/steam_satP.txt", 1, steam_satP)

comm_manager.sendOutput("cnd/tube_ID_temp.txt", 1, condenser_tube_ID_temp)
comm_manager.sendOutput("cnd/tube_OD_temp.txt", 1, condenser_tube_OD_temp)


print("Hotwell water mass: "..hotwell_water_mass)
print("steam cond rate: "..steam_condensation_rate)
print("cond steam mass: "..condenser_steam_mass)
print("cond pressure: "..condenser_pressure/1000 .." kPa")
print("circ water flow: "..circ_water_setpoint)
print("flow velocity "..cooling_water_flow_velocity.." m/s")
print(Reynold.."   "..Prandtl.."   "..Nusselt)
print("Heat transfer coeff water: "..cw_heat_transfer_coeff)
print("T1: "..cooling_water_temp_outflow)
print(h_fg_eff)
print(steam_heat_transfer_coefficient)
print("Heat transfer: "..heat_transfer /1000000000 .." GW")
print(condenser_tube_ID_temp)
print(condenser_tube_OD_temp)
print("Rshell: "..Rshell)
print("Rwall: "..Rwall)
print("Rtube: "..Rtube)
print("----------------------------------------")
arguments = { ... }
os.loadAPI("comm_manager.lua")
os.loadAPI("steam_properties.lua")

dT = tonumber(arguments[1])
data = tonumber(arguments[2])

local modem = peripheral.find("modem") or error("No modem attached", 0)
modem.open(10)

condenser_volume = 628.6 -- m³ => 24*7*7 = 1176m³ total volume, minus tube volume = 547.4m³
icnd_volume = 10 -- m³


steam_R = 461.5 -- J/(kg*K)
NCG_R = 286.9 -- J/(kg*K) for NCGs (air)
steam_molar_mass = 18.015 --kg/mol
ncg_molar_mass = 28.97 --kg/mol, this is for air (turbine sealing leakage)
atmospheric_P = 101325

condenser_tube_ID = 0.019 -- inner diameter
condenser_tube_OD = 0.020 -- outer diameter
condenser_tube_length = 48 -- length, m. Condenser length is half of this.
n_condenser_tubes = 30000
n_vertical_tubes = 200

condenser_one_tube_crosssection = math.pi*(condenser_tube_ID/2)^2
condenser_tube_crosssection = condenser_one_tube_crosssection*n_condenser_tubes -- total crosssectional area for all tubes
condenser_tube_ID_area = math.pi * condenser_tube_ID * condenser_tube_length * n_condenser_tubes
condenser_tube_OD_area = math.pi * condenser_tube_OD * condenser_tube_length * n_condenser_tubes

-- variable in the future
cooling_water_temp_inflow = 25 -- °C
TTD = 0
hotwell_outflow_temp = 25 -- °C

-- Titanium Grade 7 (Ti-0.2Pd) - used for seawater
wall_density = 4510          -- kg/m³
wall_specific_heat = 520     -- J/kg·K
wall_thermal_conductivity = 17

-- Titanium Grade 7 (Ti-0.2Pd) - used for seawater
wall_density = 4510          -- kg/m³
wall_specific_heat = 520     -- J/kg·K
wall_thermal_conductivity = 17
Rwall = (math.log(condenser_tube_OD/condenser_tube_ID))/(2*math.pi*wall_thermal_conductivity*condenser_tube_length*n_condenser_tubes)
A_wall_per_tube = (math.pi / 4) * (condenser_tube_OD^2 - condenser_tube_ID^2)
wall_thermal_mass = wall_density * wall_specific_heat * A_wall_per_tube * condenser_tube_length * n_condenser_tubes
-- density * volume * specific heat => thermal mass

--initial values
circ_water_pump1 = true
circ_water_pump2 = false
circ_water_pump3 = false
circ_water_pump4 = false

vacuum_breaker = 0

sjae_count = 0

car_count = 0

cooling_water_temp_outflow = 30

turbine_trip_signal = false

--read variables

local function nanOr(val, default)
    if val == "NaN" then return default else return tonumber(val) end
end

--condenser sim values
steam_inflow_rate = nanOr(comm_manager.getOutput("cnd/steam_inflow_rate.txt", 1), 1200)
bypass_flow_rate = 0
steam_inflow_quality = comm_manager.getOutput("cnd/steam_inflow_quality.txt", 1)
water_outflow_rate = comm_manager.getOutput("cnd/water_outflow_rate.txt", 1)
hotwell_water_mass = nanOr(comm_manager.getOutput("cnd/hotwell_water_mass.txt", 1), 5000)
condenser_steam_mass = nanOr(comm_manager.getOutput("cnd/condenser_steam_mass.txt", 1), 25)
condenser_pressure = nanOr(comm_manager.getOutput("cnd/condenser_pressure.txt", 1), 6000)
condenser_wall_temp = cooling_water_temp_inflow 
intercondenser_steam_mass = 10
intercondenser_ncg_mass = 1
intercondenser_pressure = 100000 -- Pa
icnd_steam_satP = 100000
steam_condensation_rate = nanOr(comm_manager.getOutput("cnd/steam_condensation_rate.txt", 1), 600)
ncg_mass = nanOr(comm_manager.getOutput("cnd/ncg_mass.txt", 1), 1)
condenser_tube_ID_temp = nanOr(comm_manager.getOutput("cnd/tube_ID_temp.txt", 1), 30)
condenser_tube_OD_temp = nanOr(comm_manager.getOutput("cnd/tube_OD_temp.txt", 1), 30)
steam_satP = nanOr(comm_manager.getOutput("cnd/steam_satP.txt", 1), 101000)



local CHANNEL = 10

local function sendValues()
    local fields = {
        { "steam_condensation_rate",        steam_condensation_rate },
        { "cooling_water_temp_inflow",      cooling_water_temp_inflow },
        { "cooling_water_temp_outflow",     cooling_water_temp_outflow },
        { "TTD",                            TTD },
        { "hotwell_water_mass",             hotwell_water_mass },
        { "condenser_steam_mass",           condenser_steam_mass },
        { "condenser_pressure",             condenser_pressure },
        { "steam_satP",                     steam_satP },
        { "ncg_mass",                       ncg_mass },
        { "sjae_mass_flow",                 sjae_mass_flow },
        { "condenser_steam_temperature",    condenser_steam_temperature },
        { "car_mass_flow",                  car_mass_flow },
        { "condenser_tube_ID_temp",         condenser_tube_ID_temp },
        { "condenser_tube_OD_temp",         condenser_tube_OD_temp },
        { "input_trip_turbine_lowvacuum",   turbine_trip_signal },
        { "sjaeA_mass_flow",                sjaeA_mass_flow },
        { "icnd_pressure",                  intercondenser_pressure },
    }

    local parts = {}
    for i, field in ipairs(fields) do
        parts[i] = field[1] .. ":" .. tostring(field[2] or 0)
    end

    modem.transmit(CHANNEL, 1, table.concat(parts, ";"))
end

function readUpdates()
    while true do
        local _, _, channel, _, message = os.pullEvent("modem_message")

        local state = {}

        if channel == 2 then
            for pair in string.gmatch(message, "[^;]+") do
                local key, value = string.match(pair, "([^:]+):([^:]+)")
                if key and value then
                    state[key] = tonumber(value) or value
                end
            end

            turbine_rpm = state.rpm
            if turbine_rpm > 0 and condenser_pressure > 12000 then
                turbine_trip_signal = true
            else
                turbine_trip_signal = false
            end

            circ_water_pump1 = state.input_cw_pump_1
            circ_water_pump2 = state.input_cw_pump_2
            circ_water_pump3 = state.input_cw_pump_3
            circ_water_pump4 = state.input_cw_pump_4

            vacuum_breaker = state.input_vacuum_breaker

            sjae_count = 0
            if state.input_sjae_1 == "true" then sjae_count = sjae_count + 1 end
            if state.input_sjae_2 == "true" then sjae_count = sjae_count + 1 end
            if state.input_sjae_3 == "true" then sjae_count = sjae_count + 1 end
            if state.input_sjae_4 == "true" then sjae_count = sjae_count + 1 end

            sjae_A = state.input_sjae_A
            sjae_B = state.input_sjae_B
            car_count = 0

            if state.input_car_1 == "true" then car_count = car_count + 1 end
            if state.input_car_2 == "true" then car_count = car_count + 1 end

            steam_inflow_rate = state.crossover_pipe_outflow
            bypass_flow_rate = state.bypass_flow
        end
    end
end

function simLoop()
    while true do
        -- =====================
        -- == CIRCWATER PUMPS ==
        -- =====================
        
        --input values (pumps)
        count = 0
        if circ_water_pump1 == "true" then count = count + 1 end
        if circ_water_pump2 == "true" then count = count + 1 end
        if circ_water_pump3 == "true" then count = count + 1 end
        if circ_water_pump4 == "true" then count = count + 1 end
        circ_water_setpoint = count * 9000 + 1
        
        
        
        
        
        
        
        
        -- shell side steam stuff
        steam_latent_heat = steam_properties.getLatentHeat(condenser_pressure/1000)
        steam_satT = steam_properties.antoineT(steam_satP/1000)

        
        
        -- Can add superheated steam temp...
        condenser_steam_temperature = steam_satT
        
        
        -- SJAE
        motive_flow_per_sjae = 30
        
        local sjae_motive_flow = motive_flow_per_sjae * sjae_count
        local suction_fraction_0 = 0.05
        local sjae_motive_pressure = 7100000
        local sjae_discharge_pressure = intercondenser_pressure
        suction_fraction = suction_fraction_0*((condenser_pressure / 6000)^0.3)*((sjae_motive_pressure / 7100000)^0.5)*((sjae_discharge_pressure / 101000)^(-0.6))
        sjae_mass_flow = suction_fraction * sjae_motive_flow


        -- SJAE A/B
        local sjaeA_motive_flow = motive_flow_per_sjae
        local suction_fraction_0 = 0.05
        local sjae_motive_pressure = 7100000
        local sjaeA_discharge_pressure = 101000
        suction_fraction = suction_fraction_0*((intercondenser_pressure / 80000)^0.3)*((sjae_motive_pressure / 7100000)^0.5)*((sjaeA_discharge_pressure / 101000)^(-0.6))
        sjaeA_mass_flow = suction_fraction * sjaeA_motive_flow
        
        -- CAR
        if condenser_pressure > 7000 then
            car_mass_flow = car_count * (math.log(condenser_pressure-7000))
        else
            car_mass_flow = 0
        end
        
        
        -- Vacuum breaker
        if vacuum_breaker == 0 then
            vacuum_breaker_flow = 0
        elseif condenser_pressure < atmospheric_P then
            discharge_coeff = 0.7
            vacuum_breaker_orifice_area = (vacuum_breaker/6000)
            vacuum_breaker_flow = math.max(0, (discharge_coeff * vacuum_breaker_orifice_area * atmospheric_P * (math.sqrt((2.8/(0.4*NCG_R*20+273.15))*(((condenser_pressure/atmospheric_P)^1.42857143)-(condenser_pressure/atmospheric_P)^5)))))
        else 
            vacuum_breaker_flow = 0
        end
        
        ncg_inleakage = math.max(0, -((condenser_pressure/1000)-101)*0.001)
        ncg_inleakage = ncg_inleakage + vacuum_breaker_flow
        
        -- Tube side heat transfer
        cooling_water_temp_outflow = math.min(condenser_tube_ID_temp, (cooling_water_temp_outflow))
        cooling_water_temp_average = (cooling_water_temp_inflow + cooling_water_temp_outflow) / 2
        TTD = steam_satT - cooling_water_temp_outflow
        
        cooling_water_density = steam_properties.getWaterProperties(cooling_water_temp_average, "density")
        cooling_water_dynamic_viscosity = steam_properties.getWaterProperties(cooling_water_temp_average, "viscosity")
        cooling_water_thermal_conductivity = steam_properties.getWaterProperties(cooling_water_temp_average, "conductivity")
        cooling_water_specific_heat = (steam_properties.getWaterProperties(cooling_water_temp_average, "specificheat"))
        
        
        
        -- Tube side heat transfer, replace circ_water_setpoint with actual mass flow
        cooling_water_flow_velocity = circ_water_setpoint / (cooling_water_density * condenser_tube_crosssection)
        
        Reynold = (cooling_water_density * cooling_water_flow_velocity * condenser_tube_ID) / cooling_water_dynamic_viscosity
        Prandtl = (cooling_water_specific_heat * cooling_water_dynamic_viscosity) / cooling_water_thermal_conductivity
        
        -- Dittus–Boelter equation is most suitable for turbulent flow. Low (laminar) flow at Re < 10000 results in (supposedly) inaccurate heat transfer coefficients.
        -- The Gnielinski correlation is preferable for laminar flow (supposedly) (not used)
        Nusselt = 0.023 * Reynold^0.8 * Prandtl^0.4
        
        -- NCG heat transfer degradation
        local total_gas_mass = condenser_steam_mass + ncg_mass

        if total_gas_mass <= 0 or ncg_mass <= 0 then
            ncg_fraction = 0
            f_NCG = 1
        else
            ncg_fraction = ncg_mass / total_gas_mass

            -- Numerical protection
            ncg_fraction = math.max(0, math.min(0.95, ncg_fraction))

            local steam_to_ncg_ratio = steam_molar_mass / ncg_molar_mass
            local ncg_ratio = ncg_fraction / (1 - ncg_fraction)

            local term1 = (1 - ncg_fraction)^0.95
            local term2 = (1 + ncg_ratio * steam_to_ncg_ratio)^(-0.5)

            f_NCG = term1 * term2

            -- Prevent total collapse of heat transfer due to numerical spikes
            f_NCG = math.max(0.01, math.min(1, f_NCG))
        end

        cw_heat_transfer_coeff = f_NCG * Nusselt *
            (cooling_water_thermal_conductivity / condenser_tube_ID)
        
        
        
        
        
        -- Shell side heat transfer
        condensate_film_density = steam_properties.getWaterProperties(steam_satT, "density")
        steam_density = condenser_steam_mass/condenser_volume
        steam_specific_heat = steam_properties.getSpecificHeat(condenser_pressure/1000)
        condensate_film_thermal_conductivity = steam_properties.getWaterProperties(steam_satT, "conductivity")
        condensate_film_viscosity = steam_properties.getWaterProperties(steam_satT, "viscosity")
        condensate_film_specific_heat = steam_properties.getWaterProperties(steam_satT, "specificheat")
        
        local min_dT = 2 -- minimum dT - prevent division by zero
        steam_sat_condenser_OD_dT = math.sqrt((steam_satT - condenser_tube_OD_temp)^2 + (min_dT)^2)
        h_fg_eff = steam_latent_heat + 0.68 * (condensate_film_specific_heat/1000) * steam_sat_condenser_OD_dT
        
        g_constant = 9.81
        local density_difference = math.max(0.001, condensate_film_density-steam_density)

        steam_heat_transfer_coefficient = n_vertical_tubes^(-1/6) * 0.725 * ((condensate_film_density*(density_difference) * g_constant * h_fg_eff * 1000 * (condensate_film_thermal_conductivity)^3)/(condensate_film_viscosity*condenser_tube_OD*(steam_sat_condenser_OD_dT)))^(1/4)
        

        
        -- Shell & Tube side heat transfer coupling (Wall temp)
        Rshell = 1/(steam_heat_transfer_coefficient*condenser_tube_OD_area)
        Rtube = 1/(cw_heat_transfer_coeff*condenser_tube_ID_area)

        --Rwall = (math.log(condenser_tube_OD/condenser_tube_ID))/(2*math.pi*wall_thermal_conductivity*condenser_tube_length*n_condenser_tubes)
        --Rwall is constant, scroll up :3
        Rwall_half = Rwall / 2 -- 1/2 for each side - water & steam side

        condenser_tube_OD_temp = (steam_satT / Rshell + condenser_wall_temp / Rwall_half) / (1/Rshell + 1/Rwall_half)
        condenser_tube_ID_temp = (cooling_water_temp_average / Rtube + condenser_wall_temp / Rwall_half) / (1/Rtube + 1/Rwall_half)

        Q_steam = math.max(0, (steam_satT - condenser_tube_OD_temp) / Rshell)
        Q_water = math.max(0, (condenser_tube_ID_temp - cooling_water_temp_average) / Rtube)

        condenser_wall_temp = condenser_wall_temp + (Q_steam - Q_water) / wall_thermal_mass * dT
        

        


        condenser_tube_OD_temp = steam_satT - Q_steam * Rshell
        condenser_tube_ID_temp = cooling_water_temp_average + Q_water * Rtube
        
        local alpha = 0.3 -- damping factor
        cooling_water_temp_outflow = alpha * (cooling_water_temp_inflow + (Q_water / (circ_water_setpoint * cooling_water_specific_heat))) + (1 - alpha) * cooling_water_temp_outflow
        cooling_water_temp_outflow = math.min(condenser_tube_ID_temp, cooling_water_temp_outflow)
        
        
        Q_superheat = steam_inflow_rate * steam_inflow_quality * steam_specific_heat * (condenser_steam_temperature - steam_satT)
        
        local alpha = 0.1 -- damping factor
        steam_condensation_rate = math.max(0, (alpha * ((Q_steam - (Q_superheat*1000)) / (steam_latent_heat * 1000)) + (1 - alpha) * steam_condensation_rate))
        hotwell_water_mass = hotwell_water_mass + ((steam_inflow_rate*(1-steam_inflow_quality)) - water_outflow_rate + steam_condensation_rate) * dT
        condenser_steam_mass = math.max(1, (condenser_steam_mass + (((steam_inflow_rate*steam_inflow_quality) - bypass_flow_rate) - steam_condensation_rate) * dT))
        
        steam_satP = (condenser_steam_mass*steam_R*(steam_satT + 273.15))/condenser_volume
        
        
        local pressure_steam = (condenser_steam_mass*steam_R*(condenser_steam_temperature + 273.15))/condenser_volume --mRT/V -> Pa
        local pressure_ncg = (ncg_mass * NCG_R * (condenser_steam_temperature + 273.15))/condenser_volume--mRT/V -> Pa
        
        condenser_pressure = pressure_steam + pressure_ncg  -- Pa
        
        
        -- SJAE
        local n_ncg   = ncg_mass / ncg_molar_mass -- ncg moles
        local n_steam = condenser_steam_mass / steam_molar_mass -- steam moles
        local y_ncg   = n_ncg / (n_ncg + n_steam)  -- mole/volume fraction
        local y_steam = 1 - y_ncg
        local mixture_molar_mass = y_steam * steam_molar_mass 
                                 + y_ncg * ncg_molar_mass
        local sjae_ncg_extracted   = sjae_mass_flow * y_ncg * (ncg_molar_mass / mixture_molar_mass)
        local sjae_steam_extracted = sjae_mass_flow * (1 - y_ncg) * (steam_molar_mass / mixture_molar_mass) -- use this to model the intercondenser later
        





        -- SJAE STAGE 2A
        local n_ncgA   = intercondenser_ncg_mass / ncg_molar_mass -- ncg moles
        local n_steamA = intercondenser_steam_mass / steam_molar_mass -- steam moles
        local y_ncgA   = n_ncgA / (n_ncgA + n_steamA)  -- mole fraction
        local y_steam = 1 - y_ncg
        local mixture_molar_mass = y_steam * steam_molar_mass 
                                 + y_ncg * ncg_molar_mass
        local sjae_ncg_extractedA   = sjaeA_mass_flow * y_ncgA * (ncg_molar_mass / mixture_molar_mass)
        local sjae_steam_extractedA = sjaeA_mass_flow * (1 - y_ncgA) * (steam_molar_mass / mixture_molar_mass) -- use this to model the intercondenser later








        intercondenser_steam_mass = intercondenser_steam_mass + (sjae_steam_extracted - sjae_steam_extractedA) * dT
        intercondenser_ncg_mass = intercondenser_ncg_mass + (sjae_ncg_extracted - sjae_ncg_extractedA) * dT

        icnd_steam_satT = steam_properties.antoineT(icnd_steam_satP/1000)
        icnd_steam_satP = (intercondenser_steam_mass*steam_R*(icnd_steam_satT + 273.15))/icnd_volume

        icnd_steam_temperature = icnd_steam_satT

        local icnd_pressure_steam = (intercondenser_steam_mass*steam_R*(icnd_steam_temperature + 273.15))/icnd_volume --mRT/V -> Pa
        local icnd_pressure_ncg = (intercondenser_ncg_mass * NCG_R * (icnd_steam_temperature + 273.15))/icnd_volume --mRT/V -> Pa


        intercondenser_pressure = icnd_pressure_steam + icnd_pressure_ncg  -- Pa

        







    

    
        -- CAR
        local n_ncg   = ncg_mass / ncg_molar_mass -- ncg moles
        local n_steam = condenser_steam_mass / steam_molar_mass -- steam moles
        local y_ncg   = n_ncg / (n_ncg + n_steam)  -- mole/volume fraction
        local y_steam = 1 - y_ncg
        local mixture_molar_mass = y_steam * steam_molar_mass 
                                 + y_ncg * ncg_molar_mass
        local car_ncg_extracted = car_mass_flow * y_ncg * (ncg_molar_mass / mixture_molar_mass)
        local car_steam_extracted = car_mass_flow * (1 - y_ncg) * (steam_molar_mass / mixture_molar_mass)
        
        ncg_mass = ncg_mass + (ncg_inleakage - sjae_ncg_extracted - car_ncg_extracted) * dT
        condenser_steam_mass = math.max(1, (condenser_steam_mass - (sjae_steam_extracted + car_steam_extracted) * dT))

        if data == 1 then
            print("Hotwell water mass: "..hotwell_water_mass)
            print("steam cond rate: "..steam_condensation_rate)
            print("cond steam mass: "..condenser_steam_mass)
            print("cond pressure: "..condenser_pressure/1000 .." kPa")
            print("circ water flow: "..circ_water_setpoint)
            print("flow velocity "..cooling_water_flow_velocity.." m/s")
            print(Reynold.."   "..Prandtl.."   "..Nusselt)
            print("Heat transfer coeff water: "..cw_heat_transfer_coeff)
            print("Heat transfer coeff steam: "..steam_heat_transfer_coefficient)
            print("NCG Fraction: "..ncg_fraction.." m: "..ncg_mass)
            print("CW Outflow temp: "..cooling_water_temp_outflow)
            print("Heat transfer: "..(Q_steam + Q_water)/2 /1000000000 .." GW")
            print("SJAE: "..sjae_mass_flow.." CAR: "..car_mass_flow)
            print("SJAE NCG: "..sjae_ncg_extracted.." CAR: "..car_ncg_extracted)
            print("SJAE STEAM: "..sjae_steam_extracted.." CAR: "..car_steam_extracted)
            print(intercondenser_pressure/1000)
            print(intercondenser_steam_mass)
            print(intercondenser_ncg_mass)
        end

        sendValues()


        shell.run("sjae.lua")

        sleep(dT)

    end
end


while true do
    parallel.waitForAny(simLoop, readUpdates)
end



arguments = { ... }
os.loadAPI("comm_manager.lua")
os.loadAPI("steam_properties.lua")

local modem = peripheral.find("modem") or error("No modem attached", 0)
modem.open(2)

dT = tonumber(arguments[1])
data = tonumber(arguments[2])

------------------------------
-- DESIGN VALUES (CONSTANT) --
------------------------------

condenser_volume = 628.6 -- m³ => 24*7*7 = 1176m³ total volume, minus tube volume = 547.4m³
crossover_pipe_volume = 100 -- m³
steam_line_volume = 200 -- m³
isentropic_efficiency = 0.92
steam_R = 461.5 -- J/(kg*K)


------------------------------------
-- LOAD SAVED VALUES FROM STORAGE --
------------------------------------

rpm = tonumber(comm_manager.getOutput("trb/rpm.txt", 1))
angular_velocity = tonumber(comm_manager.getOutput("trb/rpm.txt", 2))
crossover_pipe_mass = tonumber(comm_manager.getOutput("trb/crossover_pipe.txt", 1))
crossover_pipe_pressure = tonumber(comm_manager.getOutput("trb/crossover_pipe.txt", 2))
msl_steam_mass = tonumber(comm_manager.getOutput("trb/msl_steam_mass.txt", 1))
msl_pressure = tonumber(comm_manager.getOutput("trb/msl_pressure.txt", 1))
msiv_flow = comm_manager.getOutput("rct/steam_outflow.txt", 1)
lp_trb_outlet_pressure = tonumber(comm_manager.getOutput("cnd/condenser_pressure.txt", 1)) / 1000
hp_casing_temp = tonumber(comm_manager.getOutput("trb/hp_casing_temp.txt", 1))
condenser_ncg_mass = comm_manager.getOutput("cnd/ncg_mass.txt", 1)
condenser_steam_mass = comm_manager.getOutput("cnd/condenser_steam_mass.txt", 1)

-- set initial variables
condenser_pressure = 4000
trip = "false"
synchronized = "false"
turbine_trip = "false"
speed_setpoint = 0
trb_steam_inflow = 0
crossover_extraction = 0
fwp_1_lp_trb_steam_inflow = 0
fwp_2_lp_trb_steam_inflow = 0


-- SEND OUTPUT VALUES TO COMM SERVER
local CHANNEL = 10

local function sendValues()
    local fields = {
        { "rpm",                    rpm },
        { "angular_velocity",       angular_velocity },
        { "generator_power",        generator_power or 0 },
        { "crossover_pipe_outflow", crossover_pipe_outflow },
        { "crossover_pipe_pressure",crossover_pipe_pressure },
        { "crossover_pipe_mass",    crossover_pipe_mass },
        { "hp_casing_temp",         hp_casing_temp },
        { "msl_pressure",           msl_pressure },
        { "msl_steam_mass",         msl_steam_mass },
        { "input_turbine_trip",     turbine_trip },
        { "turbine_steam_inflow",   trb_steam_inflow},
        { "bypass_flow",            bypass_flow_setpoint},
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
            manual_trip = state.input_trip_turbine_manual 
            low_vacuum_trip = state.input_trip_turbine_lowvacuum



            -- Protection system trip <example: low vacuum> gets detected by the turbine control panel -> control panel issues a manual trip (which sends a trip signal) so the operator can reset it
            -- scuffed implementation? probably
            if turbine_trip == "false" and trb_steam_inflow > 1 then
                -- Only set a trip "reason" if the previous trip is "false", and if there's steam flow through the turbine

                if low_vacuum_trip == "true" then 
                    turbine_trip = "Low vacuum"



                elseif manual_trip == "true" then -- keep manual trip last
                    turbine_trip = "Manual trip"
                end
            end

            if manual_trip == "false" then -- reset condition when manual trip clears
                turbine_trip = "false" -- operator reset
            end


            synchronized = state.input_synchronized 
            condenser_steam_mass = state.condenser_steam_mass or condenser_steam_mass
            condenser_ncg_mass = state.condenser_ncg_mass or condenser_ncg_mass
            condenser_pressure = state.condenser_pressure or condenser_pressure
            speed_setpoint_raw = state.input_speed_setpoint
            ramp_rate_raw = state.input_ramp_rate
            pressure_setpoint = state.input_pressure_setpoint

            fwp_1_lp_trb_steam_inflow = state.fwp_1_lp_trb_steam_inflow
            fwp_2_lp_trb_steam_inflow = state.fwp_2_lp_trb_steam_inflow
        end
    end
end


---------------------
-- PID CONTROLLERS --
---------------------
speed_setpoint_raw = 3000
speed_setpoint_raw_old = 3000
speed_setpoint = 3000
ramp_rate = 1

turbine_flow_setpoint = 0
pressure_setpoint = 0
bypass_flow_setpoint = 0

rpm = 0
rpm_old = 0
rpm_integral = 0

msl_pressure = 7100
msl_pressure_old = 7100
pressure_integral = 0

turbine_rpm_feedforward_table = { -- RPM, base flow, deprecated
    {0, 0},
    {100, 0.301},
    {200, 0.74},
    {300, 1.32},
    {400, 2.07},
    {500, 2.99},
    {600, 4.2},
    {700, 5.6325},
    {800, 7.065},
    {900, 8.4975},
    {1000, 9.93},
    {1100, 12.176},
    {1200, 14.422},
    {1300, 16.668},
    {1400, 18.914},
    {1500, 21.16},
    {1600, 24.398},
    {1700, 27.636},
    {1800, 30.874},
    {1900, 34.112},
    {2000, 37.35},
    {2100, 41.48},
    {2200, 45.61},
    {2300, 49.74},
    {2400, 53.87},
    {2500, 58},
    {2600, 63.282},
    {2700, 68.564},
    {2800, 73.846},
    {2900, 79.128},
    {3000, 84.41},
    {3100, 89.692},
    {3200, 94.974},
    {3300, 100.256},
    {3400, 105.538},
    {3500, 110.82},
    {3600, 116.102},
    {3700, 121.384},
    {3800, 126.666},
    {3900, 131.948},
    {4000, 137.23}
}

function linearInterpolation(value, table) -- deprecated
    if value <= table[1][1] then
        return table[1][2]
    elseif value >= table[#table][1] then
        return table[#table][2]
    end
    
    for i = 1, #table - 1 do
        local value0, output0 = table[i][1], table[i][2]
        local value1, output1 = table[i+1][1], table[i+1][2]

        if value >= value0 and value <= value1 then
            local output = output0 + (output1 - output0) * (value - value0) / (value1 - value0)
            return output
        end
    end
end

function pid(setpoint, processVariable, integral_old, processVariable_old, Kp, Ki, Kd, feedforward)
    local pid_error = setpoint - processVariable
    local integral = integral_old + pid_error * dT
    local derivative = -(processVariable - processVariable_old) / dT
    if feedforward ==  nil then
        feedforward = 0
    end
    local output = (Kp * pid_error + Ki * integral + Kd * derivative) + feedforward
    return output, integral
end


function autoControlLoop()

    main_rpm_setpoint = speed_setpoint_raw

    if turbine_trip == "false" then -- set setpoint to zero on trip
    else
        main_rpm_setpoint = 0
    end


    -- === RPM RATE SETPOINT === --
    -- let the PID control RPM rate instead of RPM directly
    -- results in much smoother control without overshooting even if not tuned well 
    local alpha = 0.5
    main_rpm_smoothed = main_rpm_smoothed + alpha * (main_rpm - main_rpm_smoothed) -- RR1
    local main_rpm_error = main_rpm_setpoint - main_rpm_smoothed


    if ramp_rate_raw == 1 then tau = 1 end
    if ramp_rate_raw == 2 then tau = 10 end
    if ramp_rate_raw == 3 then tau = 100 end
    local phi = 30 -- midpoint (RPM error) of deceleration curve


    main_rpm_rate = (main_rpm_smoothed - main_rpm_smoothed_old) / dT                     -- rpm/sec actual RR1
    main_rpm_rate_setpoint = tau*math.tanh(main_rpm_error/phi)^2                    -- rpm/sec target
    if main_rpm_error < 0 then main_rpm_rate_setpoint = main_rpm_rate_setpoint * -1 end -- handle negative rate target

    local Kp = 1

    if main_rpm_setpoint == 0 then flow_setpoint_raw = 0 -- zero flow at zero rpm
    else
        flow_setpoint_raw, main_rpm_error * Kp 
    end


    alpha = 0.2
    turbine_flow_setpoint = turbine_flow_setpoint + alpha * (math.max(0, flow_setpoint_raw) - turbine_flow_setpoint)

    main_rpmmain_rpm_smoothed_old_old = main_rpm_smoothed







    
    -- pressure control, bypass flow setpoint
    pressure_setpointP = comm_manager.getInput("trb/setpoints.txt", 8)
    pressure_setpointI = comm_manager.getInput("trb/setpoints.txt", 9)
    pressure_setpointD = comm_manager.getInput("trb/setpoints.txt", 10)

    pressure_feedforward = msiv_flow - trb_steam_inflow

    bypass_flow_setpoint_raw, pressure_integral = pid(pressure_setpoint, msl_pressure, pressure_integral, msl_pressure_old, pressure_setpointP, pressure_setpointI, pressure_setpointD, pressure_feedforward)

    bypass_flow_setpoint = math.min(0, bypass_flow_setpoint_raw)

    msl_pressure_old = msl_pressure
end
---------------------
-- PID CONTROLLERS --
---------------------





------------------------
-- PHYSICS SIMULATION --
------------------------
function simLoop()
    while true do
        autoControlLoop()
        if turbine_trip == "false" then 
            if synchronized == "true" then
                trb_steam_inflow = math.min(800, trb_steam_inflow + 1)
            else
                trb_steam_inflow = turbine_flow_setpoint
            end
        else
            trb_steam_inflow = 0 
            synchronized = "false"
        end

        


        -- MSIV & MSL stuff
        msl_steam_mass = msl_steam_mass + (msiv_flow - trb_steam_inflow + bypass_flow_setpoint) * dT
        local sat_T = steam_properties.antoineT(msl_pressure) + 273.15
        msl_pressure = ((msl_steam_mass * steam_R * sat_T) / steam_line_volume) /1000 -- convert to kpa
        
        -- EXTRACTION STEAM FLOWS
        crossover_extraction = fwp_1_lp_trb_steam_inflow + fwp_2_lp_trb_steam_inflow
        
        
        hp_trb_inlet_pressure = msl_pressure -- inlet pressure, kpa
        hp_trb_outlet_pressure = crossover_pipe_pressure
        
        
        
        
        -- HP turbine sim
        hp_trb_inlet_enthalpy = steam_properties.getVaporEnthalpy(hp_trb_inlet_pressure)
        hp_trb_inlet_entropy = steam_properties.getSatVaporEntropy(hp_trb_inlet_pressure)
        hp_trb_outlet_entropy = hp_trb_inlet_entropy --  the turbine is an isentropic process, so inlet and outlet entropy are equal
        
        -- isentropic outlet quality from entropy conservation
        hp_trb_outlet_sf = steam_properties.getSatLiquidEntropy(math.max(1.1, hp_trb_outlet_pressure))
        hp_trb_outlet_sfg = steam_properties.getSatVaporEntropy(math.max(1.1, hp_trb_outlet_pressure)) - hp_trb_outlet_sf
        hp_trb_outlet_quality_isentropic = (hp_trb_inlet_entropy -  hp_trb_outlet_sf) / hp_trb_outlet_sfg
        
        -- isentropic outlet enthalpy from that quality
        hp_trb_outlet_hf  = steam_properties.getSatLiquidEnthalpy(math.max(1.1, hp_trb_outlet_pressure))
        hp_trb_outlet_hfg = steam_properties.getLatentHeat(math.max(1.1, hp_trb_outlet_pressure))
        hp_trb_outlet_enthalpy_isentropic = hp_trb_outlet_hf + hp_trb_outlet_quality_isentropic * hp_trb_outlet_hfg
        
        hp_trb_outlet_enthalpy_ideal = (hp_trb_inlet_enthalpy - isentropic_efficiency * (hp_trb_inlet_enthalpy - hp_trb_outlet_enthalpy_isentropic))
        
        
        -- steam/casing heat transfer
        hp_trb_average_pressure = (hp_trb_inlet_pressure + hp_trb_outlet_pressure) / 2
        steam_satT = steam_properties.antoineT(hp_trb_average_pressure)
        hp_casing_mass = 10000
        hp_casing_specific_heat = 500
         
        steam_latent_heat = steam_properties.getLatentHeat(hp_trb_average_pressure/1000)
        condensate_enthalpy = steam_properties.getSatLiquidEnthalpy(hp_trb_average_pressure/1000)
        casing_height = 2
        hp_casing_surface_area = 100
        
        condensate_film_density = steam_properties.getWaterProperties(steam_satT, "density")
        steam_density = steam_properties.getSteamDensity(hp_trb_average_pressure/1000)
        condensate_film_thermal_conductivity = steam_properties.getWaterProperties(steam_satT, "conductivity")
        condensate_film_viscosity = steam_properties.getWaterProperties(steam_satT, "viscosity")
        condensate_film_specific_heat = steam_properties.getWaterProperties(steam_satT, "specificheat")
        
        steam_sat_casing_dT = math.max(0, steam_satT - hp_casing_temp)
        h_fg_eff = steam_latent_heat + 0.68 * (condensate_film_specific_heat/1000) * steam_sat_casing_dT
        
        g_constant = 9.81
        
        if steam_sat_casing_dT == 0 then
            Q = 0
        else
            steam_heat_transfer_coefficient = 0.943 * ((condensate_film_density*(condensate_film_density-steam_density) * g_constant * h_fg_eff * 1000 * (condensate_film_thermal_conductivity)^3)/(condensate_film_viscosity*casing_height*(steam_sat_casing_dT)))^(1/4)
            -- Nusselt, vertical plate with casing height as L    
            Q_max = trb_steam_inflow * (hp_trb_outlet_enthalpy_ideal*1000 - condensate_enthalpy*1000)
            Q = math.min(Q_max, (steam_heat_transfer_coefficient * hp_casing_surface_area * steam_sat_casing_dT))
        end
        hp_casing_temp = hp_casing_temp + (Q / (hp_casing_mass * hp_casing_specific_heat)) * dT -0.01
                
        -- actual outlet enthalpy
        if tonumber(trb_steam_inflow) > 0 then
            hp_trb_outlet_enthalpy = (hp_trb_inlet_enthalpy - isentropic_efficiency * (hp_trb_inlet_enthalpy - hp_trb_outlet_enthalpy_isentropic)) - ((Q/1000)/trb_steam_inflow)
        else
            hp_trb_outlet_enthalpy = hp_trb_outlet_enthalpy_ideal
        end
        
        -- actual outlet quality
        hp_trb_outlet_steam_quality = math.max(0, (hp_trb_outlet_enthalpy - hp_trb_outlet_hf) / hp_trb_outlet_hfg)
        
        
        
        
        lp_trb_outlet_pressure = condenser_pressure / 1000
        
        crossover_pipe_inflow = trb_steam_inflow * hp_trb_outlet_steam_quality
        
        C = 14.2 -- turbine design coefficient
        local steam_T = steam_properties.antoineT(crossover_pipe_pressure) + 273.15
        
        crossover_pipe_pressure = ((crossover_pipe_mass*steam_R*(steam_T))/crossover_pipe_volume)/1000 -- convert to kpa
        if crossover_pipe_pressure < lp_trb_outlet_pressure then crossover_pipe_pressure = lp_trb_outlet_pressure end
        
        crossover_pipe_outflow = C * math.sqrt(((crossover_pipe_pressure^2) - (lp_trb_outlet_pressure^2))/steam_T)
        
        
        crossover_pipe_mass = math.max(1, (crossover_pipe_mass + (crossover_pipe_inflow - crossover_pipe_outflow - crossover_extraction) * dT))
        
        
        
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
        
        hp_power = hp_deltah * trb_steam_inflow - (Q/1000)
        lp_power = lp_deltah * crossover_pipe_outflow
        
        trb_power = lp_power + hp_power
        
        
        
        local condenser_gas_density = (condenser_ncg_mass + condenser_steam_mass) / condenser_volume
        
        
        
        C_windage = 10
        windage_torque = C_windage * condenser_gas_density * (angular_velocity^2)
        
        inertia = 100000 -- kg*m²
        trb_torque = (trb_power*1000)/(math.max(10, angular_velocity))
        
        friction_torque = angular_velocity * 600 + 20000
        
        if synchronized == "true" then
            -- Determine the turbine power required to keep the turbine spinning at 3000RPM
            local sync_rpm = 3000
            local sync_angular_velocity = sync_rpm * (2 * math.pi) / 60
            local sync_power = ((sync_angular_velocity/1000) * (600*sync_angular_velocity + 20000 + C_windage * condenser_gas_density * sync_angular_velocity^2))
            rpm = sync_rpm
            angular_velocity = sync_angular_velocity
            generator_power = (trb_power - sync_power)/1000
        else
            alpha = (trb_torque-friction_torque - windage_torque)/inertia
        
            angular_velocity = math.max(0, (angular_velocity + alpha * dT))
            if angular_velocity == nil then angular_velocity = 0 end
            
            rpm = angular_velocity * 60 / (2 * math.pi)
            frequency = angular_velocity / (2 * math.pi)  -- Hz
            generator_power = 0
        end

        if data == 1 then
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
            print("RPM: "..rpm)
            print("MAIN PRS: "..msl_pressure .." kPa")
            print(Q / 1000000 .. " MW")
            print("BYPASS: "..bypass_flow_setpoint)
            print("TRB FLOW: "..trb_steam_inflow)
            print("MSIV mdot: "..msiv_flow)
            print(speed_setpoint)
        end



        sendValues()


        sleep(dT)

    end
end


while true do
    parallel.waitForAny(simLoop, readUpdates)
end



arguments = { ... }
os.loadAPI("comm_manager.lua")
os.loadAPI("steam_properties.lua")

local modem = peripheral.find("modem") or error("No modem attached", 0)
modem.open(5)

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

local channel, initState

repeat
    local _, _, receivedChannel, _, receivedMessage = os.pullEvent("modem_message")

    if receivedChannel == 5 then
        channel = receivedChannel
        initState = receivedMessage
    end
until channel == 5

main_rpm = initState.main_rpm
angular_velocity = initState.angular_velocity
crossover_pipe_mass = initState.crossover_pipe_mass
crossover_pipe_pressure = initState.crossover_pipe_pressure
msl_steam_mass = initState.msl_steam_mass
msl_pressure = initState.msl_pressure
msiv_flow = initState.msiv_flow
lp_trb_outlet_pressure = initState.condenser_pressure / 1000
hp_casing_temp = initState.hp_casing_temp
condenser_ncg_mass = initState.ncg_mass
condenser_steam_mass = initState.condenser_steam_mass
condenser_pressure = initState.condenser_pressure

-- set local variables
trip = "false"
crossover_extraction = 0

-- set inputs
synchronized = initState.input_synchronized
turbine_trip = initState.input_turbine_trip
speed_setpoint = initState.input_speed_setpoint
trb_steam_inflow = initState.turbine_steam_inflow
fwp_1_lp_trb_steam_inflow = initState.fwp_1_lp_trb_steam_inflow
fwp_2_lp_trb_steam_inflow = initState.fwp_2_lp_trb_steam_inflow


-- SEND OUTPUT VALUES TO COMM SERVER
local CHANNEL = 11

local function sendValues()
    local fields = {
        generator_power = generator_power or 0,

        crossover_pipe_outflow = crossover_pipe_outflow or 0,
        crossover_pipe_pressure = crossover_pipe_pressure or 0,
        crossover_pipe_mass = crossover_pipe_mass or 0,

        hp_casing_temp = hp_casing_temp or 0,

        msl_pressure = msl_pressure or 0,
        msl_steam_mass = msl_steam_mass or 0,

        input_turbine_trip = turbine_trip or 0,

        turbine_steam_inflow = trb_steam_inflow or 0,
        bypass_flow = bypass_flow_setpoint or 0,

        main_rpm = main_rpm or 0,
        angular_velocity = angular_velocity or 0,
        main_rpm_rate_setpoint = main_rpm_rate_setpoint or 0,
        main_rpm_rate = main_rpm_rate or 0,
        
        LP_extraction_pressures = LP_pressures_result.P,
        LP_extraction_enthalpies = LP_pressures_result.H,
        LP_extraction_qualities = LP_pressures_result.X,
    }

    modem.transmit(CHANNEL, 1, fields)
end

function readUpdates()
    while true do
        local _, _, channel, _, message = os.pullEvent("modem_message")

        local state = message

        if channel == 5 then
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
ramp_rate = 1

turbine_flow_setpoint = 0
bypass_flow_setpoint = 1000

main_rpm = 0
main_rpm_smoothed = 0
main_rpm_smoothed_old = 0

pressure_setpoint = initState.input_pressure_setpoint
msl_pressure = 7100


local tau = 0
local phi = 0

function autoControlLoop()

    -- read PID settings from file
    local file = fs.open("PID/main_turbine.txt", "r")
    local PID_settings = textutils.unserialise(file.readAll()) or {}
    file.close()

    -- apply PID settings
    if ramp_rate_raw == 1 then tau = PID_settings.tau1 phi = PID_settings.phi1 end
    if ramp_rate_raw == 2 then tau = PID_settings.tau2 phi = PID_settings.phi2 end
    if ramp_rate_raw == 3 then tau = PID_settings.tau3 phi = PID_settings.phi3 end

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

    main_rpm_rate = (main_rpm_smoothed - main_rpm_smoothed_old) / dT                     -- rpm/sec actual RR1
    main_rpm_rate_setpoint = tau*math.tanh(math.abs(main_rpm_error)/phi)^PID_settings.exponent                    -- rpm/sec target
    if main_rpm_error < 0 then main_rpm_rate_setpoint = main_rpm_rate_setpoint * -1 end -- handle negative rate target


    flow_setpoint_raw_adjust = 0
    if main_rpm_setpoint == 0 then turbine_flow_setpoint = 0 -- zero flow at zero rpm
    else
        flow_setpoint_raw_adjust = (main_rpm_rate_setpoint - main_rpm_rate) * PID_settings.Kp -- proportional only
    end 

    turbine_flow_setpoint = math.max(0, (turbine_flow_setpoint + flow_setpoint_raw_adjust))


    main_rpm_smoothed_old = main_rpm_smoothed






    pressure_feedforward = msiv_flow - trb_steam_inflow -- excess flow that bypass needs to handle

    bypass_flow_setpoint_raw = ((msl_pressure-pressure_setpoint) * PID_settings.Bypass_Kp) + pressure_feedforward

    bypass_flow_setpoint = math.max(0, bypass_flow_setpoint_raw)
end
---------------------
-- PID CONTROLLERS --
---------------------





------------------------
-- PHYSICS SIMULATION --
------------------------

local file = fs.open("Geometry/turbine.txt", "r")
local turbine_geometry = textutils.unserialise(file.readAll()) or {}
file.close()

local function extractionSteam(inlet_m, m_extraction, P0)
    local C = turbine_geometry.C
    local P = {P0, 0, 0, 0, 0, 0}

    for i = 1, #C do
        local m_in = inlet_m
        for j = 1, i - 1 do
            m_in = m_in - m_extraction[j]
        end

        m_in = math.max(0, m_in)

        local T_in = steam_properties.antoineT(P[i]) + 273.15
        local P_target = math.sqrt(P[i]^2 - ((T_in*m_in^2)/C[i]^2))
        P[i+1] = P_target
    end

    local outlet_m = inlet_m
    for i = 1, #m_extraction do
        outlet_m = outlet_m - m_extraction[i]
    end 

    local result = {
        P = P,
        Pd = P[6],
        inlet_m = inlet_m,
        outlet_m = outlet_m,
    }

    return result
end

local function extractionEnthalpy(extractionPressures, initialP)
    local outlet_enthalpy = {}
    local outlet_steam_quality = {}

    for i = 1, #extractionPressures do 
        local extractionP = extractionPressures[i]
        local inlet_enthalpy = steam_properties.getVaporEnthalpy(initialP)
        local inlet_entropy = steam_properties.getSatVaporEntropy(initialP)
        local outlet_entropy = inlet_entropy --  the turbine is an isentropic process, so inlet and outlet entropy are equal

        -- isentropic outlet quality from entropy conservation
        local outlet_sf = steam_properties.getSatLiquidEntropy(extractionP)
        local outlet_sfg = steam_properties.getSatVaporEntropy(extractionP) - outlet_sf
        local outlet_quality_isentropic = (inlet_entropy -  outlet_sf) / outlet_sfg

        -- isentropic outlet enthalpy from that quality
        local outlet_hf  = steam_properties.getSatLiquidEnthalpy(extractionP)
        local outlet_hfg = steam_properties.getLatentHeat(extractionP)
        local outlet_enthalpy_isentropic = outlet_hf + outlet_quality_isentropic * outlet_hfg

        -- actual outlet enthalpy
        outlet_enthalpy[i] = inlet_enthalpy - isentropic_efficiency * (inlet_enthalpy - outlet_enthalpy_isentropic)

        -- actual outlet quality
        outlet_steam_quality[i] = (outlet_enthalpy[i] - outlet_hf) / outlet_hfg
    end

    return outlet_enthalpy, outlet_steam_quality
end

local function extractionBisection(inletP, targetPd, m_extraction, previous_result)
    local P0 = inletP
    local Pd = targetPd 

    local guess = previous_result and previous_result.inlet_m or 0
    local step = 100
    local lo = guess - step
    local hi = guess + step


    local result
    local iterations = 0
    for i = 1, 100 do
        iterations = iterations + 1

        local inlet_m = math.max(0, ((lo + hi) / 2))
        result = extractionSteam(inlet_m, m_extraction, P0) -- FUNCTION

        if iterations > 1 then
            local prev = previous_result and previous_result.Pd or 0
            if prev == result.Pd then break end
        end


        if result.Pd > Pd then
            lo = inlet_m
        else
            hi = inlet_m
        end

        if math.abs(result.Pd - Pd) < 0.001 and math.abs(hi - lo) < 0.01 then
            break
        end
    end
    return result, iterations
end

m_extraction = {0.1, 0.1, 0.1, 0.1}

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
        msl_steam_mass = msl_steam_mass + (msiv_flow - trb_steam_inflow - bypass_flow_setpoint) * dT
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
        
        crossover_pipe_inflow = trb_steam_inflow * hp_trb_outlet_steam_quality -- 100% efficient moisture separator
        
        C = 11.2 -- turbine design coefficient
        local steam_T = steam_properties.antoineT(crossover_pipe_pressure) + 273.15
        
        crossover_pipe_pressure = ((crossover_pipe_mass*steam_R*(steam_T))/crossover_pipe_volume)/1000 -- convert to [ kpa ]
        if crossover_pipe_pressure < lp_trb_outlet_pressure then crossover_pipe_pressure = lp_trb_outlet_pressure end
        
        LP_pressures_result, iterations = extractionBisection(crossover_pipe_pressure, lp_trb_outlet_pressure, m_extraction, LP_pressures_result)

        crossover_pipe_outflow = LP_pressures_result.inlet_m
        local extraction_enthalpy, extraction_quality = extractionEnthalpy(LP_pressures_result.P, crossover_pipe_pressure)


        LP_pressures_result.H = extraction_enthalpy
        LP_pressures_result.X = extraction_quality

        -- crossover_pipe_outflow = C * math.sqrt(((crossover_pipe_pressure^2) - (lp_trb_outlet_pressure^2))/steam_T) -- stodola law
        
        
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
            main_rpm = sync_rpm
            angular_velocity = sync_angular_velocity
            generator_power = (trb_power - sync_power)/1000
        else
            alpha = (trb_torque-friction_torque - windage_torque)/inertia
        
            angular_velocity = math.max(0, (angular_velocity + alpha * dT))
            if angular_velocity == nil then angular_velocity = 0 end
            
            main_rpm = angular_velocity * 60 / (2 * math.pi)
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
            print("RPM: "..main_rpm)
            print("MAIN PRS: "..msl_pressure .." kPa")
            print(Q / 1000000 .. " MW")
            print("BYPASS: "..bypass_flow_setpoint)
            print("TRB FLOW: "..trb_steam_inflow)
            print(flow_setpoint_raw_adjust)
            print("MSIV mdot: "..msiv_flow)
            print("rate setpoint vs actual: "..main_rpm_rate_setpoint.."   "..main_rpm_rate)

            print()
            print()

            for i = 1, #LP_pressures_result.P do
                print("Pressure ".. i ..": ".. LP_pressures_result.P[i])
                print("Enthalpy ".. i ..": ".. LP_pressures_result.H[i])
                print("Quality ".. i ..": ".. LP_pressures_result.X[i])
            end
        end



        sendValues()


        sleep(dT)

    end
end


while true do
    parallel.waitForAny(simLoop, readUpdates)
end



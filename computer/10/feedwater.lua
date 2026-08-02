arguments = { ... }
os.loadAPI("comm_manager.lua")
os.loadAPI("steam_properties.lua")

local modem = peripheral.find("modem") or error("No modem attached", 0)
modem.open(2)

dT = tonumber(arguments[1])
data = tonumber(arguments[2])

casing_temp = 100
condenser_pressure = 4000
msl_pressure = 7100
crossover_pipe_pressure = 2100
hp_trb_steam_inflow = 5
lp_trb_steam_inflow = 10
angular_velocity = 400
rpm = 5500
fwp_shaft_torque = 0
fwp_outlet_pressure = 7100
cbp_outlet_pressure = 4100
cp_outlet_pressure = 1400

isentropic_efficiency = 0.92
steam_R = 461.5 -- J/(kg*K)


sparger_outflow = 0
sparger_mass_outflow = 0
fwp_mass_flow = 0
fwp_pump_1 = "false"
fwp_pump_2 = "false"


cbp_angular_velocity = 0
cbp_rpm = 0
cbp_pump_torque = 0
cbp_motor_torque = 0
cbp_mass_flow = 0

cp_angular_velocity = 0
cp_rpm = 0
cp_pump_torque = 0
cp_motor_torque = 0
cp_mass_flow = 0
cp_pump_1 = "true"

fwp_pump_1_lp = false
fwp_pump_1_hp = false
fwp_pump_2_lp = false
fwp_pump_2_hp = false

-- SEND OUTPUT VALUES TO COMM SERVER
local CHANNEL = 10

local function sendValues()
    local fields = {
        { "fwp_1_rpm", rpm },
        { "fwp_1_discharge", fwp_outlet_pressure },
        { "fwp_1_flow", fwp_mass_flow },
        { "cbp_1_rpm", cbp_rpm },
        { "cbp_1_discharge", cbp_outlet_pressure },
        { "cbp_1_flow", cbp_mass_flow },
        { "cp_1_rpm", cp_rpm },
        { "cp_1_discharge", cp_outlet_pressure },
        { "cp_1_flow", cp_mass_flow },
        { "cbp_1_current", cbp_1_current },
        { "cbp_2_current", cbp_2_current },
        { "cp_1_current", cp_1_current },
        { "cp_2_current", cp_2_current },

        { "cbp_1_torque", cbp_pump_torque },
        { "cbp_1_efficiency", cbp_efficiency },


        { "fwp_pump_1_lp_status", fwp_pump_1_lp_status },
        { "fwp_pump_1_hp_status", fwp_pump_1_hp_status },
        { "fwp_pump_2_lp_status", fwp_pump_2_lp_status },
        { "fwp_pump_2_hp_status", fwp_pump_2_hp_status },
        
        { "fwp1_hp_flow_setpoint", fwp1_hp_flow_setpoint },
        { "fwp1_lp_flow_setpoint", fwp1_lp_flow_setpoint },
        { "fwp2_hp_flow_setpoint", fwp2_hp_flow_setpoint },
        { "fwp2_lp_flow_setpoint", fwp2_lp_flow_setpoint },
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
            -- values assignation
            msl_pressure = state.msl_pressure or msl_pressure
            condenser_pressure = state.condenser_pressure or condenser_pressure
            crossover_pipe_pressure = state.crossover_pipe_pressure or crossover_pipe_pressure
            cp_pump_1 = state.input_cp_pump_1
            cp_pump_2 = state.input_cp_pump_2
            cbp_pump_1 = state.input_cbp_pump_1
            cbp_pump_2 = state.input_cbp_pump_2
            fwp_pump_1 = state.input_fwp_pump_1
            fwp_pump_2 = state.input_fwp_pump_2

            fwp_pump_1_lp = state.input_fwp_pump_1_lp
            fwp_pump_1_hp = state.input_fwp_pump_1_hp
            fwp_pump_2_lp = state.input_fwp_pump_2_lp
            fwp_pump_2_hp = state.input_fwp_pump_2_hp
        end
    end
end

function pumpFlow(shutoff_head, flow_coefficient, rpm, rated_rpm, suction_P, discharge_T, discharge_P)
    local pump_angular_velocity = (rpm * (2*math.pi)) / 60
    local n = rpm/rated_rpm
    local A = math.pi*0.3^2 -- pipe area, could be made variable
    local rho = steam_properties.getWaterProperties(discharge_T, "density")
    local height = 4 --m, could be made variable
    local g = 9.81 --m/s/s
    local K = 18 -- could be made variable
    local K_dimensional = K / (2 * g * A^2)

    local H_static = height + (discharge_P - suction_P) / (rho * g)
    
    local P_sat = steam_properties.antoineP(discharge_T)
    local cavitation_intensity = math.max(0, math.min(1, (P_sat - suction_P/1000) / P_sat))


    local shutoff_head_eff = shutoff_head * (1-cavitation_intensity)

    local excess_head = shutoff_head_eff*n^2 - H_static

    if excess_head <= 0 then
        pump_flow = 0
    else
        pump_flow =
        math.sqrt(excess_head /
        (K_dimensional + flow_coefficient))
    end

    local H_pump = (shutoff_head_eff*n^2)-(flow_coefficient*pump_flow^2)

    local H_sys = K_dimensional*pump_flow^2 + H_static
    local pump_mass_flow = pump_flow * rho -- kg/s
    local pump_hydr_power = rho * g * pump_flow * H_pump

    local efficiency_peak_coeff = 0.9 -- could be made variable
    local flow_BEP = math.max(0.00001, (650 * n)) -- could be made variable - 650kg/s currently, scales with pump RPM
    local k = 0.2 -- efficiency coefficient, could be made variable
    local efficiency = efficiency_peak_coeff * (1-k*((pump_mass_flow - flow_BEP)/flow_BEP)^2)

    local rpm_coeff = 1000*(rpm/rated_rpm)
    local base_power = (0.02*rpm_coeff) + (0.001*rpm_coeff^2)

    local pump_power = math.max(0, (base_power + (pump_hydr_power/1000) / efficiency)) -- kW
    local pump_torque = (pump_power*1000)/(math.max(50, pump_angular_velocity))

    local efficiency_power = math.max(0.0001, pump_power) -- prevent division by zero
    local pump_efficiency = (pump_hydr_power/1000/efficiency_power)*100
    return pump_mass_flow, pump_torque, pump_efficiency, cavitation_intensity
end

function inductionMotor(motorSpecs, inertia, angular_velocity, external_torque, torque_old, V_ll, f)
    -- vibe coded section start --
    -- motor / grid constants (6kV, 50Hz, 2-pole)
    local poles = 2
    local V_ph = V_ll / math.sqrt(3)
    local omega_sync = 2 * math.pi * f  -- 3000 rpm synchronous speed
    local omega_r = angular_velocity

    -- equivalent circuit parameters (referred)
    local R1 = motorSpecs["R1"]
    local X1 = motorSpecs["X1"]
    local Xm = motorSpecs["Xm"]
    local X2 = motorSpecs["X2"]
    local R2_run = motorSpecs["R2_run"]
    local R2_start = motorSpecs["R2_start"]

    local function effective_R2(slip)
        local slip = (omega_sync - omega_r) / omega_sync
        -- linear blend between deep-bar and running values
        local t = math.min(1, slip / 0.2)
        return R2_run + t * (R2_start - R2_run)
    end
    local R2 = effective_R2(slip)

    local function thevenin()
        local denom = (R1^2 + (X1 + Xm)^2)

        local Vth = V_ph * (Xm / math.sqrt(denom))
        local Rth = R1 * (Xm^2 / denom)
        local Xth = Xm * (X1*(X1 + Xm) + R1^2) / denom

        return Vth, Rth, Xth
    end
    local Vth, Rth, Xth = thevenin()

    local function torque_elec(omega_r)
        local slip = (omega_sync - omega_r) / omega_sync
        if slip < 1e-10 then slip = 1e-10 end
        local R2s = R2 / slip
        local denom = (Rth + R2s)^2 + (Xth + X2)^2
        local Te = (3 * Vth^2 * R2s) / (omega_sync * denom)
        return Te
    end

    local function motor_current(omega_r)
        local slip = (omega_sync - omega_r) / omega_sync
        if slip < 1e-10 then slip = 1e-10 end

        local Zth_r = Rth
        local Xth_r = Xth

        local Zr_real = R2 / slip
        local Zr_imag = X2

        -- complex magnitude approximation:
        local Z_total_real = Zth_r + Zr_real
        local Z_total_imag = Xth_r + Zr_imag
        local Z_mag = math.sqrt(Z_total_real^2 + Z_total_imag^2)

        local I2 = Vth / Z_mag
        local Im = V_ph / Xm
        local I = math.sqrt(I2^2 + Im^2)
        return I
    end
    -- vibe coded section end --


    function pumpMotor(Te_old)
        local Te_raw = torque_elec(angular_velocity)

        local alpha = 0.05
        local Te = math.min(Te_raw, (Te_old + alpha * (Te_raw - Te_old))) -- smoothed torque to avoid rpm jumps even at low load

        local friction_torque = angular_velocity^2 * 0.002 + 300 -- general purpose friction i guess
        local angular_accel = (Te - external_torque - friction_torque) / inertia
        local electrical_current = motor_current(angular_velocity)
        local angular_velocity_new = math.max(0, (angular_velocity + angular_accel * dT))
        return angular_velocity_new, electrical_current, Te
    end
    local angular_velocity_raw, electrical_current, torque = pumpMotor(torque_old)

    local alpha = 1
    if angular_velocity > 300 then -- near synchronous speed
        alpha = 0.1
    end
    local angular_velocity = angular_velocity + alpha * (math.min(omega_sync, (angular_velocity_raw)) - angular_velocity) -- smoothed angular velocity, only at near synchronous speed to avoid oscillation of doom
    local rpm = angular_velocity * (60/(2*math.pi)) -- convert to rpm
    return rpm, electrical_current, torque
end

---------------------
-- PID CONTROLLERS --
---------------------
fwp1_flow_setpoint = 0
fwp1_hp_flow_setpoint = 0
fwp1_lp_flow_setpoint = 0
fwp2_flow_setpoint = 0
fwp2_hp_flow_setpoint = 0
fwp2_lp_flow_setpoint = 0

fwp1_rpm_setpoint = 4000
fwp1_rpm = 0
fwp1_rpm_old = 0
fwp1_rpm_integral = 0


fwp_pump_1_lp_status = 0
fwp_pump_1_hp_status = 0
fwp_pump_2_lp_status = 0
fwp_pump_2_hp_status = 0
---------------------
-- PID CONTROLLERS --
---------------------

-- FEED PUMP CONTROL MODES:
--manual direct valve positioning MDVP
--manual demand MD
--auto AUTO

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
    fwp1_rpm_setpoint = comm_manager.getInput("fwp/setpoints.txt", 1)

    if fwp1_rpm_setpoint == 0 then 
        fwp1_hp_flow_setpoint = 0 -- zero flow at zero rpm
        fwp1_lp_flow_setpoint = 0
    else
        fwp1_rpm = rpm
        fwp1_flow_setpoint_adjustment, fwp1_rpm_integral = pid(fwp1_rpm_setpoint, fwp1_rpm, fwp1_rpm_integral, fwp1_rpm_old, 0.0001, 0, 0.0004, 0)

        fwp1_flow_setpoint = math.max(0, math.min(10, fwp1_flow_setpoint + fwp1_flow_setpoint_adjustment))

        fwp1_lp_flow_setpoint = math.max(0, math.min(7, fwp1_flow_setpoint)) * fwp_pump_1_lp_status
        fwp1_hp_flow_setpoint = math.max(0, math.min(3, fwp1_flow_setpoint-7)) * fwp_pump_1_hp_status
    end

    fwp1_rpm_old = fwp1_rpm



    -- LP and HP supply valve closing/opening
    if fwp_pump_1_lp == "true" then fwp_pump_1_lp_status = math.min(1, fwp_pump_1_lp_status + 0.01) else fwp_pump_1_lp_status = math.max(0, fwp_pump_1_lp_status - 0.01) end
    if fwp_pump_1_hp == "true" then fwp_pump_1_hp_status = math.min(1, fwp_pump_1_hp_status + 0.01) else fwp_pump_1_hp_status = math.max(0, fwp_pump_1_hp_status - 0.01) end
    if fwp_pump_2_lp == "true" then fwp_pump_2_lp_status = math.min(1, fwp_pump_2_lp_status + 0.01) else fwp_pump_2_lp_status = math.max(0, fwp_pump_2_lp_status - 0.01) end
    if fwp_pump_2_hp == "true" then fwp_pump_2_hp_status = math.min(1, fwp_pump_2_hp_status + 0.01) else fwp_pump_2_hp_status = math.max(0, fwp_pump_2_hp_status - 0.01) end
    
end

function simLoop()
    while true do
        autoControlLoop()

        if fwp_pump_1 == "false" then 
            hp_trb_steam_inflow = 0
            lp_trb_steam_inflow = 0
        else
            hp_trb_steam_inflow = math.max(0, fwp1_hp_flow_setpoint) --comm_manager.getInput("fwp/hp_trb_steam_inflow.txt", 1)
            lp_trb_steam_inflow = math.max(0, fwp1_lp_flow_setpoint) --comm_manager.getInput("fwp/lp_trb_steam_inflow.txt", 1)
        end

        -----------------------
        -- TURBINE SIM START --
        -----------------------
        hp_trb_inlet_pressure = msl_pressure -- inlet pressure, kpa
        hp_trb_outlet_pressure = condenser_pressure / 1000
        
        -- HP FWP turbine sim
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
        casing_mass = 2500 -- mass in kg
        casing_specific_heat = 500
        
        steam_latent_heat = steam_properties.getLatentHeat(hp_trb_average_pressure/1000)
        condensate_enthalpy = steam_properties.getSatLiquidEnthalpy(hp_trb_average_pressure/1000)
        casing_height = 0.5
        casing_surface_area = 25
        
        condensate_film_density = steam_properties.getWaterProperties(steam_satT, "density")
        steam_density = steam_properties.getSteamDensity(hp_trb_average_pressure/1000)
        condensate_film_thermal_conductivity = steam_properties.getWaterProperties(steam_satT, "conductivity")
        condensate_film_viscosity = steam_properties.getWaterProperties(steam_satT, "viscosity")
        condensate_film_specific_heat = steam_properties.getWaterProperties(steam_satT, "specificheat")
        
        steam_sat_casing_dT = math.max(0, steam_satT - casing_temp)
        h_fg_eff = steam_latent_heat + 0.68 * (condensate_film_specific_heat/1000) * steam_sat_casing_dT
        
        g_constant = 9.81
        
        if steam_sat_casing_dT == 0 then
            Q1 = 0
        else
            steam_heat_transfer_coefficient = 0.943 * ((condensate_film_density*(condensate_film_density-steam_density) * g_constant * h_fg_eff * 1000 * (condensate_film_thermal_conductivity)^3)/(condensate_film_viscosity*casing_height*(steam_sat_casing_dT)))^(1/4)
            -- Nusselt, vertical plate with casing height as L    
            Q1_max = hp_trb_steam_inflow * (hp_trb_outlet_enthalpy_ideal*1000 - condensate_enthalpy*1000)
            Q1 = math.min(Q1_max, (steam_heat_transfer_coefficient * casing_surface_area * steam_sat_casing_dT))
        end
        casing_temp = casing_temp + (Q1 / (casing_mass * casing_specific_heat)) * dT -0.01
        
        -- actual outlet enthalpy
        if tonumber(hp_trb_steam_inflow) > 0 then
            hp_trb_outlet_enthalpy = (hp_trb_inlet_enthalpy - isentropic_efficiency * (hp_trb_inlet_enthalpy - hp_trb_outlet_enthalpy_isentropic)) - ((Q1/1000)/hp_trb_steam_inflow)
        else
            hp_trb_outlet_enthalpy = hp_trb_outlet_enthalpy_ideal
        end
        
        -- actual outlet quality
        hp_trb_outlet_steam_quality = math.max(0, (hp_trb_outlet_enthalpy - hp_trb_outlet_hf) / hp_trb_outlet_hfg)
        hp_deltah = hp_trb_inlet_enthalpy-hp_trb_outlet_enthalpy
        hp_power = hp_deltah * hp_trb_steam_inflow - (Q1/1000)

        -- LP TURBINE SIM

        lp_trb_inlet_pressure = crossover_pipe_pressure -- inlet pressure, kpa
        lp_trb_outlet_pressure = condenser_pressure / 1000
        
        -- LP FWP turbine sim
        lp_trb_inlet_enthalpy = steam_properties.getVaporEnthalpy(lp_trb_inlet_pressure)
        lp_trb_inlet_entropy = steam_properties.getSatVaporEntropy(lp_trb_inlet_pressure)
        lp_trb_outlet_entropy = lp_trb_inlet_entropy --  the turbine is an isentropic process, so inlet and outlet entropy are equal
    
        -- isentropic outlet quality from entropy conservation
        lp_trb_outlet_sf = steam_properties.getSatLiquidEntropy(math.max(1.1, lp_trb_outlet_pressure))
        lp_trb_outlet_sfg = steam_properties.getSatVaporEntropy(math.max(1.1, lp_trb_outlet_pressure)) - lp_trb_outlet_sf
        lp_trb_outlet_quality_isentropic = (lp_trb_inlet_entropy -  lp_trb_outlet_sf) / lp_trb_outlet_sfg
        
        -- isentropic outlet enthalpy from that quality
        lp_trb_outlet_hf  = steam_properties.getSatLiquidEnthalpy(math.max(1.1, lp_trb_outlet_pressure))
        lp_trb_outlet_hfg = steam_properties.getLatentHeat(math.max(1.1, lp_trb_outlet_pressure))
        lp_trb_outlet_enthalpy_isentropic = lp_trb_outlet_hf + lp_trb_outlet_quality_isentropic * lp_trb_outlet_hfg
        
        lp_trb_outlet_enthalpy_ideal = (lp_trb_inlet_enthalpy - isentropic_efficiency * (lp_trb_inlet_enthalpy - lp_trb_outlet_enthalpy_isentropic))
        
        -- steam/casing heat transfer
        lp_trb_average_pressure = (lp_trb_inlet_pressure + lp_trb_outlet_pressure) / 2
        steam_satT = steam_properties.antoineT(lp_trb_average_pressure)
        casing_mass = 2500 -- mass in kg
        casing_specific_heat = 500
        
        steam_latent_heat = steam_properties.getLatentHeat(lp_trb_average_pressure/1000)
        condensate_enthalpy = steam_properties.getSatLiquidEnthalpy(lp_trb_average_pressure/1000)
        casing_height = 0.5
        casing_surface_area = 25
        
        condensate_film_density = steam_properties.getWaterProperties(steam_satT, "density")
        steam_density = steam_properties.getSteamDensity(lp_trb_average_pressure/1000)
        condensate_film_thermal_conductivity = steam_properties.getWaterProperties(steam_satT, "conductivity")
        condensate_film_viscosity = steam_properties.getWaterProperties(steam_satT, "viscosity")
        condensate_film_specific_heat = steam_properties.getWaterProperties(steam_satT, "specificheat")
        
        steam_sat_casing_dT = math.max(0, steam_satT - casing_temp)
        h_fg_eff = steam_latent_heat + 0.68 * (condensate_film_specific_heat/1000) * steam_sat_casing_dT
        
        g_constant = 9.81
        
        if steam_sat_casing_dT == 0 then
            Q2 = 0
        else
            steam_heat_transfer_coefficient = 0.943 * ((condensate_film_density*(condensate_film_density-steam_density) * g_constant * h_fg_eff * 1000 * (condensate_film_thermal_conductivity)^3)/(condensate_film_viscosity*casing_height*(steam_sat_casing_dT)))^(1/4)
            -- Nusselt, vertical plate with casing height as L    
            Q2_max = lp_trb_steam_inflow * (lp_trb_outlet_enthalpy_ideal*1000 - condensate_enthalpy*1000)
            Q2 = math.max(0, math.min(Q2_max, (steam_heat_transfer_coefficient * casing_surface_area * steam_sat_casing_dT)))
        end
        casing_temp = casing_temp + (Q2 / (casing_mass * casing_specific_heat)) * dT -0.01
        
        -- actual outlet enthalpy
        if tonumber(lp_trb_steam_inflow) > 0 then
            lp_trb_outlet_enthalpy = (lp_trb_inlet_enthalpy - isentropic_efficiency * (lp_trb_inlet_enthalpy - lp_trb_outlet_enthalpy_isentropic)) - ((Q2/1000)/lp_trb_steam_inflow)
        else
            lp_trb_outlet_enthalpy = lp_trb_outlet_enthalpy_ideal
        end
        
        -- actual outlet quality
        lp_trb_outlet_steam_quality = math.max(0, (lp_trb_outlet_enthalpy - lp_trb_outlet_hf) / lp_trb_outlet_hfg)
        lp_deltah = lp_trb_inlet_enthalpy-lp_trb_outlet_enthalpy
        lp_power = lp_deltah * lp_trb_steam_inflow - (Q2/1000)

        trb_power = lp_power + hp_power

        inertia = 150 -- kg*m²
        trb_torque = (trb_power*1000)/(math.max(50, angular_velocity))
        
        friction_torque = angular_velocity^2 * 0.002 + 300

        alpha = (trb_torque-friction_torque-fwp_shaft_torque)/inertia
        
        angular_velocity = math.max(0, (angular_velocity + alpha * dT))
        if angular_velocity == nil then angular_velocity = 0 end
            
        rpm = angular_velocity * 60 / (2 * math.pi)
        ---------------------
        -- TURBINE SIM END --
        ---------------------

        --------------------
        -- PUMP SIM START --
        --------------------
        -- shutoff_head, flow_coefficient, rpm, rated_rpm, suction_P, discharge_T, discharge_P
        fwp_mass_flow_new, fwp_shaft_torque, fwp_eff, x = pumpFlow(500, 140, rpm, 5500, cbp_outlet_pressure*1000, 200, fwp_outlet_pressure*1000)

        local alpha = 0.1
        fwp_mass_flow = fwp_mass_flow + alpha * (fwp_mass_flow_new - fwp_mass_flow)
        ------------------
        -- PUMP SIM END --
        ------------------



        --------------------------
        -- FWP PIPING SIM START --
        --------------------------
        local discharge_coeff = 0.7
        local area = 0.1 -- combined sparger outlet area
        local discharge_T = 200 -- °C
        local rho = steam_properties.getWaterProperties(discharge_T, "density")
        local sparger_outflow = discharge_coeff * area * math.sqrt((2*(math.max(0,(fwp_outlet_pressure - msl_pressure)*1000)))/rho) -- rho from fwp sim /!\

        local alpha = 0.07
        sparger_mass_outflow = sparger_mass_outflow + alpha * (sparger_outflow * rho - sparger_mass_outflow)

        local compliance = 2
        fwp_outlet_pressure = fwp_outlet_pressure + compliance * (fwp_mass_flow - sparger_mass_outflow) * dT
        ------------------------
        -- FWP PIPING SIM END --
        ------------------------


        -------------------
        -- CBP SIM START --
        -------------------
        cbp_motor_specs = {
        R1 = 0.16,
        X1 = 1.1,
        Xm = 20,
        X2 = 0.9,
        R2_run  = 0.12,
        R2_start = 0.4
        }

        cbp_angular_velocity = (cbp_rpm * (2*math.pi))/60

        --motor specs, inertia, angular_velocity, external_torque, torque_old, line-line voltage, grid frequency
        if cbp_pump_1 == "true" then cbp_1_voltage = 6000 else cbp_1_voltage = 0 end
        cbp_rpm, cbp_1_current, cbp_motor_torque = inductionMotor(cbp_motor_specs, 150, cbp_angular_velocity, cbp_pump_torque, cbp_motor_torque, cbp_1_voltage, 50)

        -- shutoff_head, flow_coefficient, rpm, rated_rpm, suction_P, discharge_T, discharge_P
        cbp_mass_flow_new, cbp_pump_torque, cbp_efficiency = pumpFlow(400, 100, cbp_rpm, 3000, cp_outlet_pressure*1000, 30, cbp_outlet_pressure*1000)

        local alpha = 0.1
        cbp_mass_flow = cbp_mass_flow + alpha * (cbp_mass_flow_new - cbp_mass_flow)

        local compliance = 2
        cbp_outlet_pressure = math.max(0, (cbp_outlet_pressure + compliance * (cbp_mass_flow - fwp_mass_flow) * dT))
        -----------------
        -- CBP SIM END --
        -----------------

        
    
        ------------------
        -- CP SIM START --
        ------------------
        cp_motor_specs = {
        R1 = 0.16,
        X1 = 1.1,
        Xm = 20,
        X2 = 0.9,
        R2_run  = 0.12,
        R2_start = 0.4
        }

        cp_angular_velocity = (cp_rpm * (2*math.pi))/60

        --motor specs, inertia, angular_velocity, external_torque, torque_old, line-line voltage, grid frequency
        if cp_pump_1 == "true" then cp_1_voltage = 6000 else cp_1_voltage = 0 end
        cp_rpm, cp_1_current, cp_motor_torque = inductionMotor(cp_motor_specs, 150, cp_angular_velocity, cp_pump_torque, cp_motor_torque, cp_1_voltage, 50)

        -- shutoff_head, flow_coefficient, rpm, rated_rpm, suction_P, discharge_T, discharge_P
        cp_mass_flow_new, cp_pump_torque, cp_pump_eff = pumpFlow(270, 140, cp_rpm, 3000, 4*1000, 30, cp_outlet_pressure*1000)

        local alpha = 0.1
        cp_mass_flow = cp_mass_flow + alpha * (cp_mass_flow_new - cp_mass_flow)

        local compliance = 2
        cp_outlet_pressure = math.max(0, (cp_outlet_pressure + compliance * (cp_mass_flow - cbp_mass_flow) * dT))
        ----------------
        -- CP SIM END --
        ----------------

        if data == 1 then
            print()
            print()
            print("Power from HP: "..hp_power)
            print("casing heating from HP: "..Q1)
            print("Power from LP: "..lp_power)
            print("casing heating from LP: "..Q2)
            print("casing temp: "..casing_temp)
            --print()
            --print("deltaH LP: "..lp_deltah)
            --print("deltaH HP: "..hp_deltah)
            print("Flow: "..fwp_mass_flow)
            print("Shaft Torque: "..fwp_shaft_torque)
            print("FWP Outlet P: "..fwp_outlet_pressure)
            print("RPV Pressure: "..msl_pressure)
            print("Sparger flow: "..sparger_mass_outflow)
            print(" == CBP ==")
            print("Flow: "..cbp_mass_flow)
            print("Torque: "..cbp_pump_torque)
            print("CBP Motor RPM: "..cbp_rpm)
            print("CBP Motor current: "..cbp_1_current)
            print("CBP Outlet: "..cbp_outlet_pressure)
            print(" == CP ==")
            print("Flow: "..cp_mass_flow)
            print("RPM: "..cp_rpm)
            print("CBP Motor current: "..cp_1_current)
            print("Torque: "..cp_pump_torque)
            print("CP Outlet: "..cp_outlet_pressure)
            print(fwp1_rpm)
            print(fwp1_hp_flow_setpoint.."  "..fwp_pump_1_hp_status.."  "..tostring(fwp_pump_1_lp))
            print(fwp1_lp_flow_setpoint.."  "..fwp_pump_1_lp_status.."  "..tostring(fwp_pump_1_hp))
        end

        sendValues()
        sleep(dT)
    end
end


while true do
    parallel.waitForAny(simLoop, readUpdates)
end
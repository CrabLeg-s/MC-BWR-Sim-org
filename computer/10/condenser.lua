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
cooling_water_temp_inflow = 16 -- °C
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
circ_water_pump2 = true
circ_water_pump3 = false
circ_water_pump4 = false

cw_1_angular_velocity = 300
cw_1_rpm = 3000
cw_1_pump_torque = 0
cw_1_motor_torque = 0
cw_1_mass_flow = 0
cw_1_current = 0

cw_2_angular_velocity = 300
cw_2_rpm = 3000
cw_2_pump_torque = 0
cw_2_motor_torque = 0
cw_2_mass_flow = 0
cw_2_current = 0

cw_3_angular_velocity = 300
cw_3_rpm = 3000
cw_3_pump_torque = 0
cw_3_motor_torque = 0
cw_3_mass_flow = 0
cw_3_current = 0

cw_4_angular_velocity = 300
cw_4_rpm = 3000
cw_4_pump_torque = 0
cw_4_motor_torque = 0
cw_4_mass_flow = 0
cw_4_current = 0

condenser_water_flow = 0
cw_outlet_pressure = 0

vacuum_breaker = 0

sjae_count = 0

car_count = 0

cooling_water_temp_outflow = 25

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

        { "cw_1_angular_velocity",  cw_1_angular_velocity },
        { "cw_1_rpm",               cw_1_rpm },
        { "cw_1_pump_torque",       cw_1_pump_torque },
        { "cw_1_motor_torque",      cw_1_motor_torque },
        { "cw_1_mass_flow",         cw_1_mass_flow },
        { "cw_1_current",           cw_1_current },

        { "cw_1_eff",               cw_1_pump_eff }, -- pump performance diagnosis

        { "cw_2_angular_velocity",  cw_2_angular_velocity },
        { "cw_2_rpm",               cw_2_rpm },
        { "cw_2_pump_torque",       cw_2_pump_torque },
        { "cw_2_motor_torque",      cw_2_motor_torque },
        { "cw_2_mass_flow",         cw_2_mass_flow },
        { "cw_2_current",           cw_2_current },

        { "cw_3_angular_velocity",  cw_3_angular_velocity },
        { "cw_3_rpm",               cw_3_rpm },
        { "cw_3_pump_torque",       cw_3_pump_torque },
        { "cw_3_motor_torque",      cw_3_motor_torque },
        { "cw_3_mass_flow",         cw_3_mass_flow },
        { "cw_3_current",           cw_3_current },

        { "cw_4_angular_velocity",  cw_4_angular_velocity },
        { "cw_4_rpm",               cw_4_rpm },
        { "cw_4_pump_torque",       cw_4_pump_torque },
        { "cw_4_motor_torque",      cw_4_motor_torque },
        { "cw_4_mass_flow",         cw_4_mass_flow },
        { "cw_4_current",           cw_4_current },

        { "cw_discharge_pressure",  cw_outlet_pressure },
        { "condenser_water_flow",   condenser_water_flow }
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

function pumpFlow(shutoff_head, flow_coefficient, rpm, rated_rpm, suction_P, discharge_T, discharge_P)
    local pump_angular_velocity = (rpm * (2*math.pi)) / 60
    local n = rpm/rated_rpm
    local A = math.pi*1.5^2 -- pipe area, could be made variable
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

    local efficiency_peak_coeff = 0.85 -- could be made variable
    local flow_BEP = math.max(0.00001, (3500 * n)) -- could be made variable - 650kg/s currently, scales with pump RPM
    local k = 0.3 -- efficiency coefficient, could be made variable
    local efficiency = math.max(0.01, (efficiency_peak_coeff * (1-k*((pump_mass_flow - flow_BEP)/flow_BEP)^2)))

    local rpm_coeff = 1000*(rpm/rated_rpm)
    local flow_coeff = math.max(0, (1-(pump_mass_flow/flow_BEP)))
    local base_power = ((0.02*rpm_coeff) + (0.001*rpm_coeff^2)) * flow_coeff

    local pump_power = math.max(0, (base_power + (pump_hydr_power/1000) / efficiency)) -- kW
    local pump_torque = (pump_power*1000)/(math.max(1, pump_angular_velocity))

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

        local friction_torque = angular_velocity^2 * 0.004 + 300 -- general purpose friction i guess
        local angular_accel = (Te - external_torque - friction_torque) / inertia
        local electrical_current = motor_current(angular_velocity)
        local angular_velocity_new = math.max(0, (angular_velocity + angular_accel * dT))
        return angular_velocity_new, electrical_current, Te
    end
    local angular_velocity_raw, electrical_current, torque = pumpMotor(torque_old)

    local alpha = 1
    if angular_velocity > 310 then -- near synchronous speed
        alpha = 0.2
    end
    local angular_velocity = angular_velocity + alpha * (math.min(omega_sync, (angular_velocity_raw)) - angular_velocity) -- smoothed angular velocity, only at near synchronous speed to avoid oscillation of doom
    local rpm = angular_velocity * (60/(2*math.pi)) -- convert to rpm
    return rpm, electrical_current, torque
end

pump_flow_alpha = 0.1

function simLoop()
    while true do
        -----------------------
        -- CW PUMP SIM START --
        -----------------------
        cw_motor_specs = {
            R1 = 0.070,   
            X1 = 0.45,
            Xm = 15,
            X2 = 0.40,
            R2_run = 0.060,
            R2_start = 0.18
        }


        function circ_water_pump_softstart(pump_on, t, dt)
            local hold_voltage = 2200

            local hold_time = 35
            local ramp1_time = 2
            local ramp2_time = 35

            local total_time = ramp1_time + hold_time + ramp2_time

            if pump_on == "true" then
                t = t + dt

                if t < ramp1_time then
                    -- Ramp from 0 to hold voltage
                    local x = t / ramp1_time

                    U = hold_voltage * x

                elseif t < ramp1_time + hold_time then
                    -- Hold voltage
                    U = hold_voltage

                elseif t < total_time then
                    -- Ramp from hold voltage to 6 kV
                    local x = (t - ramp1_time - hold_time) / ramp2_time

                    U = hold_voltage
                        + (6000 - hold_voltage)
                        * (1 - math.exp(-3 * x))
                        / (1 - math.exp(-3))

                else
                    U = 6000
                end
            else
                t = 0
                U = 0
            end

            return t, U
        end

        circ_water_pump1_softstart_t, circ_water_pump1_U =
            circ_water_pump_softstart(circ_water_pump1, circ_water_pump1_softstart_t, 0.08)

        circ_water_pump2_softstart_t, circ_water_pump2_U =
            circ_water_pump_softstart(circ_water_pump2, circ_water_pump2_softstart_t, 0.08)

        circ_water_pump3_softstart_t, circ_water_pump3_U =
            circ_water_pump_softstart(circ_water_pump3, circ_water_pump3_softstart_t, 0.08)

        circ_water_pump4_softstart_t, circ_water_pump4_U =
            circ_water_pump_softstart(circ_water_pump4, circ_water_pump4_softstart_t, 0.08)

        -- CW 1
        cw_1_angular_velocity = (cw_1_rpm * (2*math.pi))/60

        -- motor specs, inertia, angular_velocity, external_torque, torque_old, line-line voltage, grid frequency
        if circ_water_pump1 == "true" then cw_1_voltage = circ_water_pump1_U else cw_1_voltage = 0 end
        cw_1_rpm, cw_1_current, cw_1_motor_torque = inductionMotor(cw_motor_specs, 350, cw_1_angular_velocity, cw_1_pump_torque, cw_1_motor_torque, cw_1_voltage, 50)

        -- shutoff_head, flow_coefficient, rpm, rated_rpm, suction_P, discharge_T, discharge_P
        cw_1_mass_flow_new, cw_1_pump_torque, cw_1_pump_eff = pumpFlow(100, 5, cw_1_rpm, 3000, 4*1000, cooling_water_temp_inflow, cw_outlet_pressure*1000)

        local alpha = pump_flow_alpha
        cw_1_mass_flow = cw_1_mass_flow + alpha * (cw_1_mass_flow_new - cw_1_mass_flow)


        -- CW 2
        cw_2_angular_velocity = (cw_2_rpm * (2*math.pi))/60
        -- motor specs, inertia, angular_velocity, external_torque, torque_old, line-line voltage, grid frequency

        if circ_water_pump2 == "true" then cw_2_voltage = circ_water_pump2_U else cw_2_voltage = 0 end
        cw_2_rpm, cw_2_current, cw_2_motor_torque = inductionMotor(cw_motor_specs, 350, cw_2_angular_velocity, cw_2_pump_torque, cw_2_motor_torque, cw_2_voltage, 50)

        -- shutoff_head, flow_coefficient, rpm, rated_rpm, suction_P, discharge_T, discharge_P
        cw_2_mass_flow_new, cw_2_pump_torque, cw_2_pump_eff = pumpFlow(100, 5, cw_2_rpm, 3000, 4*1000, cooling_water_temp_inflow, cw_outlet_pressure*1000)

        local alpha = pump_flow_alpha
        cw_2_mass_flow = cw_2_mass_flow + alpha * (cw_2_mass_flow_new - cw_2_mass_flow)


        -- CW 3
        cw_3_angular_velocity = (cw_3_rpm * (2*math.pi))/60

        -- motor specs, inertia, angular_velocity, external_torque, torque_old, line-line voltage, grid frequency
        if circ_water_pump3 == "true" then cw_3_voltage = circ_water_pump3_U else cw_3_voltage = 0 end
        cw_3_rpm, cw_3_current, cw_3_motor_torque = inductionMotor(cw_motor_specs, 350, cw_3_angular_velocity, cw_3_pump_torque, cw_3_motor_torque, cw_3_voltage, 50)

        -- shutoff_head, flow_coefficient, rpm, rated_rpm, suction_P, discharge_T, discharge_P
        cw_3_mass_flow_new, cw_3_pump_torque, cw_3_pump_eff = pumpFlow(100, 5, cw_3_rpm, 3000, 4*1000, cooling_water_temp_inflow, cw_outlet_pressure*1000)

        local alpha = pump_flow_alpha
        cw_3_mass_flow = cw_3_mass_flow + alpha * (cw_3_mass_flow_new - cw_3_mass_flow)


        -- CW 4
        cw_4_angular_velocity = (cw_4_rpm * (2*math.pi))/60

        -- motor specs, inertia, angular_velocity, external_torque, torque_old, line-line voltage, grid frequency
        if circ_water_pump4 == "true" then cw_4_voltage = circ_water_pump4_U else cw_4_voltage = 0 end
        cw_4_rpm, cw_4_current, cw_4_motor_torque = inductionMotor(cw_motor_specs, 350, cw_4_angular_velocity, cw_4_pump_torque, cw_4_motor_torque, cw_4_voltage, 50)

        -- shutoff_head, flow_coefficient, rpm, rated_rpm, suction_P, discharge_T, discharge_P
        cw_4_mass_flow_new, cw_4_pump_torque, cw_4_pump_eff = pumpFlow(100, 5, cw_4_rpm, 3000, 4*1000, cooling_water_temp_inflow, cw_outlet_pressure*1000)

        local alpha = pump_flow_alpha
        cw_4_mass_flow = cw_4_mass_flow + alpha * (cw_4_mass_flow_new - cw_4_mass_flow)


        -- DISCHARGE PRESSURE UPDATE
        local compliance = 0.2
        cw_outlet_pressure = math.max(0, (cw_outlet_pressure + compliance * ((cw_1_mass_flow+cw_2_mass_flow+cw_3_mass_flow+cw_4_mass_flow) - (condenser_water_flow)) * dT))
        ---------------------
        -- CW PUMP SIM END --
        ---------------------


        -------------------------
        -- CW PIPING SIM START --
        -------------------------
        local discharge_coeff = 0.4
        local area = 1.5 -- combined "outlet" area
        local discharge_T = cooling_water_temp_inflow -- °C
        local rho = steam_properties.getWaterProperties(discharge_T, "density")
        local condenser_water_flow_raw = discharge_coeff * area * math.sqrt((2*(math.max(0,(cw_outlet_pressure - 101)*1000)))/rho) -- rho from fwp sim /!\

        local alpha = 0.05
        condenser_water_flow = math.max(1, (condenser_water_flow + alpha * (condenser_water_flow_raw * rho - condenser_water_flow)))
        -----------------------
        -- CW PIPING SIM END --
        -----------------------
        
        
        
        
        
        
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
        
        
        
        -- Tube side heat transfer
        cooling_water_flow_velocity = condenser_water_flow / (cooling_water_density * condenser_tube_crosssection)
        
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
        cooling_water_temp_outflow = alpha * (cooling_water_temp_inflow + (Q_water / (condenser_water_flow * cooling_water_specific_heat))) + (1 - alpha) * cooling_water_temp_outflow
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
            print("circ water flow: "..condenser_water_flow)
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



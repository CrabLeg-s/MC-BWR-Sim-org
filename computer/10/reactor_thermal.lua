arguments = { ... }

os.loadAPI("comm_manager.lua")
os.loadAPI("steam_properties.lua")

local modem = peripheral.find("modem") or error("No modem attached", 0)
modem.open(2)

--constants
dT = tonumber(arguments[1])
data = tonumber(arguments[2])




-- GEOMETRY VALUES

-- == ANNULUS ==
local annulus_r1 = 2.275
local annulus_r2 = 3.000
local annulus_h = 5.875
local annulus_jet_pump_suction_h = 4.075 -- unused for now
annulus_volume = (((annulus_r2^2 * math.pi) - (annulus_r1^2 * math.pi)) * annulus_h) * 1.8 -- multiply to account for extra RR piping

-- == CORE BOTTOM ==
local rpv_radius = 3.000
core_bottom_volume = (1/3) * math.pi * rpv_radius^3

-- == REACTOR CORE (ACTIVE REGION)
local core_shroud_r = 4.5
local core_shroud_h = 5.9
core_volume = ( math.pi * core_shroud_h * core_shroud_r^2 ) /1.8 -- divide to account for volume loss due to fuel rod presence

-- == CORE TOP (ABOVE CORE & ANNULUS - STEAM DOME)
core_top_volume = core_volume * 2-- :3





-- INIT
power = 0
feedwater_sparger_inflow = 0

-- SEND OUTPUT VALUES TO COMM SERVER
local CHANNEL = 10

local function sendValues()
    local fields = {
        { "power", power },
        { "rr_1_rpm", rr_1_rpm },
        { "rr_2_rpm", rr_2_rpm },
        { "rr_1_drive_rpm", rr_1_drive_rpm },
        { "rr_2_drive_rpm", rr_2_drive_rpm },
        { "rr_1_drive_current", rr_1_drive_current },
        { "rr_2_drive_current", rr_2_drive_current },
        { "rr_1_efficiency", rr_1_efficiency },
        { "rr_2_efficiency", rr_2_efficiency },
        { "rr_1_scoop_setpoint", rr_1_scoop_setpoint },
        { "rr_2_scoop_setpoint", rr_2_scoop_setpoint },
        { "rr_1_speed_setpoint", rr_1_speed_setpoint },
        { "rr_2_speed_setpoint", rr_2_speed_setpoint },
        { "rr_1_rate", rr_1_rate },
        { "rr_2_rate", rr_2_rate },
        { "rr_1_rate_setpoint", rr_1_rate_setpoint },
        { "rr_2_rate_setpoint", rr_2_rate_setpoint }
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
            -- assign variables
            feedwater_sparger_inflow = state.feedwater_sparger_flow

            rr_1_drive = state.input_rr_1_drive
            rr_2_drive = state.input_rr_2_drive

        end
    end
end

local function calculateDischarge(vp, density, motive)
    local const = {
        rho = density;
        Kp = 0.05; -- primary flow loss coeff
        Ks = 0.10; -- secondary flow loss coeff
        Km = 0.15; -- mixing flow loss coeff
        Kd = 0.20; -- diffuser loss coeff
        Pp0 = motive; -- Pa; primary flow stagnation overpressure above suction pressure
        Ps0 = 0; --Pa; suction flow stagnation - baseline 0
        -- all pressures are relative to Ps0
    }   


    -- areas
    const.AdAt = 4.0; -- diffuser area / throat area
    const.At = math.pi * 0.15^2;  --0.3m throat diameter
    const.Ap = 0.10 * const.At;
    const.As = const.At - const.Ap;
    const.Am = const.At;
    const.Ad = const.AdAt * const.At;


    local P1 = const.Pp0 - (0.5*vp^2*const.rho*(1+const.Kp))    
    local dPs = const.Ps0 - P1   -- P1 = P2
    local vs = 0
    if dPs >= 0 then
        vs = math.sqrt(
            2 * dPs /
            (const.rho * (1 + const.Ks))
        )       
    else
        vs = -math.sqrt(
            2 * (-dPs) /
           (const.rho * (1 + const.Ks))
        )
    end


    local mp = const.rho * const.Ap * vp
    local ms = const.rho * const.As * vs
    local mm = mp + ms

    local vm = mm / (const.rho * const.Am)

    local Pm = P1 + ((mp*vp+ms*vs-mm*vm)/const.Am) -- P1 = P2
    Pm = Pm - 0.5 * const.rho * const.Km * vm^2 -- apply loss

    local vd = vm * (const.Am/const.Ad) -- diffuser outlet velocity

    local Pd = Pm
        + 0.5 * const.rho * (vm^2 - vd^2)
        - 0.5 * const.rho * const.Kd * (vm - vd)^2

    return {
        Pd = Pd,
        P1 = P1,
        Pm = Pm,
        vp = vp,
        vs = vs,
        vm = vm,
        vd = vd,
        mp = mp,
        ms = ms,
        mm = mm,
        M = ms / mp
    }

end

function jetPumpBisection(targetPd, targetPp, rho)
    local Pp = targetPp * 1000 -- convert to Pa
    local Pd = targetPd * 1000 -- convert to Pa
    local lo = -100000
    local hi =  100000
    local result
    local iterations = 0
    for i = 1, 100 do
        iterations = iterations + 1
        local vp = (lo + hi) / 2
        result = calculateDischarge(vp, rho, Pp)
        if result.Pd > Pd then
            lo = vp
        else
            hi = vp
        end
        if math.abs(result.Pd - Pd) < 0.1 then
            break
        end
    end
    return result, iterations
end

local jetpump_header_1 = {
    pump_M1 = {
        upstreamP = 7100,
        currentP = 7100,
        flow_in = 0,
        pump_flow = 0,
    },
    pump_R1 = {
        upstreamP = 7100,
        currentP = 7100,
        flow_in = 0,
        pump_flow = 0,
    },
    pump_R2 = {
        upstreamP = 7100,
        currentP = 7100,
        flow_in = 0,
        pump_flow = 0,
    },
    pump_L1 = {
        upstreamP = 7100,
        currentP = 7100,
        flow_in = 0,
        pump_flow = 0,
    },
    pump_L2 = {
        upstreamP = 7100,
        currentP = 7100,
        flow_in = 0,
        pump_flow = 0,
    }
}

local jetpump_header_2 = {
    pump_M1 = {
        upstreamP = 7100,
        currentP = 7100,
        flow_in = 0,
        pump_flow = 0,
    },
    pump_R1 = {
        upstreamP = 7100,
        currentP = 7100,
        flow_in = 0,
        pump_flow = 0,
    },
    pump_R2 = {
        upstreamP = 7100,
        currentP = 7100,
        flow_in = 0,
        pump_flow = 0,
    },
    pump_L1 = {
        upstreamP = 7100,
        currentP = 7100,
        flow_in = 0,
        pump_flow = 0,
    },
    pump_L2 = {
        upstreamP = 7100,
        currentP = 7100,
        flow_in = 0,
        pump_flow = 0,
    }
}

jetpump_M1_discharge = 7100
jetpump_R1_discharge = 7100
jetpump_L1_discharge = 7100
jetpump_R2_discharge = 7100
jetpump_L2_discharge = 7100

function pumpFlow(shutoff_head, flow_coefficient, rpm, rated_rpm, suction_P, discharge_T, discharge_P)
    local pump_angular_velocity = (rpm * (2*math.pi)) / 60
    local n = rpm/rated_rpm
    local A = math.pi*0.35^2 -- pipe area, could be made variable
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
    local flow_BEP = math.max(0.00001, (2000 * n)) 
    local k = 0.3 -- efficiency coefficient, could be made variable
    local efficiency = math.max(0.01, (efficiency_peak_coeff * (1-k*((pump_mass_flow - flow_BEP)/flow_BEP)^2)))

    local rpm_coeff = 1000*(rpm/rated_rpm)
    local flow_coeff = math.max(0, (1-(pump_mass_flow/flow_BEP)))
    local base_power = (0.02*rpm_coeff) + (0.001*rpm_coeff^2) - flow_coeff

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

core_water_mass = 0
core_top_water_mass = 200000
annulus_water_mass = 0
core_bottom_water_mass = 0


-- === RR1 === --
rr_1_drive = "true"
rr_1_drive_rpm = 0
rr_1_drive_motor_torque = 0
rr_1_angular_velocity = 0

rr_1_pump_torque = 0
rr_1_pump_mass_flow = 0
rr_1_outlet_pressure = 7100

rr_1_jet_pump_mass_flow = 0

coupler_1_torque = 0
rr_1_oil_temp = 30


-- === RR2 === --
rr_2_drive = "true"
rr_2_drive_rpm = 0
rr_2_drive_motor_torque = 0
rr_2_angular_velocity = 0

rr_2_pump_torque = 0
rr_2_pump_mass_flow = 0
rr_2_outlet_pressure = 7100

rr_2_jet_pump_mass_flow = 0

coupler_2_torque = 0
rr_2_oil_temp = 30




temperature = 283

core_top_to_core = 0
core_to_core_bottom = 0
core_top_to_annulus = 0

-- fluid coupler
coupler_K = 0.2       -- coupler design coefficient 
pump_inertia = 300
oil_heat_cap = 5e5   -- J/K, oil + housing
cooler_W_per_K = 3000

---------------------
-- PID CONTROLLERS --
---------------------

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

rr_rpm_gains = {
    Kp1 = 0.00065,
    Ki1 = 0,
    Kd1 = 0,
}

rr_1_rpm = 0
rr_1_scoop_setpoint = 0.1
rr_1_scoop_integral = 0
rr_1_rpm_old = 0
rr_1_rate_old = 0

rr_2_rpm = 0
rr_2_scoop_setpoint = 0.1
rr_2_scoop_integral = 0
rr_2_rpm_old = 0
rr_2_rate_old = 0

local tau = 100 -- max acceleration (RPM/sec)
local phi = 30 -- midpoint (RPM error) of deceleration curve
local rr_1_rpm_smoothed = 0
local rr_2_rpm_smoothed = 0

function autoControlLoop()
    rr_1_speed_setpoint = comm_manager.getInput("rr/setpoints.txt", 1)
    rr_2_speed_setpoint = comm_manager.getInput("rr/setpoints.txt", 2)


    -- === RPM RATE SETPOINT === --
    -- let the PID control RPM rate instead of RPM directly
    -- results in much smoother control without overshooting even if not tuned well 
    local alpha = 0.5
    rr_1_rpm_smoothed = rr_1_rpm_smoothed + alpha * (rr_1_rpm - rr_1_rpm_smoothed) -- RR1
    local rr_1_error = rr_1_speed_setpoint - rr_1_rpm_smoothed
    rr_2_rpm_smoothed = rr_2_rpm_smoothed + alpha * (rr_2_rpm - rr_2_rpm_smoothed) -- RR2
    local rr_2_error = rr_2_speed_setpoint - rr_2_rpm_smoothed

    rr_1_rate = (rr_1_rpm_smoothed - rr_1_rpm_old) / dT                     -- rpm/sec actual RR1
    rr_1_rate_setpoint = tau*math.tanh(rr_1_error/phi)^2                    -- rpm/sec target
    if rr_1_error < 0 then rr_1_rate_setpoint = rr_1_rate_setpoint * -1 end -- handle negative rate target

    rr_2_rate = (rr_2_rpm_smoothed - rr_2_rpm_old) / dT                     -- rpm/sec actual RR2
    rr_2_rate_setpoint = tau*math.tanh(rr_2_error/phi)^2                    -- rpm/sec target
    if rr_2_error < 0 then rr_2_rate_setpoint = rr_2_rate_setpoint * -1 end -- handle negative rate target



    -- === SCOOP TUBE CONTROLLER PID === --
    -- control scoop tube position to match desired ramp rate
    if rr_1_speed_setpoint == 0 or rr_1_drive_rpm < 2900 then
        rr_1_scoop_setpoint = 0.1
    else
        rr_1_scoop_setpoint_adjustment, rr_1_scoop_integral = pid(rr_1_rate_setpoint, rr_1_rate, rr_1_scoop_integral, rr_1_rate_old, rr_rpm_gains.Kp1, rr_rpm_gains.Ki1, rr_rpm_gains.Kd1, 0)
        rr_1_scoop_setpoint = math.max(0.1, math.min(1, rr_1_scoop_setpoint + rr_1_scoop_setpoint_adjustment))
    end
    
    if rr_2_speed_setpoint == 0 or rr_2_drive_rpm < 2900 then
        rr_2_scoop_setpoint = 0.1
    else
        rr_2_scoop_setpoint_adjustment, rr_2_scoop_integral = pid(rr_2_rate_setpoint, rr_2_rate, rr_2_scoop_integral, rr_2_rate_old, rr_rpm_gains.Kp1, rr_rpm_gains.Ki1, rr_rpm_gains.Kd1, 0)
        rr_2_scoop_setpoint = math.max(0.1, math.min(1, rr_2_scoop_setpoint + rr_2_scoop_setpoint_adjustment))
    end

    -- remember old values
    rr_1_rate_old = rr_1_rate
    rr_1_rpm_old = rr_1_rpm_smoothed
    -- duplicate for RR2
    rr_2_rate_old = rr_2_rate
    rr_2_rpm_old = rr_2_rpm_smoothed
end

------------------------
-- PHYSICS SIMULATION --
------------------------
function simLoop()
    while true do

        autoControlLoop()

        local recirc_flow = 1000 -- kg/s, temporary
        local steam_rate = 0 -- feedwater_sparger_inflow -------------
        temperature = temperature --- 0.1 -------------------

        local rho = steam_properties.getWaterProperties(temperature, "density")

        local annulus_capacity = rho * annulus_volume
        local bottom_capacity = rho * core_bottom_volume
        local core_capacity = rho * core_volume
        local top_capacity = rho * core_top_volume

        local a = annulus_water_mass
        local b = core_bottom_water_mass
        local c = core_water_mass
        local t = core_top_water_mass

        -- ========================
        -- == RPV INPUT & OUTPUT ==
        -- ========================
        -- Feedwater enters the annulus
        a = a + feedwater_sparger_inflow * dT

        -- Steam leaves the core
        c = c - math.min(c, steam_rate * dT)

        -- recirc flow: out of annulus (to core bottom, which can also flow elsewhere if the bottom volume is full)
        local recirc_mass = math.min(
            annulus_water_mass,
            math.max(0, recirc_flow * dT)
        )

        a = a - recirc_mass
        b = b + recirc_mass





        -- =========================
        -- == INVENTORY SHUFFLING ==
        -- =========================
        -- Core -> core bottom
        local core_to_core_bottom = math.min(
            c,
            math.max(0, bottom_capacity - b)
        )

        c = c - core_to_core_bottom
        b = b + core_to_core_bottom

        -- Any excess annulus water flows to the bottom (which can flow elsewhere if the bottom is full)
        local annulus_overflow = math.max(
            0, a - annulus_capacity
        )

        a = a - annulus_overflow
        b = b + annulus_overflow

        -- Any excess bottom water flows into the core
        local bottom_overflow = math.max(
            0, b - bottom_capacity
        )

        b = b - bottom_overflow
        c = c + bottom_overflow

        -- Any excess core water flows into the core top
        local core_overflow = math.max(
            0, c - core_capacity
        )

        c = c - core_overflow
        t = t + core_overflow

        -- Core top -> core
        local core_top_to_core = math.min(
            t,
            math.max(0, core_capacity - c)
        )

        t = t - core_top_to_core
        c = c + core_top_to_core

        -- Core top -> annulus
        local core_top_to_annulus = math.min(
            t,
            math.max(0, annulus_capacity - a)
        )

        t = t - core_top_to_annulus
        a = a + core_top_to_annulus


        local top_overflow = math.max(
            0, t - top_capacity
        )

        t = t - top_overflow

        annulus_water_mass = a
        core_bottom_water_mass = b
        core_water_mass = c
        core_top_water_mass = t

        annulus_fill = a / annulus_capacity
        core_bottom_fill = b / bottom_capacity
        core_fill = c / core_capacity
        core_top_fill = t / top_capacity






        -- === RR PUMP SIM === --
        -- Documentation:
        -- https://www.nrc.gov/docs/ML0230/ML023040338.pdf


        rr_motor_specs = {
            R1 = 0.070,   
            X1 = 0.45,
            Xm = 15,
            X2 = 0.40,
            R2_run = 0.060,
            R2_start = 0.18
        }

        -- drive motor RR 1
        rr_1_drive_angular_velocity = (rr_1_drive_rpm * (2*math.pi))/60
        rr_2_drive_angular_velocity = (rr_2_drive_rpm * (2*math.pi))/60

        --motor specs, inertia, angular_velocity, external_torque, torque_old, line-line voltage, grid frequency
        if rr_1_drive == "true" then rr_1_drive_voltage = 6000 else rr_1_drive_voltage = 0 end
        rr_1_drive_rpm, rr_1_drive_current, rr_1_drive_motor_torque = inductionMotor(rr_motor_specs, 300, rr_1_drive_angular_velocity, coupler_1_torque, rr_1_drive_motor_torque, rr_1_drive_voltage, 50)
        
        if rr_2_drive == "true" then rr_2_drive_voltage = 6000 else rr_2_drive_voltage = 0 end
        rr_2_drive_rpm, rr_2_drive_current, rr_2_drive_motor_torque = inductionMotor(rr_motor_specs, 300, rr_2_drive_angular_velocity, coupler_2_torque, rr_2_drive_motor_torque, rr_2_drive_voltage, 50)



        coupler_1_torque = coupler_K * rr_1_scoop_setpoint * (rr_1_drive_angular_velocity^2 - rr_1_angular_velocity^2)
        heat_W_1 = math.max(0, coupler_1_torque * (rr_1_drive_angular_velocity - rr_1_angular_velocity))
        rr_1_oil_temp = rr_1_oil_temp + dT * (heat_W_1 - cooler_W_per_K*(rr_1_oil_temp - 35)) / oil_heat_cap

        -- RR2
        coupler_2_torque = coupler_K * rr_2_scoop_setpoint * (rr_2_drive_angular_velocity^2 - rr_2_angular_velocity^2)
        heat_W_2 = math.max(0, coupler_2_torque * (rr_2_drive_angular_velocity - rr_2_angular_velocity))
        rr_2_oil_temp = rr_2_oil_temp + dT * (heat_W_2 - cooler_W_per_K*(rr_2_oil_temp - 35)) / oil_heat_cap



        local delta_w = (coupler_1_torque-rr_1_pump_torque)/pump_inertia
        rr_1_angular_velocity = math.max(0, (rr_1_angular_velocity + delta_w * dT))
        rr_1_rpm = rr_1_angular_velocity * 60 / (2 * math.pi)
        
        -- RR2
        local delta_w = (coupler_2_torque-rr_2_pump_torque)/pump_inertia
        rr_2_angular_velocity = math.max(0, (rr_2_angular_velocity + delta_w * dT))
        rr_2_rpm = rr_2_angular_velocity * 60 / (2 * math.pi)


        
        -- shutoff_head, flow_coefficient, rpm, rated_rpm, suction_P, discharge_T, discharge_P
        rr_1_pump_mass_flow_new, rr_1_pump_torque, rr_1_efficiency = pumpFlow(220, 10, rr_1_rpm, 3000, 7100*1000, 280, rr_1_outlet_pressure*1000)
        local alpha = 0.1
        rr_1_pump_mass_flow = rr_1_pump_mass_flow + alpha * (rr_1_pump_mass_flow_new - rr_1_pump_mass_flow)
        
        -- RR2
        rr_2_pump_mass_flow_new, rr_2_pump_torque, rr_2_efficiency = pumpFlow(220, 10, rr_2_rpm, 3000, 7100*1000, 280, rr_2_outlet_pressure*1000)
        local alpha = 0.1
        rr_2_pump_mass_flow = rr_2_pump_mass_flow + alpha * (rr_2_pump_mass_flow_new - rr_2_pump_mass_flow)
        




        -- === RR PUMP DISCHARGE / JET PUMP HEADER === --
        local compliance = 0.5
        rr_1_outlet_pressure = math.max(0, (rr_1_outlet_pressure + compliance * ((rr_1_pump_mass_flow) - (jetpump_header_1.pump_M1.flow_in)) * dT))







        -- delete this
        -- RR2
        local compliance = 0.5
        rr_2_outlet_pressure = math.max(0, (rr_2_outlet_pressure + compliance * ((rr_2_pump_mass_flow) - (rr_2_jet_pump_mass_flow)) * dT))

        -- COMPARED TO SUCTION PRESSURE: Discharge, Primary, Water density
        result, iterations = jetPumpBisection(0, math.max(0, (rr_2_outlet_pressure-7100)), 750)
        rr_2_jet_pump_mass_flow = result.mp * 10 -- TEMPORARY For 10 same jet pumps (same discharge)




        -- == JET PUMP HEADER PIPING == --
        local discharge_T = 200 -- °C
        local jetpump_rho = steam_properties.getWaterProperties(discharge_T, "density")

        -- RR pump discharge feeds into jet pump M1,
        -- jet pump M1 pressure feeds into L1 and R1, those feed into R2 and L2

        -- table defined at jet pump sim function (jetPumpBisection)
        -- for each pump:
        --               currentP = current pressure in the header node (jet pump primary nozzle stagnation pressure)
        --               upstreamP = simply the pressure upstream of the header that drives the flow into it
        --               flow_in = the mass flow into the header node (from upstream pump or other header node)
        --               pump_flow = the mass flow out of the header node to jet pump

        local function calculateFlowRate(jetpump, outflow, discharge)
            local result, iterations = jetPumpBisection(discharge-7100, math.max(0, (jetpump.currentP-7100)), jetpump_rho)

            local alpha = 0.1 -- apply smoothing to avoid oscillation of doom
            local jet_pump_flow = result.mp * 2 -- (same discharge)
            jetpump.pump_flow = jetpump.pump_flow + alpha * (jet_pump_flow - jetpump.pump_flow)

            local deltaP = jetpump.upstreamP - jetpump.currentP  -- kPa

            local discharge_coeff = 0.7
            local area = 0.1 -- header area in m^2
            local flow_raw = discharge_coeff * area * math.sqrt((2*(math.max(0,(deltaP)*1000)))/jetpump_rho)

            local alpha = 0.1 -- apply smoothing to avoid oscillation of doom
            jetpump.flow_in = jetpump.flow_in + alpha * (flow_raw * jetpump_rho - jetpump.flow_in)

            local compliance = 0.1
            jetpump.currentP = jetpump.currentP + compliance * (jetpump.flow_in - outflow - jet_pump_flow) * dT
            -- TODO: check if this works :3

            return result
        end

        -- upstream pressure update
        jetpump_header_1.pump_M1.upstreamP  = rr_1_outlet_pressure
        jetpump_header_1.pump_R1.upstreamP = jetpump_header_1.pump_M1.currentP
        jetpump_header_1.pump_L1.upstreamP = jetpump_header_1.pump_M1.currentP
        jetpump_header_1.pump_R2.upstreamP = jetpump_header_1.pump_R1.currentP
        jetpump_header_1.pump_L2.upstreamP = jetpump_header_1.pump_L1.currentP

        -- current pressure & flow rate update
        jetpump_M1_result = calculateFlowRate(jetpump_header_1.pump_M1, jetpump_header_1.pump_R1.flow_in + jetpump_header_1.pump_L1.flow_in, jetpump_M1_discharge)
        jetpump_R1_result = calculateFlowRate(jetpump_header_1.pump_R1, jetpump_header_1.pump_R2.flow_in, jetpump_R1_discharge)
        jetpump_L1_result = calculateFlowRate(jetpump_header_1.pump_L1, jetpump_header_1.pump_L2.flow_in, jetpump_L1_discharge)
        jetpump_R2_result = calculateFlowRate(jetpump_header_1.pump_R2, 0, jetpump_R2_discharge)
        jetpump_L2_result = calculateFlowRate(jetpump_header_1.pump_L2, 0, jetpump_L2_discharge)

        local jetpump_M1_discharge_outflow = 300 * math.sqrt((2*(math.max(0,(jetpump_M1_discharge - 7100)*1000)))/jetpump_rho)
        local jetpump_R1_discharge_outflow = 300 * math.sqrt((2*(math.max(0,(jetpump_R1_discharge - 7100)*1000)))/jetpump_rho)
        local jetpump_L1_discharge_outflow = 300 * math.sqrt((2*(math.max(0,(jetpump_L1_discharge - 7100)*1000)))/jetpump_rho)
        local jetpump_R2_discharge_outflow = 300 * math.sqrt((2*(math.max(0,(jetpump_R2_discharge - 7100)*1000)))/jetpump_rho)
        local jetpump_L2_discharge_outflow = 300 * math.sqrt((2*(math.max(0,(jetpump_L2_discharge - 7100)*1000)))/jetpump_rho)

        local compliance = 0.001
        jetpump_M1_discharge = jetpump_M1_discharge + compliance * (jetpump_M1_result.mm - jetpump_M1_discharge_outflow) * dT
        jetpump_R1_discharge = jetpump_R1_discharge + compliance * (jetpump_R1_result.mm - jetpump_R1_discharge_outflow) * dT
        jetpump_L1_discharge = jetpump_L1_discharge + compliance * (jetpump_L1_result.mm - jetpump_L1_discharge_outflow) * dT
        jetpump_R2_discharge = jetpump_R2_discharge + compliance * (jetpump_R2_result.mm - jetpump_R2_discharge_outflow) * dT
        jetpump_L2_discharge = jetpump_L2_discharge + compliance * (jetpump_L2_result.mm - jetpump_L2_discharge_outflow) * dT


        if data == 1 then
            print()
            print()
            print()
            print()
            print()
            print()
            print("FEED FLOW: "..feedwater_sparger_inflow)
            print("STEAM FLOW: "..steam_rate)
            print("Annulus %: "..annulus_fill)
            print("Bottom %: "..core_bottom_fill)
            print("Top %: "..core_top_fill)
            print("Core %: "..core_fill)
            print("Total mass: "..core_water_mass + core_bottom_water_mass + annulus_water_mass + core_top_water_mass)
            print("======================================")
            print("RR1 Drive RPM: "..rr_1_drive_rpm)
            print("RR1 RPM: "..rr_1_rpm)
            print("RR1 Drive current: "..rr_1_drive_current)
            print("RR1 EFF: "..rr_1_efficiency)
            print("RR1 Scoop: "..rr_1_scoop_setpoint)
            print("RR1 Speed setpoint: "..rr_1_speed_setpoint)
            print("Rate: "..rr_1_rate)
            print("Rate TGT: "..rr_1_rate_setpoint)
            print("======================================")
            print("RR2 Drive RPM: "..rr_2_drive_rpm)
            print("RR2 RPM: "..rr_2_rpm)
            print("RR2 Drive current: "..rr_2_drive_current)
            print("RR2 EFF: "..rr_2_efficiency)
            print("RR2 Scoop: "..rr_2_scoop_setpoint)
            print("RR2 Speed setpoint: "..rr_2_speed_setpoint)
            print("Rate: "..rr_2_rate)
            print("Rate TGT: "..rr_2_rate_setpoint)
            print("======================================")
            print("RR1 Speed: "..rr_1_rpm)
            print("RR1 Pump Flow: "..rr_1_pump_mass_flow)
            print("RR1 Discharge: "..rr_1_outlet_pressure)
            print("M1 node P: "..math.floor(jetpump_header_1.pump_M1.currentP).." Discharge: "..math.floor(jetpump_M1_discharge))
            print("R1 node P: "..math.floor(jetpump_header_1.pump_R1.currentP).." Discharge: "..math.floor(jetpump_R1_discharge))
            print("L1 node P: "..math.floor(jetpump_header_1.pump_L1.currentP).." Discharge: "..math.floor(jetpump_L1_discharge))
            print("R2 node P: "..math.floor(jetpump_header_1.pump_R2.currentP).." Discharge: "..math.floor(jetpump_R2_discharge))
            print("L2 node P: "..math.floor(jetpump_header_1.pump_L2.currentP).." Discharge: "..math.floor(jetpump_L2_discharge))
            print("M1 jet pump flow: "..math.floor(jetpump_header_1.pump_M1.pump_flow).."  Total: "..math.floor(jetpump_M1_result.mm))
            print("R1 jet pump flow: "..math.floor(jetpump_header_1.pump_R1.pump_flow).."  Total: "..math.floor(jetpump_R1_result.mm))
            print("L1 jet pump flow: "..math.floor(jetpump_header_1.pump_L1.pump_flow).."  Total: "..math.floor(jetpump_L1_result.mm))
            print("R2 jet pump flow: "..math.floor(jetpump_header_1.pump_R2.pump_flow).."  Total: "..math.floor(jetpump_R2_result.mm))
            print("L2 jet pump flow: "..math.floor(jetpump_header_1.pump_L2.pump_flow).."  Total: "..math.floor(jetpump_L2_result.mm))
            print("Sum: "..math.floor(jetpump_header_1.pump_M1.pump_flow + jetpump_header_1.pump_R1.pump_flow + jetpump_header_1.pump_L1.pump_flow + jetpump_header_1.pump_R2.pump_flow + jetpump_header_1.pump_L2.pump_flow))
            print(jetpump_M1_discharge_outflow)
        end



        sendValues()

        sleep(dT)

    end
end


while true do
    parallel.waitForAny(simLoop, readUpdates)
end



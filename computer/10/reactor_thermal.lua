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
local annulus_jet_pump_suction_h = 4.075
-- suction port height for RR is zero
-- =>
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
feedwater_sparger_inflow = 1200

-- SEND OUTPUT VALUES TO COMM SERVER
local CHANNEL = 10

local function sendValues()
    local fields = {
        { "power", power },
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
    const.Ap = 0.20 * const.At;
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
    local Pm = Pm - 0.5 * const.rho * const.Km * vm^2 -- apply loss

    local vd = vm * (const.Am/const.Ad) -- diffuser outlet velocity§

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
core_top_water_mass = 0
annulus_water_mass = 0
core_bottom_water_mass = 0


rr_pump_1_drive = "true"
rr_pump_2_drive = "true"
rr_1_drive_rpm = 0
rr_1_drive_motor_torque = 0
rr_1_angular_velocity = 0
rr_1_rpm = 0

rr_1_pump_torque = 0
rr_1_pump_mass_flow = 0
rr_1_outlet_pressure = 7100

rr_1_jet_pump_mass_flow = 0

coupler_torque = 0
------------------------
-- PHYSICS SIMULATION --
------------------------
function simLoop()
    while true do

        local temperature = 283 -- temporary annulus temperature
        local recirc_flow = 100 -- kg/s -- temporary value - isolated flow from annulus to core bottom

        annulus_water_density = steam_properties.getWaterProperties(temperature, "density") -- POSSIBLE ISSUE DURING DENSITY DROPS (excessive water mass)
        annulus_water_mass_capacity = annulus_water_density * annulus_volume
        annulus_max_immediate_inflow = annulus_water_mass_capacity - annulus_water_mass
        annulus_overflow = math.max(0, (feedwater_sparger_inflow - recirc_flow - annulus_max_immediate_inflow))

        annulus_water_mass = math.min(annulus_water_mass_capacity, (annulus_water_mass + (feedwater_sparger_inflow - recirc_flow) * dT))
        annulus_fill = annulus_water_mass / annulus_water_mass_capacity



        core_bottom_water_density = steam_properties.getWaterProperties(temperature, "density")
        core_bottom_water_mass_capacity = core_bottom_water_density * core_bottom_volume

        core_bottom_water_mass = math.min(core_bottom_water_mass_capacity, (core_bottom_water_mass + (annulus_overflow + recirc_flow) * dT))
        core_bottom_fill = core_bottom_water_mass / core_bottom_water_mass_capacity
        core_bottom_max_immediate_inflow = core_bottom_water_mass_capacity - core_bottom_water_mass
        core_bottom_overflow = math.max(0, (annulus_overflow + recirc_flow - core_bottom_max_immediate_inflow))



        core_water_density = steam_properties.getWaterProperties(temperature, "density")
        core_water_mass_capacity = core_water_density * core_volume

        core_water_mass = math.min(core_water_mass_capacity, (core_water_mass + core_bottom_overflow * dT))
        core_fill = core_water_mass / core_water_mass_capacity
        core_max_immediate_inflow = core_water_mass_capacity - core_water_mass
        core_overflow = math.max(0, (annulus_overflow - core_max_immediate_inflow))



        core_top_water_density = steam_properties.getWaterProperties(temperature, "density")
        core_top_water_mass_capacity = core_top_water_density * core_top_volume

        core_top_water_mass = math.min(core_top_water_mass_capacity, (core_top_water_mass + core_overflow * dT))
        core_top_fill = core_top_water_mass / core_top_water_mass_capacity






        -- === RR PUMP SIM === --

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

        --motor specs, inertia, angular_velocity, external_torque, torque_old, line-line voltage, grid frequency
        if rr_pump_1_drive == "true" then rr_1_drive_voltage = 6000 else rr_1_drive_voltage = 0 end
        rr_1_drive_rpm, rr_1_drive_current, rr_1_drive_motor_torque = inductionMotor(rr_motor_specs, 150, rr_1_drive_angular_velocity, coupler_torque, rr_1_drive_motor_torque, rr_1_drive_voltage, 50)
        




        -- fluid coupler
        local coupler_K = 160000       -- coupler coefficient, design -> max torque at 1 slip and 1 scoop
        local scoop = 1
        local slip = 0

        if rr_1_drive_angular_velocity > 0 then
            slip = (rr_1_drive_angular_velocity - rr_1_angular_velocity) / rr_1_drive_angular_velocity
        end

        slip = math.max(0, math.min(1, slip))
        local pump_inertia = 200

        coupler_torque = coupler_K * slip * scoop
        
        local acceleration = (coupler_torque-rr_1_pump_torque)/pump_inertia
        local rr_1_angular_velocity_new = math.max(0, (rr_1_angular_velocity + acceleration * dT))

        local alpha = 0.5
        rr_1_angular_velocity = rr_1_angular_velocity + alpha * (rr_1_angular_velocity_new - rr_1_angular_velocity)
        rr_1_rpm = rr_1_angular_velocity * 60 / (2 * math.pi)
        


        
        -- shutoff_head, flow_coefficient, rpm, rated_rpm, suction_P, discharge_T, discharge_P
        rr_1_pump_mass_flow_new, rr_1_pump_torque, rr_1_efficiency = pumpFlow(220, 10, rr_1_rpm, 3000, 7100*1000, 280, rr_1_outlet_pressure*1000)

        local alpha = 0.1
        rr_1_pump_mass_flow = rr_1_pump_mass_flow + alpha * (rr_1_pump_mass_flow_new - rr_1_pump_mass_flow)
        



        -- === RR PUMP DISCHARGE / JET PUMP HEADER === --
        local compliance = 0.5
        rr_1_outlet_pressure = math.max(0, (rr_1_outlet_pressure + compliance * ((rr_1_pump_mass_flow) - (rr_1_jet_pump_mass_flow)) * dT))

        -- COMPARED TO SUCTION PRESSURE: Discharge, Primary, Water density
        result, iterations = jetPumpBisection(10, math.max(0, (rr_1_outlet_pressure-7100)), 750)

        rr_1_jet_pump_mass_flow = result.mp * 10




        if data == 1 then
            print()
            print()
            print()
            print()
            print()
            print()
            print(power)
            print("FEED FLOW: "..feedwater_sparger_inflow)
            print(annulus_volume.." "..annulus_water_mass_capacity.." "..annulus_water_density)
            print(core_bottom_volume.." "..core_bottom_water_mass_capacity)
            print(core_volume.." "..core_top_water_mass_capacity)
            print("Annulus %: "..annulus_fill.."   Overflow: "..annulus_overflow)
            print("Bottom %: "..core_bottom_fill)
            print("Top %: "..core_top_fill)
            print("Core %: "..core_fill)
            print("======================================")
            print("RR1 Drive RPM: "..rr_1_drive_rpm)
            print(rr_1_drive_motor_torque)
            print(coupler_torque)
            print("RR1 Drive current: "..rr_1_drive_current)
            print("RR1 RPM: "..rr_1_rpm.."   slip: "..slip)
            print("mdot: "..rr_1_pump_mass_flow)
            print("discharge P: "..rr_1_outlet_pressure)
            print(result.mp * 10 .."   "..result.mm*10)
            print(result.ms/result.mp)
        end



        sendValues()

        sleep(dT)

    end
end


while true do
    parallel.waitForAny(simLoop, readUpdates)
end



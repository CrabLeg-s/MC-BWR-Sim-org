arguments = { ... }
os.loadAPI("comm_manager.lua")
os.loadAPI("steam_properties.lua")

local modem = peripheral.find("modem") or error("No modem attached", 0)
modem.open(5)

dT = tonumber(arguments[1])
data = tonumber(arguments[2])

local channel, initState

repeat
    local _, _, receivedChannel, _, receivedMessage = os.pullEvent("modem_message")

    if receivedChannel == 5 then
        channel = receivedChannel
        initState = receivedMessage
    end
until channel == 5


preheaters = initState.preheaters


condenser_pressure = initState.condenser_pressure
msl_pressure = initState.msl_pressure
crossover_pipe_pressure = initState.crossover_pipe_pressure
fwp_outlet_pressure = initState.fwp_discharge
cbp_outlet_pressure = initState.cbp_discharge
cp_outlet_pressure = initState.cp_discharge

isentropic_efficiency = 0.92
steam_R = 461.5 -- J/(kg*K)


sparger_outflow = 0 -- volumetric flow
sparger_mass_outflow = initState.feedwater_sparger_flow

fwp_1_rpm = initState.fwp_1_rpm
fwp_1_angular_velocity = fwp_1_rpm * (2 * math.pi) / 60
fwp_1_shaft_torque = 0
fwp_1_mass_flow = initState.fwp_1_flow

fwp_2_rpm = initState.fwp_2_rpm
fwp_2_angular_velocity = fwp_2_rpm * (2 * math.pi) / 60
fwp_2_shaft_torque = 0
fwp_2_mass_flow = initState.fwp_2_flow

fwp_pump_1 = initState.input_fwp_pump_1
fwp_pump_2 = initState.input_fwp_pump_2



cbp_1_rpm = initState.cbp_1_rpm
cbp_1_angular_velocity = cbp_1_rpm * (2 * math.pi) / 60
cbp_1_pump_torque = 0
cbp_1_motor_torque = 0
cbp_1_mass_flow = initState.cbp_1_flow

cbp_2_rpm = initState.cbp_2_rpm
cbp_2_angular_velocity = cbp_2_rpm * (2 * math.pi) / 60
cbp_2_pump_torque = 0
cbp_2_motor_torque = 0
cbp_2_mass_flow = initState.cbp_2_flow



cp_1_rpm = initState.cp_1_rpm
cp_1_angular_velocity = cp_1_rpm * (2 * math.pi) / 60
cp_1_pump_torque = 0
cp_1_motor_torque = 0
cp_1_mass_flow = initState.cp_1_flow
cp_pump_1 = initState.input_cp_pump_1

cp_2_rpm = initState.cp_2_rpm
cp_2_angular_velocity = cp_2_rpm * (2 * math.pi) / 60
cp_2_pump_torque = 0
cp_2_motor_torque = 0
cp_2_mass_flow = initState.cp_2_flow
cp_pump_2 = initState.input_cp_pump_2


fwp_pump_1_lp = initState.input_fwp_pump_1_lp
fwp_pump_1_hp = initState.input_fwp_pump_1_hp
fwp_pump_2_lp = initState.input_fwp_pump_2_lp
fwp_pump_2_hp = initState.input_fwp_pump_2_hp


fwp_1_lp_trb_steam_inflow = initState.fwp_1_lp_trb_steam_inflow
fwp_2_lp_trb_steam_inflow = initState.fwp_2_lp_trb_steam_inflow

LP_extraction_pressures = initState.LP_extraction_pressures
LP_extraction_enthalpies = initState.LP_extraction_enthalpies
LP_extraction_qualities = initState.LP_extraction_qualities

-- SEND OUTPUT VALUES TO COMM SERVER
local CHANNEL = 11

local function sendValues()
    local fields = {
        fwp_1_rpm = fwp_1_rpm or 0,
        fwp_2_rpm = fwp_2_rpm or 0,
        fwp_1_flow = fwp_1_mass_flow or 0,
        fwp_2_flow = fwp_2_mass_flow or 0,
        fwp_discharge = fwp_outlet_pressure or 0,

        feedwater_sparger_flow = sparger_mass_outflow or 0,

        cp_1_rpm = cp_1_rpm or 0,
        cp_2_rpm = cp_2_rpm or 0,
        cp_1_flow = cp_1_mass_flow or 0,
        cp_2_flow = cp_2_mass_flow or 0,
        cp_1_current = cp_1_current or 0,
        cp_2_current = cp_2_current or 0,
        cp_discharge = cp_outlet_pressure or 0, -- same discharge for both pumps

        cbp_1_rpm = cbp_1_rpm or 0,
        cbp_2_rpm = cbp_2_rpm or 0,
        cbp_1_flow = cbp_1_mass_flow or 0,
        cbp_2_flow = cbp_2_mass_flow or 0,
        cbp_1_current = cbp_1_current or 0,
        cbp_2_current = cbp_2_current or 0,
        cbp_discharge = cbp_outlet_pressure or 0, -- same discharge for both pumps

        cbp_1_torque = cbp_1_pump_torque or 0, -- additional debug data
        cbp_1_efficiency = cbp_1_efficiency or 0,

        fwp_pump_1_lp_status = fwp_pump_1_lp_status or 0,
        fwp_pump_1_hp_status = fwp_pump_1_hp_status or 0,
        fwp_pump_2_lp_status = fwp_pump_2_lp_status or 0,
        fwp_pump_2_hp_status = fwp_pump_2_hp_status or 0,

        fwp1_hp_flow_setpoint = fwp_1_hp_flow_setpoint or 0,
        fwp1_lp_flow_setpoint = fwp_1_lp_flow_setpoint or 0,
        fwp2_hp_flow_setpoint = fwp_2_hp_flow_setpoint or 0,
        fwp2_lp_flow_setpoint = fwp_2_lp_flow_setpoint or 0,

        fwp_1_lp_trb_steam_inflow = fwp_1_lp_trb_steam_inflow or 0,
        fwp_2_lp_trb_steam_inflow = fwp_2_lp_trb_steam_inflow or 0,

        preheaters = preheaters,
    }

    modem.transmit(CHANNEL, 11, fields)
end


function readUpdates()
    while true do
        local _, _, channel, _, message = os.pullEvent("modem_message")

        local state = message

        if channel == 5 then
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

            LP_extraction_pressures = state.LP_extraction_pressures
            LP_extraction_enthalpies = state.LP_extraction_enthalpies
            LP_extraction_qualities = state.LP_extraction_qualities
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







-- read preheater geometry from file
local file = fs.open("Geometry/preheaters.txt", "r")
local preheater_geometry = textutils.unserialise(file.readAll()) or {}
file.close()

-- preheater_geometry contains all preheater geometries (LP1-LP6, HP1-HP2)
-- file location, read above ^^

local function buildGeometry(geometry) -- builds remaining geometry stats (wall thermal resistance, wall thermal mass)
    geometry.tube_crosssection = (math.pi * (geometry.tube_ID / 2)^2) * geometry.n_tubes
    geometry.tube_ID_area = math.pi * geometry.tube_ID * geometry.tube_length * geometry.n_tubes
    geometry.tube_OD_area = math.pi * geometry.tube_OD * geometry.tube_length * geometry.n_tubes

    geometry.R_wall = (math.log(geometry.tube_OD / geometry.tube_ID)) / (2 * math.pi * geometry.wall_thermal_conductivity * geometry.tube_length * geometry.n_tubes)
    geometry.A_wall_per_tube = (math.pi / 4) * (geometry.tube_OD^2 - geometry.tube_ID^2)
    geometry.wall_thermal_mass = geometry.wall_density * geometry.wall_specific_heat * geometry.A_wall_per_tube * geometry.tube_length * geometry.n_tubes
end

for _, i in pairs(preheater_geometry) do
    buildGeometry(i)
end

-- buildGeometry(preheater_geometry.LP1)
-- buildGeometry(preheater_geometry.LP2)
-- ...



preheaters.LP1.input.subcooler_fill_setpoint = 0.05
preheaters.LP2.input.subcooler_fill_setpoint = 0.05
preheaters.LP3.input.subcooler_fill_setpoint = 0.05
preheaters.LP4.input.subcooler_fill_setpoint = 0.05


function heater(values, GEOMETRY) -- "geometry" in caps for readability or something (seemed cool)

    -- Variable assignment for readability in the function
    values.output.subcooler.feedwater_temp_in     = values.input.feedwater_temp_inflow

    local feedwater_mass_flow       = values.input.feedwater_mass_flow
    local steam_inflow_rate         = values.input.steam_inflow_rate
    local steam_inflow_quality      = values.input.steam_inflow_quality
    local shell_pressure            = values.output.shell_pressure
    local shell_satP                = values.output.shell_satP
    local shell_steam_mass          = values.output.shell_steam_mass

    local stagnation_pressure       = values.input.stagnation_pressure -- upstream pressure
    local stagnation_enthalpy       = values.input.stagnation_enthalpy -- enthalpy upstream of the heater inlet

    local hf  = steam_properties.getSatLiquidEnthalpy(shell_pressure)  
    local hfg = steam_properties.getLatentHeat(shell_pressure)


    local steam_inflow_quality      = math.max(0, math.min(1, (stagnation_enthalpy - hf) / hfg)) -- steam quality of the inflowing steam
    local Q_superheat = math.max(0, (steam_inflow_rate * (stagnation_enthalpy - (hfg + hf)))) -- desuperheat energy required [kW]
                                                                                              -- NO DESUPERHEAT SECTION, THIS JUST ADDS EXTRA ENERGY                                  
                                                                                              -- heater steam properties (pressure, temperature) are assumed
                                                                                              -- to be for saturated steam, this may cause issues in the future
                                                                                              -- if steam quality > 1 (not what the preheater should usually
                                                                                              -- be handling)
    local subcooler = values.output.subcooler

    local condensing = values.output.condensing

    
    
    -- ==================
    -- == BASIC VALUES ==
    -- ==================
    local g_constant = 9.81

    local steam_latent_heat = steam_properties.getLatentHeat(shell_pressure/1000)
    local steam_satT = steam_properties.antoineT(shell_satP/1000)
    local shell_steam_temperature = steam_satT 

    local discharge_coeff = 0.7
    local preheater_inlet_orifice_area = 0.4 -- m²
    local gamma = 1.3

    local steam_inflow_rate
    local new_inflow_rate
    if stagnation_pressure < shell_pressure then
        steam_inflow_rate = 0
    else
        steam_inflow_rate = math.max(0, discharge_coeff * preheater_inlet_orifice_area * stagnation_pressure *
        math.sqrt(
            (2 * gamma / ((gamma - 1) * steam_R * (steam_satT + 273.15))) *
            ((shell_pressure / stagnation_pressure)^(2/gamma) -
            (shell_pressure / stagnation_pressure)^((gamma + 1)/gamma))
        ))
    end

    local rho = steam_properties.getWaterProperties(subcooler.shell_water_temp, "density")
    local subcooler_fill = math.min(1, math.max(0, subcooler.water_mass / (rho * GEOMETRY.shell_volume))) -- mass vs mass capacity
    drain_flow_rate = math.max(0, (steam_inflow_rate - (values.input.subcooler_fill_setpoint - subcooler_fill) * 1000)) -- temporary drain flow P controller

    local steamgeo = {
        tube_crosssection = GEOMETRY.tube_crosssection, -- only used for feedwater flow velocity
        tube_ID_area = GEOMETRY.tube_ID_area * (1-subcooler_fill),
        tube_OD_area = GEOMETRY.tube_OD_area * (1-subcooler_fill),

        R_wall = GEOMETRY.R_wall / (1-subcooler_fill),
        wall_thermal_mass = GEOMETRY.wall_thermal_mass * (1-subcooler_fill) ,
        
        tube_ID = GEOMETRY.tube_ID,
        tube_OD = GEOMETRY.tube_OD,

        -- n_tubes = GEOMETRY.n_tubes, -- not needed for sim
        -- tube_length = GEOMETRY.tube_length * (1-subcooler_fill), -- not needed for sim

        n_vertical_tubes = GEOMETRY.n_vertical_tubes, -- the same, used for heat transfer degradation
        shell_volume = GEOMETRY.shell_volume * (1-subcooler_fill), -- self explanatory
    }

    local subcoolgeo = {
        tube_crosssection = GEOMETRY.tube_crosssection, -- only used for feedwater flow velocity
        tube_ID_area = GEOMETRY.tube_ID_area * (subcooler_fill),
        tube_OD_area = GEOMETRY.tube_OD_area * (subcooler_fill),

        R_wall = GEOMETRY.R_wall / (subcooler_fill),
        wall_thermal_mass = GEOMETRY.wall_thermal_mass * (subcooler_fill) ,
        
        tube_ID = GEOMETRY.tube_ID,
        tube_OD = GEOMETRY.tube_OD,

        -- n_tubes = GEOMETRY.n_tubes, -- not needed for sim
        -- tube_length = GEOMETRY.tube_length * (subcooler_fill), -- not needed for sim

        -- n_vertical_tubes = GEOMETRY.n_vertical_tubes, -- not needed for water heat transfer
        shell_volume = GEOMETRY.shell_volume * (subcooler_fill), -- self explanatory
    }

    


        
    -- ========================
    -- == SUBCOOLING SECTION ==
    -- ========================
    do
        -- assign required feedwater values
        local feedwater_temp_average = (subcooler.feedwater_temp_in + subcooler.feedwater_temp_out) / 2
        local feedwater_specific_heat = (steam_properties.getWaterProperties(feedwater_temp_average, "specificheat"))
        
        -- =============================
        -- == FEEDWATER HEAT TRANSFER ==
        -- =============================
        local feedwater_density = steam_properties.getWaterProperties(feedwater_temp_average, "density")
        local feedwater_dynamic_viscosity = steam_properties.getWaterProperties(feedwater_temp_average, "viscosity")
        local feedwater_thermal_conductivity = steam_properties.getWaterProperties(feedwater_temp_average, "conductivity")
        local feedwater_flow_velocity = feedwater_mass_flow / (feedwater_density * steamgeo.tube_crosssection)
        
        local Reynold = (feedwater_density * feedwater_flow_velocity * steamgeo.tube_ID) / feedwater_dynamic_viscosity
        local Prandtl = (feedwater_specific_heat * feedwater_dynamic_viscosity) / feedwater_thermal_conductivity

        -- Dittus–Boelter equation is most suitable for turbulent flow. Low (laminar) flow at Re < 10000 results in (supposedly) inaccurate heat transfer coefficients.
        -- The Gnielinski correlation is preferable for laminar flow (supposedly) (not used)
        local Nusselt = 0.023 * Reynold^0.8 * Prandtl^0.4
        tube_heat_transfer_coeff = Nusselt *
            (feedwater_thermal_conductivity / steamgeo.tube_ID)
        

        local subcooler_density = steam_properties.getWaterProperties(subcooler.shell_water_temp, "density")
        local subcooler_dynamic_viscosity = steam_properties.getWaterProperties(subcooler.shell_water_temp, "viscosity")
        local subcooler_thermal_conductivity = steam_properties.getWaterProperties(subcooler.shell_water_temp, "conductivity")
        local subcooler_specific_heat = steam_properties.getWaterProperties(subcooler.shell_water_temp, "specificheat")
        local subcooler_beta = steam_properties.getWaterProperties(subcooler.shell_water_temp, "beta") -- thermal expansion coefficient

        -- shell (subcooler region) heat transfer coefficient (naturally circulating water)
        local Prandtl = (subcooler_specific_heat * subcooler_dynamic_viscosity) / subcooler_thermal_conductivity
        local Rayleigh = (g_constant * subcooler_beta * math.abs(subcooler.tube_OD_temp - subcooler.shell_water_temp) * subcoolgeo.tube_OD^3)
                       / ( (subcooler_dynamic_viscosity / subcooler_density) * (subcooler_thermal_conductivity / (subcooler_density * subcooler_specific_heat)) )
        -- Rayleigh number = (gravity * thermal_expansion_coefficient * temperature_difference * characteristic_length^3)
        --                 / (kinematic_viscosity * thermal_diffusivity)

        local Nusselt = (0.60 + (0.387 * Rayleigh^0.166667) / (1 + (0.559 / Prandtl)^0.5625)^0.296296)^2
        -- Nu = (0.60 + (0.387 * Ra^(1/6)) / (1 + (0.559 / Pr)^(9/16))^(8/27))^2
        -- yeah...

        local shell_heat_transfer_coeff = (Nusselt * subcooler_thermal_conductivity) / subcoolgeo.tube_OD

        local Rshell = 1/(shell_heat_transfer_coeff*subcoolgeo.tube_OD_area)
        local Rtube = 1/(tube_heat_transfer_coeff*subcoolgeo.tube_ID_area)
        local Rwall_half = subcoolgeo.R_wall / 2 -- 1/2 for each side - water & steam side


        subcooler.tube_OD_temp = (subcooler.shell_water_temp / Rshell + subcooler.tube_temp / Rwall_half) / (1/Rshell + 1/Rwall_half)
        subcooler.tube_ID_temp = (feedwater_temp_average / Rtube + subcooler.tube_temp / Rwall_half) / (1/Rtube + 1/Rwall_half)

        subcooler.Q_shell = math.max(0, (subcooler.shell_water_temp - subcooler.tube_OD_temp) / Rshell)
        subcooler.Q_tube = math.max(0, (subcooler.tube_ID_temp - feedwater_temp_average) / Rtube)

        subcooler.tube_temp = subcooler.tube_temp + (subcooler.Q_shell - subcooler.Q_tube) / subcoolgeo.wall_thermal_mass * dT
        subcooler.tube_OD_temp = subcooler.shell_water_temp - subcooler.Q_shell * Rshell
        subcooler.tube_ID_temp = feedwater_temp_average + subcooler.Q_tube * Rtube

        -- OUTPUT: Heat balance
        local alpha = 0.1 -- damping factor
        subcooler.feedwater_temp_out = alpha * (subcooler.feedwater_temp_in + (subcooler.Q_tube / (feedwater_mass_flow * feedwater_specific_heat))) + (1 - alpha) * subcooler.feedwater_temp_out

        if subcooler.water_mass == 0 then
            subcooler.shell_water_temp = subcooler.shell_water_temp
        else
            subcooler.shell_water_temp = subcooler.shell_water_temp - ((subcooler.Q_shell * dT) / (subcooler.water_mass * subcooler_specific_heat))
        end
    end

    -- feedwater flows from cooler to condensing & desuperheating section
    condensing.feedwater_temp_in = subcooler.feedwater_temp_out



    -- =========================================
    -- == CONDENSING & DESUPERHEATING SECTION ==
    -- =========================================    

    -- pressure update is up here due to init issues
    shell_satP = (shell_steam_mass*steam_R*(steam_satT + 273.15))/steamgeo.shell_volume -- mRT/V -> Pa
    shell_pressure = (shell_steam_mass*steam_R*(shell_steam_temperature + 273.15))/steamgeo.shell_volume -- mRT/V -> Pa

    do
        local feedwater_temp_average = (condensing.feedwater_temp_in + condensing.feedwater_temp_out) / 2
        local feedwater_specific_heat = (steam_properties.getWaterProperties(feedwater_temp_average, "specificheat"))

        -- =============================
        -- == FEEDWATER HEAT TRANSFER ==
        -- =============================        
        local feedwater_density = steam_properties.getWaterProperties(feedwater_temp_average, "density")
        local feedwater_dynamic_viscosity = steam_properties.getWaterProperties(feedwater_temp_average, "viscosity")
        local feedwater_thermal_conductivity = steam_properties.getWaterProperties(feedwater_temp_average, "conductivity")
        local feedwater_flow_velocity = feedwater_mass_flow / (feedwater_density * steamgeo.tube_crosssection)  

        local Reynold = (feedwater_density * feedwater_flow_velocity * steamgeo.tube_ID) / feedwater_dynamic_viscosity
        local Prandtl = (feedwater_specific_heat * feedwater_dynamic_viscosity) / feedwater_thermal_conductivity    

        -- Dittus–Boelter equation is most suitable for turbulent flow. Low (laminar) flow at Re < 10000 results in (supposedly) inaccurate heat transfer coefficients.
        -- The Gnielinski correlation is preferable for laminar flow (supposedly) (not used)
        local Nusselt = 0.023 * Reynold^0.8 * Prandtl^0.4
        local tube_heat_transfer_coeff = Nusselt *
            (feedwater_thermal_conductivity / steamgeo.tube_ID) 

        -- Shell side heat transfer
        local condensate_film_density = steam_properties.getWaterProperties(steam_satT, "density")
        local steam_density = shell_steam_mass/steamgeo.shell_volume
        local steam_specific_heat = steam_properties.getSpecificHeat(shell_pressure/1000)
        local condensate_film_thermal_conductivity = steam_properties.getWaterProperties(steam_satT, "conductivity")
        local condensate_film_viscosity = steam_properties.getWaterProperties(steam_satT, "viscosity")
        local condensate_film_specific_heat = steam_properties.getWaterProperties(steam_satT, "specificheat")   

        local min_dT = 2 -- minimum dT - prevent division by zero
        local steam_sat_OD_dT = math.sqrt((steam_satT - condensing.tube_OD_temp)^2 + (min_dT)^2)   

        local h_fg_eff = steam_latent_heat + 0.68 * (condensate_film_specific_heat/1000) * steam_sat_OD_dT
        local density_difference = math.max(0.001, condensate_film_density-steam_density)
        local steam_heat_transfer_coefficient = steamgeo.n_vertical_tubes^(-1/6) * 0.725 * ((condensate_film_density*(density_difference) * g_constant * h_fg_eff * 1000 * (condensate_film_thermal_conductivity)^3)/(condensate_film_viscosity*steamgeo.tube_OD*(steam_sat_OD_dT)))^(1/4)  



        -- Shell & Tube side heat transfer coupling (Wall temp)
        local Rshell = 1/(steam_heat_transfer_coefficient*steamgeo.tube_OD_area)
        local Rtube = 1/(tube_heat_transfer_coeff*steamgeo.tube_ID_area)
        local Rwall_half = steamgeo.R_wall / 2 -- 1/2 for each side - water & steam side    

        condensing.tube_OD_temp = (steam_satT / Rshell + condensing.tube_temp / Rwall_half) / (1/Rshell + 1/Rwall_half)
        condensing.tube_ID_temp = (feedwater_temp_average / Rtube + condensing.tube_temp / Rwall_half) / (1/Rtube + 1/Rwall_half) 


        -- output transfer medium temperatures
        condensing.Q_steam = math.max(0, (steam_satT - condensing.tube_OD_temp) / Rshell)
        condensing.Q_water = math.max(0, (condensing.tube_ID_temp - feedwater_temp_average) / Rtube)    

        condensing.tube_temp = condensing.tube_temp + (condensing.Q_steam + (Q_superheat*1000) - condensing.Q_water) / steamgeo.wall_thermal_mass * dT
        condensing.tube_OD_temp = steam_satT - (condensing.Q_steam + (Q_superheat*1000)) * Rshell
        condensing.tube_ID_temp = feedwater_temp_average + condensing.Q_water * Rtube 

        local alpha = 0.1 -- damping factor
        condensing.feedwater_temp_out = alpha * (condensing.feedwater_temp_in + (condensing.Q_water / (feedwater_mass_flow * feedwater_specific_heat))) + (1 - alpha) * condensing.feedwater_temp_out

        -- mass balance
        local alpha = 0.01 -- damping factor
        condensing.steam_condensation_rate = math.max(0, (alpha * ((condensing.Q_steam - (Q_superheat*1000)) / (steam_latent_heat * 1000)) + (1 - alpha) * condensing.steam_condensation_rate))  
        subcooler.shell_water_temp = (subcooler.water_mass * subcooler.shell_water_temp 
                                     + condensing.steam_condensation_rate * dT * steam_satT)
                                     / (subcooler.water_mass + condensing.steam_condensation_rate * dT) -- WARN/TODO: ADD TEMPERATURE BALANCE FOR LOW QUALITY STEAM INFLOW

        -- mass balance 
        local alpha = 0.1
        local net_flow = steam_inflow_rate * steam_inflow_quality
            - condensing.steam_condensation_rate
        new_inflow_rate = condensing.steam_condensation_rate -- real flow for upstream volume mass update (turbine extraction)
            + alpha * net_flow

        shell_steam_mass = math.max(0.1,
            shell_steam_mass + new_inflow_rate * dT
                - condensing.steam_condensation_rate * dT
            )

        subcooler.water_mass = subcooler.water_mass + ((new_inflow_rate*(1-steam_inflow_quality)) - drain_flow_rate + condensing.steam_condensation_rate) * dT

        -- debug
        condensing.satT = steam_satT
    end


    
    -- Output assignment
    values.output.shell_pressure           = shell_pressure
    values.output.shell_satP               = shell_satP
    values.output.tube_ID_temp             = tube_ID_temp
    values.output.tube_temp                = tube_temp
    values.output.tube_OD_temp             = tube_OD_temp
    values.output.shell_steam_mass         = shell_steam_mass
    values.output.steam_inflow_quality     = steam_inflow_quality

    values.output.subcooler                = subcooler
    values.output.condensing               = condensing

    values.input.steam_inflow_rate         = new_inflow_rate
    values.input.drain_flow_rate           = drain_flow_rate

    -- debug
    values.output.subcooler_fill           = subcooler_fill
    values.output.Q_superheat              = Q_superheat
end

---------------------
-- PID CONTROLLERS --
---------------------
fwp_1_trb_flow_setpoint = 0
fwp_1_hp_flow_setpoint = 0
fwp_1_lp_flow_setpoint = 0

fwp_2_trb_flow_setpoint = 0
fwp_2_hp_flow_setpoint = 0
fwp_2_lp_flow_setpoint = 0


fwp_1_rpm_setpoint = 0
fwp_1_rpm = 0
fwp_1_rpm_old = 0
fwp_1_rpm_integral = 0

fwp_2_rpm_setpoint = 0
fwp_2_rpm = 0
fwp_2_rpm_old = 0
fwp_2_rpm_integral = 0


fwp_pump_1_lp_status = 0
fwp_pump_1_hp_status = 0

fwp_pump_2_lp_status = 0
fwp_pump_2_hp_status = 0


fwp_1_flow_setpoint = 0
fwp_1_mass_flow = 0
fwp_1_mass_flow_old = 0
fwp_1_flow_integral = 0

fwp_2_flow_setpoint = 0
fwp_2_mass_flow = 0
fwp_2_mass_flow_old = 0
fwp_2_flow_integral = 0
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

fwp_flow_gains = {
    Kp1 = 0.045,
    Ki1 = 0,
    Kd1 = 0,
    Kp2 = 0.045,
    Ki2 = 0,
    Kd2 = 0,
}

fwp_rpm_gains = {
    Kp1min = 0.0005,
    Kp1max = 0.002,
    Ki1 = 0,
    Kd1 = 0.001,
    Kp2min = 0.0005,
    Kp2max = 0.002,
    Ki2 = 0,
    Kd2 = 0.001,
}


function autoControlLoop()

    fwp_1_flow_setpoint = comm_manager.getInput("fwp/setpoints.txt", 1)
    fwp_2_flow_setpoint = comm_manager.getInput("fwp/setpoints.txt", 2)

    -- variably change gains based on pump load
    local gain_modifier1 = fwp_1_shaft_torque / 6000
    local gain_modifier2 = fwp_2_shaft_torque / 6000

    fwp_rpm_gains.Kp1 = fwp_rpm_gains.Kp1min + (fwp_rpm_gains.Kp1max - fwp_rpm_gains.Kp1min) * gain_modifier1
    fwp_rpm_gains.Kp2 = fwp_rpm_gains.Kp2min + (fwp_rpm_gains.Kp2max - fwp_rpm_gains.Kp2min) * gain_modifier2

    if fwp_pump_1 == "false" then
        fwp_1_flow_setpoint = 0
    end
    if fwp_pump_2 == "false" then
        fwp_2_flow_setpoint = 0
    end


    -- === RPM SETPOINT === --

    if fwp_1_flow_setpoint == 0 then
        fwp_1_rpm_setpoint = 0
    else
        fwp_1_rpm_setpoint_adjustment, fwp_1_flow_integral = pid(fwp_1_flow_setpoint, fwp_1_mass_flow, fwp_1_flow_integral, fwp_1_mass_flow_old, fwp_flow_gains.Kp1, fwp_flow_gains.Ki1, fwp_flow_gains.Kd1, 0)

        fwp_1_rpm_setpoint = math.max(0, math.min(5500, fwp_1_rpm_setpoint + fwp_1_rpm_setpoint_adjustment))

        if math.abs(fwp_1_rpm_setpoint - fwp_1_rpm) > 500 and math.abs(fwp_1_flow_setpoint - fwp_1_mass_flow) < 50 then -- this is really dumb but whatever
            fwp_1_rpm_setpoint = fwp_1_rpm                                                                              -- set RPM setpoint to current RPM if setpoint is out of range at low error 
        end                                                                                                             -- fixes RPM setpoint having to run back to the current RPM
    end

    if fwp_2_flow_setpoint == 0 then
        fwp_2_rpm_setpoint = 0
    else
        fwp_2_rpm_setpoint_adjustment, fwp_2_flow_integral = pid(fwp_2_flow_setpoint, fwp_2_mass_flow, fwp_2_flow_integral, fwp_2_mass_flow_old, fwp_flow_gains.Kp2, fwp_flow_gains.Ki2, fwp_flow_gains.Kd2, 0)

        fwp_2_rpm_setpoint = math.max(0, math.min(5500, fwp_2_rpm_setpoint + fwp_2_rpm_setpoint_adjustment))

        if math.abs(fwp_2_rpm_setpoint - fwp_2_rpm) > 500 and math.abs(fwp_1_flow_setpoint - fwp_1_mass_flow) < 50 then
            fwp_2_rpm_setpoint = fwp_2_rpm
        end
    end






    -- === FLOW (VALVE) SETPOINT === --

    -- LP and HP supply valve closing/opening
    if fwp_pump_1_lp == "true" then fwp_pump_1_lp_status = math.min(1, fwp_pump_1_lp_status + 0.01) else fwp_pump_1_lp_status = math.max(0, fwp_pump_1_lp_status - 0.01) end
    if fwp_pump_1_hp == "true" then fwp_pump_1_hp_status = math.min(1, fwp_pump_1_hp_status + 0.01) else fwp_pump_1_hp_status = math.max(0, fwp_pump_1_hp_status - 0.01) end
    if fwp_pump_2_lp == "true" then fwp_pump_2_lp_status = math.min(1, fwp_pump_2_lp_status + 0.01) else fwp_pump_2_lp_status = math.max(0, fwp_pump_2_lp_status - 0.01) end
    if fwp_pump_2_hp == "true" then fwp_pump_2_hp_status = math.min(1, fwp_pump_2_hp_status + 0.01) else fwp_pump_2_hp_status = math.max(0, fwp_pump_2_hp_status - 0.01) end

    if fwp_1_rpm_setpoint == 0 then 
        fwp_1_hp_flow_setpoint = 0 -- zero flow at zero rpm
        fwp_1_lp_flow_setpoint = 0
    else
        fwp_1_trb_flow_setpoint_adjustment, fwp_1_rpm_integral = pid(fwp_1_rpm_setpoint, fwp_1_rpm, fwp_1_rpm_integral, fwp_1_rpm_old, fwp_rpm_gains.Kp1, fwp_rpm_gains.Ki1, fwp_rpm_gains.Kd1, 0)

        fwp_1_trb_flow_setpoint = math.max(0, math.min(10, fwp_1_trb_flow_setpoint + fwp_1_trb_flow_setpoint_adjustment))

        fwp_1_lp_flow_setpoint = math.max(0, math.min(7, fwp_1_trb_flow_setpoint)) * fwp_pump_1_lp_status
        fwp_1_hp_flow_setpoint = math.max(0, math.min(3, fwp_1_trb_flow_setpoint-7)) * fwp_pump_1_hp_status
    end

    fwp_1_rpm_old = fwp_1_rpm



    
    if fwp_2_rpm_setpoint == 0 then 
        fwp_2_hp_flow_setpoint = 0 -- zero flow at zero rpm
        fwp_2_lp_flow_setpoint = 0
    else
        fwp_2_trb_flow_setpoint_adjustment, fwp_2_rpm_integral = pid(fwp_2_rpm_setpoint, fwp_2_rpm, fwp_2_rpm_integral, fwp_2_rpm_old, fwp_rpm_gains.Kp2, fwp_rpm_gains.Ki2, fwp_rpm_gains.Kd2, 0)

        fwp_2_trb_flow_setpoint = math.max(0, math.min(10, fwp_2_trb_flow_setpoint + fwp_2_trb_flow_setpoint_adjustment))

        fwp_2_lp_flow_setpoint = math.max(0, math.min(7, fwp_2_trb_flow_setpoint)) * fwp_pump_2_lp_status
        fwp_2_hp_flow_setpoint = math.max(0, math.min(3, fwp_2_trb_flow_setpoint-7)) * fwp_pump_2_hp_status
    end

    fwp_2_rpm_old = fwp_2_rpm
end

------------------------
-- PHYSICS SIMULATION --
------------------------
function simLoop()
    while true do

        preheaters.LP1.input.feedwater_temp_inflow = preheaters.LP2.output.condensing.feedwater_temp_out
        preheaters.LP1.input.feedwater_mass_flow = 600 -- math.min(600, (preheaters.LP1.input.feedwater_mass_flow + 10))
        preheaters.LP1.input.stagnation_pressure = LP_extraction_pressures[2] * 1000
        preheaters.LP1.input.stagnation_enthalpy = LP_extraction_enthalpies[2]

        preheaters.LP2.input.feedwater_temp_inflow = preheaters.LP3.output.condensing.feedwater_temp_out
        preheaters.LP2.input.feedwater_mass_flow = 600 -- math.min(600, (preheaters.LP1.input.feedwater_mass_flow + 10))
        preheaters.LP2.input.stagnation_pressure = LP_extraction_pressures[3] * 1000
        preheaters.LP2.input.stagnation_enthalpy = LP_extraction_enthalpies[3]

        preheaters.LP3.input.feedwater_temp_inflow = preheaters.LP4.output.condensing.feedwater_temp_out
        preheaters.LP3.input.feedwater_mass_flow = 600 -- math.min(600, (preheaters.LP1.input.feedwater_mass_flow + 10))
        preheaters.LP3.input.stagnation_pressure = LP_extraction_pressures[4] * 1000
        preheaters.LP3.input.stagnation_enthalpy = LP_extraction_enthalpies[4]

        preheaters.LP4.input.feedwater_temp_inflow = 30
        preheaters.LP4.input.feedwater_mass_flow = 600 -- math.min(600, (preheaters.LP1.input.feedwater_mass_flow + 10))
        preheaters.LP4.input.stagnation_pressure = LP_extraction_pressures[5] * 1000
        preheaters.LP4.input.stagnation_enthalpy = LP_extraction_enthalpies[5]


        autoControlLoop()

        if fwp_pump_1 == "false" then 
            fwp_1_hp_trb_steam_inflow = 0
            fwp_1_lp_trb_steam_inflow = 0
        else
            fwp_1_hp_trb_steam_inflow = math.max(0, fwp_1_hp_flow_setpoint) --comm_manager.getInput("fwp/hp_trb_steam_inflow.txt", 1)
            fwp_1_lp_trb_steam_inflow = math.max(0, fwp_1_lp_flow_setpoint) --comm_manager.getInput("fwp/lp_trb_steam_inflow.txt", 1)
        end

        if fwp_pump_2 == "false" then 
            fwp_2_hp_trb_steam_inflow = 0
            fwp_2_lp_trb_steam_inflow = 0
        else
            fwp_2_hp_trb_steam_inflow = math.max(0, fwp_2_hp_flow_setpoint) --comm_manager.getInput("fwp/hp_trb_steam_inflow.txt", 1)
            fwp_2_lp_trb_steam_inflow = math.max(0, fwp_2_lp_flow_setpoint) --comm_manager.getInput("fwp/lp_trb_steam_inflow.txt", 1)
        end

        -----------------------
        -- TURBINE SIM START --
        -----------------------
        local function fwpt(angular_velocity, shaft_torque, hp_trb_steam_inflow, lp_trb_steam_inflow)
            local hp_trb_inlet_pressure = msl_pressure -- inlet pressure, kpa
            local hp_trb_outlet_pressure = condenser_pressure / 1000
            
            -- HP FWP turbine sim
            local hp_trb_inlet_enthalpy = steam_properties.getVaporEnthalpy(hp_trb_inlet_pressure)
            local hp_trb_inlet_entropy = steam_properties.getSatVaporEntropy(hp_trb_inlet_pressure)
            local hp_trb_outlet_entropy = hp_trb_inlet_entropy --  the turbine is an isentropic process, so inlet and outlet entropy are equal
            
            -- isentropic outlet quality from entropy conservation
            local hp_trb_outlet_sf = steam_properties.getSatLiquidEntropy(math.max(1.1, hp_trb_outlet_pressure))
            local hp_trb_outlet_sfg = steam_properties.getSatVaporEntropy(math.max(1.1, hp_trb_outlet_pressure)) - hp_trb_outlet_sf
            local hp_trb_outlet_quality_isentropic = (hp_trb_inlet_entropy -  hp_trb_outlet_sf) / hp_trb_outlet_sfg
            
            -- isentropic outlet enthalpy from that quality
            local hp_trb_outlet_hf  = steam_properties.getSatLiquidEnthalpy(math.max(1.1, hp_trb_outlet_pressure))
            local hp_trb_outlet_hfg = steam_properties.getLatentHeat(math.max(1.1, hp_trb_outlet_pressure))
            local hp_trb_outlet_enthalpy_isentropic = hp_trb_outlet_hf + hp_trb_outlet_quality_isentropic * hp_trb_outlet_hfg
            
            local hp_trb_outlet_enthalpy_ideal = (hp_trb_inlet_enthalpy - isentropic_efficiency * (hp_trb_inlet_enthalpy - hp_trb_outlet_enthalpy_isentropic))
                        
            -- actual outlet enthalpy
            local hp_trb_outlet_enthalpy
            if tonumber(hp_trb_steam_inflow) > 0 then
                hp_trb_outlet_enthalpy = (hp_trb_inlet_enthalpy - isentropic_efficiency * (hp_trb_inlet_enthalpy - hp_trb_outlet_enthalpy_isentropic)) - (hp_trb_steam_inflow)
            else
                hp_trb_outlet_enthalpy = hp_trb_outlet_enthalpy_ideal
            end
            
            -- actual outlet quality
            local hp_trb_outlet_steam_quality = math.max(0, (hp_trb_outlet_enthalpy - hp_trb_outlet_hf) / hp_trb_outlet_hfg)
            local hp_deltah = hp_trb_inlet_enthalpy-hp_trb_outlet_enthalpy
            local hp_power = hp_deltah * hp_trb_steam_inflow

            -- LP TURBINE SIM

            local lp_trb_inlet_pressure = crossover_pipe_pressure -- inlet pressure, kpa
            local lp_trb_outlet_pressure = condenser_pressure / 1000
            
            -- LP FWP turbine sim
            local lp_trb_inlet_enthalpy = steam_properties.getVaporEnthalpy(lp_trb_inlet_pressure)
            local lp_trb_inlet_entropy = steam_properties.getSatVaporEntropy(lp_trb_inlet_pressure)
            local lp_trb_outlet_entropy = lp_trb_inlet_entropy --  the turbine is an isentropic process, so inlet and outlet entropy are equal
            
            -- isentropic outlet quality from entropy conservation
            local lp_trb_outlet_sf = steam_properties.getSatLiquidEntropy(math.max(1.1, lp_trb_outlet_pressure))
            local lp_trb_outlet_sfg = steam_properties.getSatVaporEntropy(math.max(1.1, lp_trb_outlet_pressure)) - lp_trb_outlet_sf
            local lp_trb_outlet_quality_isentropic = (lp_trb_inlet_entropy -  lp_trb_outlet_sf) / lp_trb_outlet_sfg
            
            -- isentropic outlet enthalpy from that quality
            local lp_trb_outlet_hf  = steam_properties.getSatLiquidEnthalpy(math.max(1.1, lp_trb_outlet_pressure))
            local lp_trb_outlet_hfg = steam_properties.getLatentHeat(math.max(1.1, lp_trb_outlet_pressure))
            local lp_trb_outlet_enthalpy_isentropic = lp_trb_outlet_hf + lp_trb_outlet_quality_isentropic * lp_trb_outlet_hfg
            
            local lp_trb_outlet_enthalpy_ideal = (lp_trb_inlet_enthalpy - isentropic_efficiency * (lp_trb_inlet_enthalpy - lp_trb_outlet_enthalpy_isentropic))
                        
            -- actual outlet enthalpy
            local lp_trb_outlet_enthalpy
            if tonumber(lp_trb_steam_inflow) > 0 then
                lp_trb_outlet_enthalpy = (lp_trb_inlet_enthalpy - isentropic_efficiency * (lp_trb_inlet_enthalpy - lp_trb_outlet_enthalpy_isentropic)) - (lp_trb_steam_inflow)
            else
                lp_trb_outlet_enthalpy = lp_trb_outlet_enthalpy_ideal
            end
            
            -- actual outlet quality
            local lp_trb_outlet_steam_quality = math.max(0, (lp_trb_outlet_enthalpy - lp_trb_outlet_hf) / lp_trb_outlet_hfg)
            local lp_deltah = lp_trb_inlet_enthalpy-lp_trb_outlet_enthalpy
            local lp_power = lp_deltah * lp_trb_steam_inflow

            local trb_power = lp_power + hp_power

            local inertia = 150 -- kg*m²
            local trb_torque = (trb_power*1000)/(math.max(50, angular_velocity))
            
            local friction_torque = angular_velocity^2 * 0.002 + 300

            local alpha = (trb_torque-friction_torque-shaft_torque)/inertia
            
            local angular_velocity = math.max(0, (angular_velocity + alpha * dT))
            if angular_velocity == nil then angular_velocity = 0 end

            local rpm = angular_velocity * 60 / (2 * math.pi)

            return rpm, angular_velocity, hp_power, lp_power
        end
        fwp_1_rpm, fwp_1_angular_velocity = fwpt(fwp_1_angular_velocity, fwp_1_shaft_torque, fwp_1_hp_trb_steam_inflow, fwp_1_lp_trb_steam_inflow)
        fwp_2_rpm, fwp_2_angular_velocity = fwpt(fwp_2_angular_velocity, fwp_2_shaft_torque, fwp_2_hp_trb_steam_inflow, fwp_2_lp_trb_steam_inflow)

        ---------------------
        -- TURBINE SIM END --
        ---------------------

        --------------------
        -- PUMP SIM START --
        --------------------



        -- FWP 1
        -- shutoff_head, flow_coefficient, rpm, rated_rpm, suction_P, discharge_T, discharge_P
        fwp_1_mass_flow_new, fwp_1_shaft_torque, fwp_1_eff, x = pumpFlow(500, 140, fwp_1_rpm, 5500, cbp_outlet_pressure*1000, 200, fwp_outlet_pressure*1000)

        local alpha = 0.1
        fwp_1_mass_flow = fwp_1_mass_flow + alpha * (fwp_1_mass_flow_new - fwp_1_mass_flow)



        -- FWP 2
        fwp_2_mass_flow_new, fwp_2_shaft_torque, fwp_2_eff, x = pumpFlow(500, 140, fwp_2_rpm, 5500, cbp_outlet_pressure*1000, 200, fwp_outlet_pressure*1000)

        local alpha = 0.1
        fwp_2_mass_flow = fwp_2_mass_flow + alpha * (fwp_2_mass_flow_new - fwp_2_mass_flow)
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
        local sparger_outflow = discharge_coeff * area * math.sqrt((2*(math.max(0,(fwp_outlet_pressure - msl_pressure)*1000)))/rho) -- rho from fwp sim /!\ replace msl pressure with rpv pressure

        local alpha = 0.07
        sparger_mass_outflow = sparger_mass_outflow + alpha * (sparger_outflow * rho - sparger_mass_outflow)

        local compliance = 2
        fwp_outlet_pressure = fwp_outlet_pressure + compliance * (fwp_1_mass_flow + fwp_2_mass_flow - sparger_mass_outflow) * dT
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




        -- CBP 1
        cbp_1_angular_velocity = (cbp_1_rpm * (2*math.pi))/60

        --motor specs, inertia, angular_velocity, external_torque, torque_old, line-line voltage, grid frequency
        if cbp_pump_1 == "true" then cbp_1_voltage = 6000 else cbp_1_voltage = 0 end
        cbp_1_rpm, cbp_1_current, cbp_1_motor_torque = inductionMotor(cbp_motor_specs, 150, cbp_1_angular_velocity, cbp_1_pump_torque, cbp_1_motor_torque, cbp_1_voltage, 50)

        -- shutoff_head, flow_coefficient, rpm, rated_rpm, suction_P, discharge_T, discharge_P
        cbp_1_mass_flow_new, cbp_1_pump_torque, cbp_1_efficiency = pumpFlow(400, 100, cbp_1_rpm, 3000, cp_outlet_pressure*1000, 30, cbp_outlet_pressure*1000)

        local alpha = 0.1
        cbp_1_mass_flow = cbp_1_mass_flow + alpha * (cbp_1_mass_flow_new - cbp_1_mass_flow)




        -- CBP 2
        cbp_2_angular_velocity = (cbp_2_rpm * (2*math.pi))/60

        --motor specs, inertia, angular_velocity, external_torque, torque_old, line-line voltage, grid frequency
        if cbp_pump_2 == "true" then cbp_2_voltage = 6000 else cbp_2_voltage = 0 end
        cbp_2_rpm, cbp_2_current, cbp_2_motor_torque = inductionMotor(cbp_motor_specs, 150, cbp_2_angular_velocity, cbp_2_pump_torque, cbp_2_motor_torque, cbp_2_voltage, 50)

        -- shutoff_head, flow_coefficient, rpm, rated_rpm, suction_P, discharge_T, discharge_P
        cbp_2_mass_flow_new, cbp_2_pump_torque, cbp_2_efficiency = pumpFlow(400, 100, cbp_2_rpm, 3000, cp_outlet_pressure*1000, 30, cbp_outlet_pressure*1000)

        local alpha = 0.1
        cbp_2_mass_flow = cbp_2_mass_flow + alpha * (cbp_2_mass_flow_new - cbp_2_mass_flow)




        -- DISCHARGE PRESSURE
        local compliance = 2
        cbp_outlet_pressure = math.max(0, (cbp_outlet_pressure + compliance * ((cbp_1_mass_flow + cbp_2_mass_flow) - (fwp_1_mass_flow + fwp_2_mass_flow)) * dT))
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




        -- CP 1
        cp_1_angular_velocity = (cp_1_rpm * (2*math.pi))/60

        --motor specs, inertia, angular_velocity, external_torque, torque_old, line-line voltage, grid frequency
        if cp_pump_1 == "true" then cp_1_voltage = 6000 else cp_1_voltage = 0 end
        cp_1_rpm, cp_1_current, cp_1_motor_torque = inductionMotor(cp_motor_specs, 150, cp_1_angular_velocity, cp_1_pump_torque, cp_1_motor_torque, cp_1_voltage, 50)

        -- shutoff_head, flow_coefficient, rpm, rated_rpm, suction_P, discharge_T, discharge_P
        cp_1_mass_flow_new, cp_1_pump_torque, cp_1_pump_eff = pumpFlow(270, 140, cp_1_rpm, 3000, 4*1000, 30, cp_outlet_pressure*1000)

        local alpha = 0.1
        cp_1_mass_flow = cp_1_mass_flow + alpha * (cp_1_mass_flow_new - cp_1_mass_flow)




        -- CP 2
        cp_2_angular_velocity = (cp_2_rpm * (2*math.pi))/60

        --motor specs, inertia, angular_velocity, external_torque, torque_old, line-line voltage, grid frequency
        if cp_pump_2 == "true" then cp_2_voltage = 6000 else cp_2_voltage = 0 end
        cp_2_rpm, cp_2_current, cp_2_motor_torque = inductionMotor(cp_motor_specs, 150, cp_2_angular_velocity, cp_2_pump_torque, cp_2_motor_torque, cp_2_voltage, 50)

        -- shutoff_head, flow_coefficient, rpm, rated_rpm, suction_P, discharge_T, discharge_P
        cp_2_mass_flow_new, cp_2_pump_torque, cp_2_pump_eff = pumpFlow(270, 140, cp_2_rpm, 3000, 4*1000, 30, cp_outlet_pressure*1000)

        local alpha = 0.1
        cp_2_mass_flow = cp_2_mass_flow + alpha * (cp_2_mass_flow_new - cp_2_mass_flow)




        -- DISCHARGE PRESSURE UPDATE
        local compliance = 2
        cp_outlet_pressure = math.max(0, (cp_outlet_pressure + compliance * ((cp_1_mass_flow+cp_2_mass_flow) - (cbp_1_mass_flow + cbp_2_mass_flow)) * dT))
        ----------------
        -- CP SIM END --
        ----------------



        heater(preheaters.LP1, preheater_geometry.LP1)
        heater(preheaters.LP2, preheater_geometry.LP2)
        heater(preheaters.LP3, preheater_geometry.LP3)
        heater(preheaters.LP4, preheater_geometry.LP4)

        if data == 1 then
            print()
            print()
            --print()
            print("Flow: "..fwp_1_mass_flow)
            print("Shaft Torque: "..fwp_1_shaft_torque)
            print("FWP Outlet P: "..fwp_outlet_pressure)
            print("RPV Pressure: "..msl_pressure)
            print("Sparger flow: "..sparger_mass_outflow)
            print(" == CBP ==")
            --print("Flow: "..cbp_1_mass_flow)
            --print("Torque: "..cbp_1_pump_torque)
            --print("CBP Motor RPM: "..cbp_1_rpm)
            --print("CBP Motor current: "..cbp_1_current)
            print("CBP Outlet: "..cbp_outlet_pressure)
            print(" == CP ==")
            --print("Flow: "..cp_1_mass_flow)
            --print("RPM: "..cp_1_rpm)
            --print("CBP Motor current: "..cp_1_current)
            --print("Torque: "..cp_1_pump_torque)
            print("CP Outlet: "..cp_outlet_pressure)
            print("====")
            print("FWP1 Error: "..fwp_1_rpm_setpoint.." -- "..fwp_1_rpm)
            print("FWP2 Error: "..fwp_2_rpm_setpoint.." -- "..fwp_2_rpm)
            print("Kp1: "..fwp_rpm_gains.Kp1)
            print("Kp2: "..fwp_rpm_gains.Kp2)
            print()
            print()
            print()
            print("=== PREHEATER SIM ===")
            --print("feedwater_temp_inflow: " .. preheaters.LP1.output.condensing.feedwater_temp_in)
            --print("feedwater_temp_outflow: " .. preheaters.LP1.output.condensing.feedwater_temp_out)
            --print("feedwater mass flow: " .. preheaters.LP1.input.feedwater_mass_flow)
            print("shell_pressure: " .. preheaters.LP1.output.shell_pressure)
            print("shell_satP: " .. preheaters.LP1.output.shell_satP)
            print("tube_ID_temp: " .. preheaters.LP1.output.condensing.tube_ID_temp)
            print("tube_OD_temp: " .. preheaters.LP1.output.condensing.tube_OD_temp)
            print("SatT: "..steam_properties.antoineT(preheaters.LP1.output.shell_satP / 1000))
            --print("tube_temp: " .. preheaters.LP1.output.tube_temp)
            print("shell_steam_mass: " .. preheaters.LP1.output.shell_steam_mass)
            print("steam_condensation_rate: " .. preheaters.LP1.output.condensing.steam_condensation_rate)
            --print("subcooler_water_mass: " .. preheaters.LP1.output.subcooler.water_mass)
            --print("feedwater flow velocifty: " .. preheaters.LP1.output.feedwater_flow_velocity .. " m/s")
            print("heat transfer rate stm: " .. preheaters.LP1.output.condensing.Q_steam / 1000000)
            print("heat transfer rate wtr: " .. preheaters.LP1.output.condensing.Q_water / 1000000)
            --print("subcooler fill: " .. preheaters.LP1.output.subcooler_fill*100)
            print(" === SUBCOOLER === ")
            print("feed in: "..preheaters.LP1.output.subcooler.feedwater_temp_in)
            print("feed out: "..preheaters.LP1.output.condensing.feedwater_temp_out)
            --print("Q Tube: "..preheaters.LP1.output.subcooler.Q_tube / 1000000)
            --print("Q Shell: "..preheaters.LP1.output.subcooler.Q_shell / 1000000)
            print("Sat temp: " .. preheaters.LP1.output.condensing.satT)
            print("Shell temp: "..preheaters.LP1.output.subcooler.shell_water_temp)
            print("===")
            print("Steam inflow: "..preheaters.LP1.input.steam_inflow_rate)
            print("Drain outflow: "..preheaters.LP1.input.drain_flow_rate)
            print("Total Q: " .. (preheaters.LP1.output.subcooler.Q_tube + preheaters.LP1.output.condensing.Q_water)/ 1000000)
            print("stagn pressure 1: "..preheaters.LP1.input.stagnation_pressure)
            print("quality 1: "..preheaters.LP1.output.steam_inflow_quality)
            print("quality 2: "..preheaters.LP2.output.steam_inflow_quality)
            print("quality 3: "..preheaters.LP3.output.steam_inflow_quality)
            print("quality 4: "..preheaters.LP4.output.steam_inflow_quality)
            print("extraction quality 1: "..LP_extraction_qualities[2])
            print("extraction quality 2: "..LP_extraction_qualities[3])
            print("extraction quality 3: "..LP_extraction_qualities[4])
            print("extraction quality 4: "..LP_extraction_qualities[5])
            --print("stagn pressure 2: "..preheaters.LP2.input.stagnation_pressure)
            --print("stagn pressure 3: "..preheaters.LP3.input.stagnation_pressure)
            --print("stagn pressure 4: "..preheaters.LP4.input.stagnation_pressure)
            --print("shell_pressure 1: " .. preheaters.LP1.output.shell_pressure)
            --print("shell_pressure 2: " .. preheaters.LP2.output.shell_pressure)
            --print("shell_pressure 3: " .. preheaters.LP3.output.shell_pressure)
            --print("shell_pressure 4: " .. preheaters.LP4.output.shell_pressure)
            --print("feed out: "..preheaters.LP1.output.condensing.feedwater_temp_out)
            --print("feed out: "..preheaters.LP2.output.condensing.feedwater_temp_out)
            --print("feed out: "..preheaters.LP3.output.condensing.feedwater_temp_out)
            --print("feed out: "..preheaters.LP4.output.condensing.feedwater_temp_out)
        end

        sendValues()
        sleep(dT)

    end
end


while true do
    parallel.waitForAny(simLoop, readUpdates)
end
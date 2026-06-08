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
fwp_shaft_power = 0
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
cbp_pump_torque = 0
Te = 0
slip = 1

cp_angular_velocity = 300
cp_pump_torque = 0
cp_pump_1 = "true"

-- SEND OUTPUT VALUES TO COMM SERVER
local CHANNEL = 10

local function sendValues()
    local fields = {
        { "fwp_1_flow", fwp_mass_flow },
        { "fwp_1_rpm", rpm },
        { "cbp_1_rpm", cbp_rpm },
        { "cbp_1_discharge", cbp_outlet_pressure },
        { "cbp_1_flow", cbp_mass_flow },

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
            cbp_pump_1 = state.input_cbp_pump_1
            fwp_pump_1 = state.input_fwp_pump_1
            fwp_pump_2 = state.input_fwp_pump_2
        end
    end
end


function simLoop()
    while true do
        --autoControlLoop()

        if fwp_pump_1 == "false" then 
            hp_trb_steam_inflow = 0
            lp_trb_steam_inflow = 0
        else
            hp_trb_steam_inflow = comm_manager.getInput("fwp/hp_trb_steam_inflow.txt", 1)
            lp_trb_steam_inflow = comm_manager.getInput("fwp/lp_trb_steam_inflow.txt", 1)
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

        trb_power = lp_power + hp_power - (fwp_shaft_power)

        inertia = 50 -- kg*m²
        trb_torque = (trb_power*1000)/(math.max(50, angular_velocity))
        
        friction_torque = angular_velocity^2 * 0.002 + 300

        alpha = (trb_torque-friction_torque)/inertia
        
        angular_velocity = math.max(0, (angular_velocity + alpha * dT))
        if angular_velocity == nil then angular_velocity = 0 end
            
        rpm = angular_velocity * 60 / (2 * math.pi)
        ---------------------
        -- TURBINE SIM END --
        ---------------------

        --------------------
        -- PUMP SIM START --
        --------------------
        function feedwaterPump()
            local n = rpm/5500
            local A = math.pi*0.3^2 -- pipe area
            local suction_P = cbp_outlet_pressure*1000 --Pa
            local discharge_T = 200 -- °C
            local discharge_P = fwp_outlet_pressure*1000 --Pa
            local rho = steam_properties.getWaterProperties(discharge_T, "density")
            local height = 4 --m
            local g = 9.81 --m/s/s
            local K = 18 
            local K_dimensional = K / (2 * g * A^2)

            local H_static = height + (discharge_P - suction_P) / (rho * g)

            local pump_flow = math.sqrt(math.max(0.0001, (500 * n^2 - H_static)) / (K_dimensional + 140)) -- m³/s
            if pump_flow*rho < 1 then pump_flow = 0 end
            local H_pump = (500*n^2)-(100*pump_flow^2)

            local H_sys = K_dimensional*pump_flow^2 + H_static
            local pump_mass_flow = pump_flow * rho -- kg/s
            local pump_hydr_power = rho * g * pump_flow * H_pump 

            local efficiency_max = 0.85
            local flow_BEP = 650
            local k = 0.8
            local efficiency = math.max(0.1, efficiency_max * (1-k*((pump_mass_flow - flow_BEP)/flow_BEP)^2))

            local rated_rpm = 3000
            local rpm_coeff = 1000*(rpm/rated_rpm)
            local base_power = (0.02*rpm_coeff) + (0.0005*rpm_coeff^2)

            local pump_power = math.max(base_power, (pump_hydr_power/1000 / efficiency)) -- kW
            return pump_mass_flow, pump_power
        end
        fwp_mass_flow, fwp_shaft_power = feedwaterPump()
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

        local compliance = 1
        fwp_outlet_pressure = fwp_outlet_pressure + compliance * (fwp_mass_flow - sparger_mass_outflow) * dT
        ------------------------
        -- FWP PIPING SIM END --
        ------------------------



        -------------------
        -- CBP SIM START --
        -------------------
        function cbp()
        -- vibe coded section start --

        -- motor / grid constants (6kV, 50Hz, 2-pole)
        if cbp_pump_1 == "true" then V_ll = 6000 else V_ll = 0 end
        local f = 50
        local poles = 2

        local V_ph = V_ll / math.sqrt(3)
        local omega_sync = 2 * math.pi * f  -- 3000 rpm synchronous speed

        -- equivalent circuit parameters (referred)
        local R1 = 0.16
        local X1 = 1.1
        local Xm = 20

        --local R2 = 0.12
        local X2 = 0.9

        local R2_run  = 0.12   -- near-synchronous, low slip
        local R2_start = 0.4  -- standstill, skin effect

        local function effective_R2(slip)
            -- linear blend between deep-bar and running values
            local t = math.min(1, slip / 0.2)
            return R2_run + t * (R2_start - R2_run)
        end

        local R2 = effective_R2(slip)

        -- mechanical system
        local cbp_inertia = 150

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


        function pumpMotor()
            local Te_raw = torque_elec(cbp_angular_velocity)

            local alpha = 0.05
            Te = math.min(Te_raw, (Te + alpha * (Te_raw - Te))) -- smoothed torque

            local cbp_friction_torque = cbp_angular_velocity^2 * 0.002 + 300
            local angular_accel = (Te - cbp_pump_torque - cbp_friction_torque) / cbp_inertia
            cbp_current = motor_current(cbp_angular_velocity)
            return math.max(0, (cbp_angular_velocity + angular_accel * dT))
        end

        local alpha = 1
        if cbp_angular_velocity > 300 then
            alpha = 0.1
        end
        cbp_angular_velocity = cbp_angular_velocity + alpha * (math.min(omega_sync, (pumpMotor())) - cbp_angular_velocity)
        cbp_rpm = cbp_angular_velocity * (60/(2*math.pi))

        function boosterPump()
            local n = cbp_rpm/3000 -- rated: 3000
            local A = math.pi*0.3^2 -- pipe area
            local suction_P = cp_outlet_pressure*1000 --Pa, from condensate pumps
            local discharge_T = 30 -- °C
            local discharge_P = cbp_outlet_pressure*1000 --Pa, to feedwater pumps
            local rho = steam_properties.getWaterProperties(discharge_T, "density")
            local height = 4 --m
            local g = 9.81 --m/s/s
            local K = 18 
            local K_dimensional = K / (2 * g * A^2)

            local H_static = height + (discharge_P - suction_P) / (rho * g)

            local cbp_flow = math.sqrt(math.max(0.0001, (400 * n^2 - H_static)) / (K_dimensional + 140)) -- m³/s
            if cbp_flow*rho < 1 then cbp_flow = 0 end
            local H_pump = (400*n^2)-(100*cbp_flow^2)

            local H_sys = K_dimensional*cbp_flow^2 + H_static
            cbp_mass_flow = cbp_flow * rho -- kg/s
            local pump_hydr_power = rho * g * cbp_flow * H_pump 

            local efficiency_max = 0.85
            local flow_BEP = 650
            local k = 0.8
            local efficiency = math.max(0.1, efficiency_max * (1-k*((cbp_mass_flow - flow_BEP)/flow_BEP)^2))

            local rated_rpm = 3000
            local rpm_coeff = 1000*(cbp_rpm/rated_rpm)
            local base_power = (0.02*rpm_coeff) + (0.0005*rpm_coeff^2)

            local pump_power = math.max(base_power, (pump_hydr_power/1000 / efficiency)) -- kW
            cbp_pump_torque = (pump_power*1000)/(math.max(50, cbp_angular_velocity))
        end
        boosterPump()

        local compliance = 1
        cbp_outlet_pressure = cbp_outlet_pressure + compliance * (cbp_mass_flow - fwp_mass_flow) * dT
        end
        -----------------
        -- CBP SIM END --
        -----------------



        ------------------
        -- CP SIM START --
        ------------------
        function cp()
        -- vibe coded section start --

        -- motor / grid constants (6kV, 50Hz, 2-pole)
        if cp_pump_1 == "true" then V_ll = 6000 else V_ll = 0 end
        local f = 50
        local poles = 2

        local V_ph = V_ll / math.sqrt(3)
        local omega_sync = 2 * math.pi * f  -- 3000 rpm synchronous speed

        -- equivalent circuit parameters (referred)
        local R1 = 0.16
        local X1 = 1.1
        local Xm = 20

        --local R2 = 0.12
        local X2 = 0.9

        local R2_run  = 0.12   -- near-synchronous, low slip
        local R2_start = 0.4  -- standstill, skin effect

        local function effective_R2CP(slip)
            -- linear blend between deep-bar and running values
            local t = math.min(1, slip / 0.2)
            return R2_run + t * (R2_start - R2_run)
        end

        local R2 = effective_R2CP(slip)

        -- mechanical system
        local cp_inertia = 150

        local function theveninCP()
            local denom = (R1^2 + (X1 + Xm)^2)

            local Vth = V_ph * (Xm / math.sqrt(denom))
            local Rth = R1 * (Xm^2 / denom)
            local Xth = Xm * (X1*(X1 + Xm) + R1^2) / denom

            return Vth, Rth, Xth
        end

        local Vth, Rth, Xth = theveninCP()

        local function torque_elecCP(omega_r)
            local slip = (omega_sync - omega_r) / omega_sync
            if slip < 1e-10 then slip = 1e-10 end

            local R2s = R2 / slip

            local denom = (Rth + R2s)^2 + (Xth + X2)^2

            local Te = (3 * Vth^2 * R2s) / (omega_sync * denom)

            return Te
        end

        local function motor_currentCP(omega_r)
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


        function pumpMotorCP()
            local Te_raw = torque_elecCP(cp_angular_velocity)

            local alpha = 0.05
            Te = math.min(Te_raw, (Te + alpha * (Te_raw - Te))) -- smoothed torque

            local cp_friction_torque = cp_angular_velocity^2 * 0.002 + 300
            local angular_accel = (Te - cp_pump_torque - cp_friction_torque) / cp_inertia
            cp_current = motor_currentCP(cp_angular_velocity)
            return math.max(0, (cp_angular_velocity + angular_accel * dT))
        end

        local alpha = 1
        if cp_angular_velocity > 300 then
            alpha = 0.1
        end
        cp_angular_velocity = cp_angular_velocity + alpha * (math.min(omega_sync, (pumpMotorCP())) - cp_angular_velocity)
        cp_rpm = cp_angular_velocity * (60/(2*math.pi))

        function condensatePump()
            n = cp_rpm/3000 -- rated: 3000
            A = math.pi*0.3^2 -- pipe area
            suction_P = 4*1000 --Pa, from condenser hotwell
            discharge_T = 30 -- °C
            discharge_P = cp_outlet_pressure*1000 --Pa, to feedwater pumps
            rho = steam_properties.getWaterProperties(discharge_T, "density")
            height = 4 --m
            g = 9.81 --m/s/s
            K = 18 
            K_dimensional = K / (2 * g * A^2)

            H_static = height + (discharge_P - suction_P) / (rho * g)

            cp_flow = math.sqrt(math.max(0.0001, (280 * n^2 - H_static)) / (K_dimensional + 140)) -- m³/s
            if cp_flow*rho < 1 then cp_flow = 0 end
            H_pump = (280*n^2)-(100*cp_flow^2)

            H_sys = K_dimensional*cp_flow^2 + H_static
            cp_mass_flow = cp_flow * rho -- kg/s
            pump_hydr_power = rho * g * cp_flow * H_pump 

            efficiency_max = 0.85
            flow_BEP = 650
            k = 0.8
            efficiency = math.max(0.1, efficiency_max * (1-k*((cp_mass_flow - flow_BEP)/flow_BEP)^2))

            rated_rpm = 3000
            rpm_coeff = 1000*(cp_rpm/rated_rpm)
            base_power = (0.02*rpm_coeff) + (0.0005*rpm_coeff^2)

            pump_power = math.max(base_power, (pump_hydr_power/1000 / efficiency)) -- kW
            cp_pump_torque = (pump_power*1000)/(math.max(50, cp_angular_velocity))
        end
        condensatePump()

        local compliance = 1
        cp_outlet_pressure = cp_outlet_pressure + compliance * (cp_mass_flow - cbp_mass_flow) * dT
        end
        ----------------
        -- CP SIM END --
        ----------------
        cbp()
        cp()

        function pumpFlow(shutoff_head, flow_coefficient, rpm, rated_rpm, suction_P, discharge_T, discharge_P)
            local n = rpm/rated_rpm
            local A = math.pi*0.3^2 -- pipe area, could be made variable
            local rho = steam_properties.getWaterProperties(discharge_T, "density")
            local height = 4 --m, could be made variable
            local g = 9.81 --m/s/s
            local K = 18 -- could be made variable
            local K_dimensional = K / (2 * g * A^2)

            local H_static = height + (discharge_P - suction_P) / (rho * g)

            local pump_flow = math.sqrt(math.max(0.0001, (shutoff_head * n^2 - H_static)) / (K_dimensional + flow_coefficient)) -- m³/s
            if pump_flow*rho < 1 then pump_flow = 0 end
            local H_pump = (shutoff_head*n^2)-(flow_coefficient*pump_flow^2)

            local H_sys = K_dimensional*pump_flow^2 + H_static
            local pump_mass_flow = pump_flow * rho -- kg/s
            local pump_hydr_power = rho * g * pump_flow * H_pump

            local efficiency_max = 0.85 -- could be made variable
            local flow_BEP = 650 * n -- could be made variable
            local k = 0.8 -- efficiency coefficient, could be made variable
            local efficiency = math.max(0.1, efficiency_max * (1-k*((pump_mass_flow - flow_BEP)/flow_BEP)^2))

            local rpm_coeff = 1000*(rpm/rated_rpm)
            local base_power = (0.02*rpm_coeff) + (0.0005*rpm_coeff^2)

            local pump_power = math.max(base_power, (pump_hydr_power/1000 / efficiency)) -- kW
            local pump_torque = (pump_power*1000)/(math.max(50, pump_angular_velocity))
            return pump_mass_flow, pump_torque
        end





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
            print()
            print("Flow: "..fwp_mass_flow)
            print("Shaft Power: "..fwp_shaft_power)
            print()
            print("FWP Outlet P: "..fwp_outlet_pressure)
            print("RPV Pressure: "..msl_pressure)
            print("Sparger flow: "..sparger_mass_outflow)
            print()
            print(" == CBP ==")
            print()
            print("Static head: "..H_static)
            print("Flow: "..cbp_mass_flow)
            print("Hydraulic Power: "..pump_hydr_power / 1000)
            print("Shaft Power: "..pump_power)
            print("RPM Coeff: "..base_power)
            print("Torque: "..cbp_pump_torque)
            print()
            print("CBP Motor RPM: "..cbp_rpm)
            print("CBP Motor current: "..cbp_current)
            print(Te)
            print("CBP Outlet: "..cbp_outlet_pressure)
            print()
            print(" == CP ==")
            print()
            print("Flow: "..cp_mass_flow)
            print("RPM: "..cp_rpm)
            print("CBP Motor current: "..cp_current)
            print("Torque: "..cp_pump_torque)
            print("CP Outlet: "..cp_outlet_pressure)
        end

        sendValues()
        sleep(dT)
    end
end


while true do
    parallel.waitForAny(simLoop, readUpdates)
end
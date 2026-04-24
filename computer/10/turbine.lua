arguments = { ... }
os.loadAPI("comm_manager.lua")
os.loadAPI("steam_properties.lua")

local modem = peripheral.find("modem") or error("No modem attached", 0)
modem.open(2)

dT = tonumber(arguments[1])
data = tonumber(arguments[2])

--constants
condenser_volume = 628.6 -- m³ => 24*7*7 = 1176m³ total volume, minus tube volume = 547.4m³
crossover_pipe_volume = 100 -- m³
steam_line_volume = 200 -- m³

isentropic_efficiency = 0.92
steam_R = 461.5 -- J/(kg*K)

--read initial variables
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
condenser_pressure = 4000
manual_trip = "false"
synchronized = "true"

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
            manual_trip = state.input_trip 
            synchronized = state.input_synchronized 
            condenser_steam_mass = state.condenser_steam_mass or condenser_steam_mass
            condenser_ncg_mass = state.condenser_ncg_mass or condenser_ncg_mass
            condenser_pressure = state.condenser_pressure or condenser_pressure
        end
    end
end

function simLoop()
    while true do        
        if manual_trip == "true" then 
            trb_steam_inflow = 0 
        else
        
        --trb_steam_inflow = comm_manager.getOutput("trb/steam_inflow.txt", 1)
        trb_steam_inflow = 86
        end
        bypass_flow_setpoint = 0

        -- MSIV & MSL stuff
        msl_steam_mass = msl_steam_mass + (msiv_flow - trb_steam_inflow - bypass_flow_setpoint) * dT
        local sat_T = steam_properties.antoineT(msl_pressure) + 273.15
        msl_pressure = ((msl_steam_mass * steam_R * sat_T) / steam_line_volume) /1000 -- convert to kpa
        
        comm_manager.sendOutput("trb/msl_steam_mass.txt", 1, msl_steam_mass)
        comm_manager.sendOutput("trb/msl_pressure.txt", 1, msl_pressure)
        
        
        
        hp_trb_inlet_pressure = 7100 -- inlet pressure, kpa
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
        
        comm_manager.sendOutput("trb/hp_casing_temp.txt", 1, hp_casing_temp)
        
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
        
        
        crossover_pipe_mass = math.max(1, (crossover_pipe_mass + (crossover_pipe_inflow - crossover_pipe_outflow) * dT))
        
        comm_manager.sendOutput("trb/crossover_pipe.txt", 2, crossover_pipe_pressure)
        comm_manager.sendOutput("trb/crossover_pipe.txt", 1, crossover_pipe_mass)
        
        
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
            print(synchronized)
            print(condenser_pressure)
        end



        sendValues()


        sleep(dT)
    end
end

while true do
    parallel.waitForAny(simLoop, readUpdates)
end



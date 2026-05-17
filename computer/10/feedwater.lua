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
hp_trb_steam_inflow = 10
lp_trb_steam_inflow = 10
isentropic_efficiency = 0.92
steam_R = 461.5 -- J/(kg*K)

-- SEND OUTPUT VALUES TO COMM SERVER
local CHANNEL = 10

local function sendValues()
    local fields = {
        { "feedwater_flow", 1 },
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
        end
    end
end


function simLoop()
    while true do
        --autoControlLoop()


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


        if data == 1 then
            print("Power from HP: "..hp_power)
            print("casing heating from HP: "..Q1)
            print("Power from LP: "..lp_power)
            print("casing heating from LP: "..Q2)
            print("casing temp: "..casing_temp)
            print()
            print("deltaH LP: "..lp_deltah)
            print("deltaH HP: "..hp_deltah)
            print()
            print("crossover: "..crossover_pipe_pressure)
            print("condenser: "..condenser_pressure/1000)
            print("MSL: "..msl_pressure)
        end

        sendValues()
        sleep(dT)
    end
end


while true do
    parallel.waitForAny(simLoop, readUpdates)
end
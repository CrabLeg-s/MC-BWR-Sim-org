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
            --feedwater_sparger_inflow = state.feedwater_sparger_flow

        end
    end
end


core_water_mass = 0
core_top_water_mass = 0
annulus_water_mass = 0
core_bottom_water_mass = 0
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





        



        if data == 1 then
            print(power)
            print("FEED FLOW: "..feedwater_sparger_inflow)
            print(annulus_volume.." "..annulus_water_mass_capacity.." "..annulus_water_density)
            print(core_bottom_volume.." "..core_bottom_water_mass_capacity)
            print(core_volume.." "..core_top_water_mass_capacity)
            print("Annulus %: "..annulus_fill.."   Overflow: "..annulus_overflow)
            print("Bottom %: "..core_bottom_fill)
            print("Top %: "..core_top_fill)
            print("Core %: "..core_fill)
        end



        sendValues()

        sleep(dT)

    end
end


while true do
    parallel.waitForAny(simLoop, readUpdates)
end



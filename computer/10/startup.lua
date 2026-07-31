-- MAIN SIMULATION LOOP

trbdata = 1
cnddata = 0
fwpdata = 0
rctdata = 0

os.loadAPI("comm_manager.lua")
os.loadAPI("steam_properties.lua")

local modem = peripheral.find("modem") or error("No modem attached", 0)
modem.open(10)

dT = 0.08
time = 0

speed_setpoint = 0
turbine_flow_setpoint = 0
pressure_setpoint = 0
bypass_flow_setpoint = 0

turbine_rpm = comm_manager.getOutput("trb/rpm.txt", 1)
turbine_rpm_old = comm_manager.getOutput("trb/rpm.txt", 1)
turbine_rpm_integral = 0

msl_pressure = comm_manager.getOutput("trb/msl_pressure.txt", 1)
msl_pressure_old = comm_manager.getOutput("trb/msl_pressure.txt", 1)
bypass_setpoint_integral = 0


turbine_rpm_feedforward_table = { -- RPM, base flow
    {0, 0},
    {100, 0.301},
    {200, 0.74},
    {300, 1.32},
    {400, 2.07},
    {500, 2.99},
    {600, 4.2},
    {700, 5.6325},
    {800, 7.065},
    {900, 8.4975},
    {1000, 9.93},
    {1100, 12.176},
    {1200, 14.422},
    {1300, 16.668},
    {1400, 18.914},
    {1500, 21.16},
    {1600, 24.398},
    {1700, 27.636},
    {1800, 30.874},
    {1900, 34.112},
    {2000, 37.35},
    {2100, 41.48},
    {2200, 45.61},
    {2300, 49.74},
    {2400, 53.87},
    {2500, 58},
    {2600, 63.282},
    {2700, 68.564},
    {2800, 73.846},
    {2900, 79.128},
    {3000, 84.41},
    {3100, 89.692},
    {3200, 94.974},
    {3300, 100.256},
    {3400, 105.538},
    {3500, 110.82},
    {3600, 116.102},
    {3700, 121.384},
    {3800, 126.666},
    {3900, 131.948},
    {4000, 137.23}
}

function linearInterpolation(value, table)
    if value <= table[1][1] then
        return table[1][2]
    elseif value >= table[#table][1] then
        return table[#table][2]
    end
    
    for i = 1, #table - 1 do
        local value0, output0 = table[i][1], table[i][2]
        local value1, output1 = table[i+1][1], table[i+1][2]

        if value >= value0 and value <= value1 then
            local output = output0 + (output1 - output0) * (value - value0) / (value1 - value0)
            return output
        end
    end
end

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
    -- speed setpoint load
    turbine_rpm_old = turbine_rpm
    turbine_rpm = comm_manager.getOutput("trb/rpm.txt", 1)
    turbine_trip = comm_manager.getInput("trb/trip.txt", 1)
    synchronized = comm_manager.getInput("trb/sync.txt", 1)

    speed_setpoint_raw = tonumber(comm_manager.getInput("trb/setpoints.txt", 1))
    if speed_setpoint == nil then speed_setpoint = speed_setpoint_raw end

    local ramp_rate_raw = tonumber(comm_manager.getInput("trb/setpoints.txt", 5))
    if ramp_rate_raw == 1 then ramp_rate = 0.25 end
    if ramp_rate_raw == 2 then ramp_rate = 0.5 end
    if ramp_rate_raw == 3 then ramp_rate = 1 end

    speed_setpointP = comm_manager.getInput("trb/setpoints.txt", 2)
    speed_setpointI = comm_manager.getInput("trb/setpoints.txt", 3)
    speed_setpointD = comm_manager.getInput("trb/setpoints.txt", 4)
    
    turbine_rpm_feedforward = linearInterpolation(speed_setpoint, turbine_rpm_feedforward_table)

    local setpoint_error = speed_setpoint_raw - speed_setpoint
    local step = math.max(ramp_rate, math.min(ramp_rate, setpoint_error))
    speed_setpoint = speed_setpoint + step
    if setpoint_error < 11 then
        speed_setpoint = speed_setpoint_raw
    end

    if turbine_trip == "true" then
        speed_setpoint = 0
    end
    if synchronized == "true" then
        speed_setpoint = 3000
    end

    if speed_setpoint == 0 then flow_setpoint_raw = 0
    else
        flow_setpoint_raw, turbine_rpm_integral = pid(speed_setpoint, turbine_rpm, turbine_rpm_integral, turbine_rpm_old, speed_setpointP, speed_setpointI, speed_setpointD, turbine_rpm_feedforward)
    end

    alpha = 0.2
    turbine_flow_setpoint = turbine_flow_setpoint + alpha * (flow_setpoint_raw - turbine_flow_setpoint)



    -- pressure setpoint load
    msl_pressure_old = msl_pressure
    msl_pressure = comm_manager.getOutput("trb/msl_pressure.txt", 1)

    pressure_setpoint = tonumber(comm_manager.getInput("trb/setpoints.txt", 7))

    pressure_setpointP = comm_manager.getInput("trb/setpoints.txt", 8)
    pressure_setpointI = comm_manager.getInput("trb/setpoints.txt", 9)
    pressure_setpointD = comm_manager.getInput("trb/setpoints.txt", 10)

    bypass_flow_setpoint, bypass_setpoint_integral = pid(pressure_setpoint, msl_pressure, bypass_setpoint_integral, msl_pressure_old, pressure_setpointP, pressure_setpointI, pressure_setpointD)
end

function mainLoop()
    while true do
        time = time + dT
        sleep(dT)
    end
end

function trbSimLoop()
    while true do
        shell.run("turbine.lua", tostring(dT), trbdata)
        sleep(1)
    end
end

function cndSimLoop()
    while true do
        shell.run("condenser.lua", tostring(dT), cnddata)
        sleep(1)
    end
end

function fwpSimLoop()
    while true do
        shell.run("feedwater.lua", tostring(dT), fwpdata)
        sleep(1)
    end
end

function rctSimLoop()
    while true do
        shell.run("reactor.lua", tostring(dT), rctdata)
        sleep(1)
    end
end

while true do
    parallel.waitForAny(mainLoop,  cndSimLoop, trbSimLoop, fwpSimLoop, rctSimLoop)
end
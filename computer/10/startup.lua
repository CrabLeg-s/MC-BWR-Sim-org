-- MAIN SIMULATION LOOP

trbdata = 0
cnddata = 0
fwpdata = 0
rctdata = 1
neutronsdata = 1

os.loadAPI("comm_manager.lua")
os.loadAPI("steam_properties.lua")

local modem = peripheral.find("modem") or error("No modem attached", 0)
modem.open(10)

dT = 0.08
time = 1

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
        shell.run("reactor_thermal.lua", tostring(dT), rctdata)
        sleep(1)
    end
end

function rctNeutronsSimLoop()
    while true do
        shell.run("reactor_neutrons.lua", tostring(dT), neutronsdata)
        sleep(1)
    end
end

required_discharge = 600000 -- Pa

function experimental()
    while true do
        required_discharge = required_discharge - 100

        local function calculateDischarge(vp)
            local const = {
                rho = 750;
                Kp = 0.05; -- primary flow loss or something
                Ks = 0.10; -- secondary flow loss or something
                Km = 0.15; -- mixing flow loss or something
                Kd = 0.20; -- diffuser loss coeff
                Pp0 = 400000; -- Pa; primary flow stagnation overpressure
                Ps0 = 0; --Pa; suction flow stagnation - baseline 0
                -- all pressures are relative to Ps0
            }

            -- areas
            const.AdAt = 4.0; -- diffuser area / throat area
            const.At = math.pi * 0.30^2 / 4;  --0.3m throat diameter
            const.Ap = 0.20 * const.At; -- "0.2" => primary nozzle area / throat area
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

        local function bisection(targetPd)

            local lo = 1
            local hi = 10000

            local result
            local iterations = 0

            for i = 1, 60 do
                iterations = iterations + 1
                local vp = (lo + hi) / 2
                result = calculateDischarge(vp)

                if result.Pd > targetPd then
                    lo = vp
                else
                    hi = vp
                end

                if math.abs(result.Pd - targetPd) < 0.1 then
                    break
                end
            end

            return result, iterations
        end

        result, iterations = bisection(required_discharge)


        print()
        print()
        print("======")
        print("Steps: "..iterations)
        print("P1: "..result.P1/1000)
        print("Pm: "..result.Pm/1000)
        print("Pd target: "..required_discharge/1000)
        print("Pd: "..result.Pd/1000)
        print("Primary v: "..result.vp)
        print("Secondary v: "..result.vs)
        print("Mixed v: "..result.vm)
        print("Diffuser v: "..result.vd)
        print("===")
        print("Primary mdot: "..result.mp)
        print("Secondary mdot: "..result.ms)
        print("Mixed mdot: "..result.mm)
        print("===")
        print("M: "..result.ms/result.mp)

        sleep(dT)
    end
end

while true do
    --experimental()
    parallel.waitForAny(mainLoop,  cndSimLoop, trbSimLoop, fwpSimLoop, rctSimLoop, rctNeutronsSimLoop)
end
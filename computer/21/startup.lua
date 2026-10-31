-- shift monitor
-- will be used to calibrate timesteps later? or maybe that's not necessary i don't really know

local mon = peripheral.find("monitor")

mon.clear()
mon.setTextScale(1)
mon.setPaletteColor(colours.brown, 0x3D1C1C)
mon.setPaletteColor(colours.cyan, 0x0A6B0A)
mon.setPaletteColor(colours.green, 0x021702) 

term.clear()
term.setCursorPos(1, 1)
-- ================================================================= --
-- 7 SEGMENT DISPLAY CODE
-- ================================================================= --

local sevenSeg = {}

local digits = {
    ["-"] = {"   ", "\x88\x8c\x84", "   "},
    ["0"] = {"\x9c\x8c\x94", "\x91 \x91", "\x8d\x8c\x85"},
    ["1"] = {"  \x94", "  \x91", "  \x85"},
    ["2"] = {"\x88\x8c\x94", "\x98\x8c\x81", "\x8d\x8c "},
    ["3"] = {"\x88\x8c\x94", "\x88\x8c\x91", "\x88\x8c\x85"},
    ["4"] = {"\x94 \x94", "\x89\x8c\x91", "  \x85"},
    ["5"] = {"\x9c\x8c ", "\x89\x8c\x90", "\x88\x8c\x85"},
    ["6"] = {"\x9c\x8c ", "\x99\x8c\x90", "\x8d\x8c\x85"},
    ["7"] = {"\x88\x8c\x94", "  \x91", "  \x85"},
    ["8"] = {"\x9c\x8c\x94", "\x99\x8c\x91", "\x8d\x8c\x85"},
    ["9"] = {"\x9c\x8c\x94", "\x89\x8c\x91", "\x88\x8c\x85"},
    ["i"] = {"\x94  ", "\x91  ", "\x85  "},
    ["n"] = {"   ", "\x98\x8c\x90", "\x85 \x85"},
    ["f"] = {"\x9c\x8c\x84", "\x99\x8c ", "\x85  "},
    ["."] = {"   ", "   ", " \x85 "},
    [":"] = {"   ", " \x81 ", " \x81 "}
}

function sevenSeg(num, length, startX, startY)
    local numStr = string.sub(tostring(num), 1, length)
    local fullDigits = {}

    for i = 1, #numStr do
        table.insert(fullDigits, { char = numStr:sub(i, i), color = colours.cyan })
    end

    for i = 1, (length - #numStr) do
        table.insert(fullDigits, { char = "8", color = colours.green })
    end

    for row = 1, 3 do
        term.setCursorPos(startX, startY + row - 1)
        for _, digit in ipairs(fullDigits) do
            local rep = digits[digit.char]
            if rep and rep[row] then
                term.setTextColor(digit.color)
                term.write(rep[row])
            else
                term.write("   ")
            end
        end
    end
    term.setTextColor(colours.white)
end

function removeDecimal(num)
    -- Convert the number to a string
    local s = tostring(num)
    
    -- Split the number into its integer and fractional parts
    local intPart, fracPart = string.match(s, "^(%-?%d+)%.?(%d*)$")
    fracPart = fracPart or ""
    intPart = intPart or ""
    local combined = intPart .. fracPart
    
    -- Determine where to place the decimal point in the combined number.
    local decimalPosition = #intPart
    
    local newNumber = tonumber(combined)
    return newNumber, decimalPosition
end

-- ================================================================= --
-- 7 SEGMENT DISPLAY CODE
-- Should probably make this a library or something
-- ================================================================= --




function formatTime(seconds)
    local hours = math.floor(seconds / 3600)
    local minutes = math.floor((seconds % 3600) / 60)
    local secs = math.floor(seconds % 60)

    return string.format("%02d:%02d:%02d", hours, minutes, secs)
end

function resetTime()
    realtime_init = (h*3600 + m*60 + s + ms/1000)
    adjustment = 0
end

local function timeOfDay(epoch)
  local t = epoch % 86400000          -- ms since midnight
  local ms = t % 1000
  local s  = math.floor(t / 1000) % 60
  local m  = math.floor(t / 60000) % 60
  local h  = math.floor(t / 3600000)
  return h, m, s, ms
end

h, m, s, ms = timeOfDay(os.epoch("utc") + 3600000)
print(ms)
sleep(1 - (ms/1000))
print("Slept for "..1000 - ms.." ms")
print("--- INIT COMPLETE ---")

resetTime()
increment = 1
timer = 1






pc_term = term.redirect(mon)

term.setCursorPos(7, 1)
term.write("LOCAL SERVER TIME")

while true do
    adjustment = adjustment + 1 -- 1 second increment
    timer = timer + 1
    
    local adjustedtime = realtime_init + adjustment

    if timer == 5 then -- check error every x seconds
        timer = 0
        h, m, s, ms = timeOfDay(os.epoch("utc") + 3600000)
        local error = adjustedtime - (h*3600 + m*60 + s + ms/1000)

        if math.abs(error) > 500 then
            resetTime()
            increment = 1
            term.redirect(pc_term)
            print("--------------------------------------------")
            print(error.." RESET INCREMENT: "..increment)
            term.redirect(mon)
        else
            increment = 1 + error * 0.11
            term.redirect(pc_term)
            print(error.." NEW INCREMENT: "..increment)
            
            print(string.format("%02d:%02d:%02d.%03d", h, m, s, ms))


            term.redirect(mon)
        end
    end

    sevenSeg(formatTime(adjustedtime + 0.5), 8, 3, 3)

    sleep(increment) 
end




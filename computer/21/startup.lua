-- shift monitor


local mon = peripheral.find("monitor")

mon.clear()
mon.setTextScale(1)
mon.setPaletteColor(colours.brown, 0x3D1C1C)
mon.setPaletteColor(colours.cyan, 0x0A6B0A)
mon.setPaletteColor(colours.green, 0x021702) 

pc_term = term.redirect(mon)

term.setCursorPos(7, 1)
term.write("LOCAL SERVER TIME")


-- 7 SEGMENT DISPLAY CODE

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

-- 7 SEGMENT DISPLAY CODE
-- Should probably make this a library or something

function formatTime(seconds)
    local hours = math.floor(seconds / 3600)
    local minutes = math.floor((seconds % 3600) / 60)
    local secs = math.floor(seconds % 60)

    return string.format("%02d:%02d:%02d", hours, minutes, secs)
end

time_adjustment_factor = 1 -- seconds to move os.time("local") reading forward/backwards to match time to the second

function resetTime()
    realtime_init = math.floor(os.time("local") * 3600 + time_adjustment_factor)
    adjustment = 0
end

resetTime()
increment = 1
timer = 8

while true do
    adjustment = adjustment + 1 -- 1 second increment
    timer = timer + 1
    
    local adjustedtime = realtime_init + adjustment

    if timer == 10 then -- check error every 10 seconds
        timer = 0
        local realtime = os.time("local") * 3600
        local error = adjustedtime - realtime

        if math.abs(error) > 500 then
            resetTime()
            increment = 1
            term.redirect(pc_term)
            print("--------------------------------------------")
            print(error.." RESET INCREMENT: "..increment)
            term.redirect(mon)
        else
            increment = 1 + error * 0.09
            term.redirect(pc_term)
            print(error.." NEW INCREMENT: "..increment)
            print(os.time("local")*3600 .."   "..formatTime(os.time("local")*3600 + 0.5))
            term.redirect(mon)
        end
    end

    sevenSeg(formatTime(adjustedtime + 0.5 + time_adjustment_factor), 8, 3, 3)

    sleep(increment)
end
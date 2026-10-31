function horizontalGauge(x, y, value, target, half_width, scale)
    local step = scale / 4  -- sub-character granularity (4 sub-steps per char)
    local range = half_width * scale  -- total value range shown on one side

    -- Draw background and center marker
    term.setCursorPos(x - half_width, y)
    term.setTextColor(colours.red)
    term.setBackgroundColor(colours.brown)
    term.write(string.rep(" ", half_width) .. "|" .. string.rep(" ", half_width))

    local delta = value - target  -- positive = right of target, negative = left

    for i = 0, half_width - 1 do
        local offset
        if delta >= 0 then
            offset = delta - (i * scale)
            term.setCursorPos(x + i + 1, y)
            if offset >= step and offset < step * 2 then
                term.write("\x84")
            elseif offset >= step * 2 and offset < step * 3 then
                term.write("\x07")
            elseif offset >= step * 3 and offset < scale then
                term.write("\x88")
            elseif delta >= range then  -- out of range, show arrow at edge
                if i == half_width - 1 then
                    term.write("\x10")
                end
            elseif offset >= scale and offset < scale + step then
                term.write("\x88\x84")  -- spills into next segment
            end
        else
            offset = (-delta) - (i * scale)
            term.setCursorPos(x - i - 1, y)
            if offset >= step and offset < step * 2 then
                term.write("\x88")
            elseif offset >= step * 2 and offset < step * 3 then
                term.write("\x07")
            elseif offset >= step * 3 and offset < scale then
                term.write("\x84")
            elseif (-delta) >= range then  -- out of range, show arrow at edge
                if i == half_width - 1 then
                    term.write("\x11")
                end
            elseif offset >= scale and offset < scale + step then
                term.setCursorPos(x - i - 2, y)
                term.write("\x88\x84")
            end
        end
    end

    term.setBackgroundColor(colours.black)
end

function verticalGauge(x, y, value, range_bottom, range_top, minimum, maximum, target, size)
    local value_scaled = (math.min(range_top, (value - range_bottom)) / range_top)*size
    local minimum_scaled = (math.min(range_top, (minimum - range_bottom)) / range_top)*size
    local maximum_scaled = (math.min(range_top, (maximum - range_bottom)) / range_top)*size
    local target_scaled = (math.min(range_top, (target - range_bottom)) / range_top)*size
    local background = term.getBackgroundColor()
    local text = term.getTextColor()

    local function evaluateBackgroundColor(j) -- determines what the background colour should be at vertical position j
        local colour
        if j < math.floor(minimum_scaled) then
            colour = colours.brown
        elseif j > math.floor(maximum_scaled) then
            colour = colours.brown
        elseif j == math.floor(target_scaled) then
            colour = colours.yellow
        else
            colour = colours.black
        end
        return colour
    end

    for i = 1, size do -- print gauge background
        term.setCursorPos(x, y+i-1)
        term.setTextColor(text) -- set the colour of the little dashes to the original text colour
        local gaugeBackground = evaluateBackgroundColor(size-i)
        term.setBackgroundColor(gaugeBackground)
        term.write("\xB4")
    end

    for i = 1, size do
        term.setCursorPos(x, y+i-1)
        if size-i == math.floor(value_scaled) or (value > range_top and i == 1) then -- on correct line

            local indicatorText = colours.white
            local indicatorBackground = evaluateBackgroundColor(size-i)

            local index = math.floor((value_scaled-(size-i))*10)
            if index < 3 then
                term.setBackgroundColor(indicatorText)
                term.setTextColor(indicatorBackground)
                term.write("\x8B") -- middle

                if i-1 < size-1 then -- don't write out of bounds
                    term.setCursorPos(x, y+i)
                    indicatorBackground = evaluateBackgroundColor(size-i-1)
                    term.setBackgroundColor(indicatorBackground)
                    term.setTextColor(indicatorText)
                    term.write("\x81") -- bottom
                end
            elseif index > 6 then
                term.setBackgroundColor(indicatorBackground)
                term.setTextColor(indicatorText)
                term.write("\x87") -- middle

                if i-2 > -1 then -- don't write out of bounds
                    term.setCursorPos(x, y+i-2)
                    indicatorBackground = evaluateBackgroundColor(size-i+1)
                    term.setBackgroundColor(indicatorBackground)
                    term.setTextColor(indicatorText)
                    term.write("\x90") -- top
                end
            else
                term.setBackgroundColor(indicatorBackground)
                term.setTextColor(indicatorText)
                term.write("\x9D") -- middle
            end
        end
    end

    term.setBackgroundColor(background)
    term.setTextColor(text)
end

function thickBox(x, y, w, h, colour, bgcolour)
    if bgcolour then
        paintutils.drawFilledBox(x + 1, y, x + w - 2, y + h - 2, bgcolour)
    end

    bgcolour = bgcolour or colours.black

    term.setBackgroundColor(colour)
    term.setTextColor(colours.black)

    --sides
    for i = 0, h - 3 do
        term.setCursorPos(x, y + i)
        term.write(" ")
    end
    for i = 0, h - 3 do
        term.setCursorPos(x + w - 1, y + i)
        term.write(" ")
    end

    --top/bottom
    term.setCursorPos(x, y-1)
    term.setBackgroundColor(colour)
    term.setTextColor(colours.black)
    for i = 1, w do
        term.write("\x83")
    end
    term.setBackgroundColor(colours.black)
    term.setTextColor(colour)
    term.setCursorPos(x, y+h-2)
    for i = 1, w do
        term.write("\x8F")
    end
    term.setBackgroundColor(bgcolour)
end

function Box(x, y, w, h, colour, bgcolour)
    if bgcolour then
        paintutils.drawFilledBox(x + 1, y, x + w - 2, y + h - 2, bgcolour)
    end

    bgcolour = bgcolour or colours.black

    term.setBackgroundColor(colour)
    term.setTextColor(colours.black)

    --sides
    for i = 0, h - 3 do
        term.setCursorPos(x, y + i)
        term.write("\x95")
    end
    term.setBackgroundColor(colours.black)
    term.setTextColor(colour)
    for i = 0, h - 3 do
        term.setCursorPos(x + w - 1, y + i)
        term.write("\x95")
    end

    --top/bottom
    term.setCursorPos(x, y-1)
    term.setBackgroundColor(colour)
    term.setTextColor(colours.black)
    term.write("\x9F")
    for i = 1, w - 2 do
        term.write("\x8F")
    end
    term.setBackgroundColor(colours.black)
    term.setTextColor(colour)
    term.write("\x90")
    term.setCursorPos(x, y+h-2)
    term.write("\x82")
    for i = 1, w - 2 do
        term.write("\x83")
    end
    term.write("\x81")
    term.setBackgroundColor(bgcolour)
end
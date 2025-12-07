-- CONTROL RODS CONTROLLER --

-- Peripheral setup
mon = peripheral.wrap("right")
speaker0 = peripheral.wrap("speaker_2")
speaker1 = peripheral.wrap("speaker_3")
alarmspeaker = peripheral.wrap("speaker_4")

speaker0.playSound("custom:smallalarm1", 1, 2)
speaker1.playSound("custom:smallalarm1", 1, 1)

mon.setBackgroundColor(colours.black)
mon.setTextScale(0.5)

mon.clear()

pc_term = term.redirect(mon)

function rod_selector()
    local w, h = term.getSize()
    paintutils.drawFilledBox(1, 1, 11, 10, colours.grey)
    paintutils.drawFilledBox(1, 1, w, 1, colours.grey)
    term.setTextColor(colours.lightBlue)
    term.setCursorPos(w - 2, 1)
    term.write("TTK")
    term.setTextColor(colours.lightGrey)
    term.setCursorPos(4, 1)
    term.write("\x07\x08\x07\x08")
    term.setCursorPos(3, 2)
    term.write("\x07\x08\x07\x08\x07\x08")
    term.setCursorPos(2, 3)
    term.write("\x07\x08\x07\x08\x07\x08\x07\x08")
    term.setCursorPos(1, 4)
    term.write("\x07\x08\x07\x08\x07\x08\x07\x08\x07\x08")
    term.setCursorPos(1, 5)
    term.write("\x08\x07\x08\x07\x08\x07\x08\x07\x08\x07")
    term.setCursorPos(1, 6)
    term.write("\x07\x08\x07\x08\x07\x08\x07\x08\x07\x08")
    term.setCursorPos(1, 7)
    term.write("\x08\x07\x08\x07\x08\x07\x08\x07\x08\x07")
    term.setCursorPos(2, 8)
    term.write("\x08\x07\x08\x07\x08\x07\x08\x07")
    term.setCursorPos(3, 9)
    term.write("\x08\x07\x08\x07\x08\x07")
    term.setCursorPos(4, 10)
    term.write("\x08\x07\x08\x07")
    sleep(1)
end



function main()
    while true do
        parallel.waitForAny(rod_selector)
    end
end

parallel.waitForAll(main)
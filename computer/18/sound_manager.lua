function playSound(sound, pitch, source)
    local modem = peripheral.wrap("back")
    modem.open(1)
    message = {source, sound, pitch}
    modem.transmit(1, 1, message)
    modem.close(1)
end
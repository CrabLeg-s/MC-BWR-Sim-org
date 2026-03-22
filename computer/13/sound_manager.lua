function playSound(sound, pitch)
    local modem = peripheral.wrap("back")
    modem.open(1)
    message = {"condenser", sound, pitch}
    modem.transmit(1, 1, message)
    modem.close(1)
end
function playSound(sound, pitch)
    local modem = peripheral.wrap("back")
    modem.open(1)
    message = {"sound_condenser", sound, pitch}
    modem.transmit(1, 1, message)
    modem.close(1)
end

function sendAlarmStatus(alarm, priority, status)
    local modem = peripheral.wrap("back")
    modem.open(1)
    message = {"alarm_condenser", alarm, priority, status}
    modem.transmit(1, 1, message)
    modem.close(1)
end

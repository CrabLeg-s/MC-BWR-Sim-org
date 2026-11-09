_G.selected = "graphs"
_G.volume = 1.5

local speaker = peripheral.wrap("speaker_11")

local function buttonPress()
    --speaker0.playSound("custom:smallalarm1", 0.5, 3)
    speaker.playSound("minecraft:block.lever.click", 0.5, 2)
end

local function logs()
    shell.run("logs_printer.lua")
end

local function graphs()
    shell.run("term_graphs.lua")
end

local function music()
    shell.run("music_player.lua")
end

local function bot()
    shell.run("bot_interface.lua")
end

local function uiManager()
    while true do
        local event, button, x, y = os.pullEvent("mouse_click")
		if button == 1 and y == 1 then
            if x > 5 and x < 10 then
                _G.selected = "logs"
                buttonPress()
            elseif x > 12 and x < 17 then
                _G.selected = "graphs"
                buttonPress()
            elseif x > 19 and x < 24 then
                _G.selected = "music"
                buttonPress()
            elseif x > 26 and x < 31 then
                _G.selected = "bot_interface"
                buttonPress()
            end
        end
    end
end

parallel.waitForAll(logs, graphs, music, bot, uiManager)
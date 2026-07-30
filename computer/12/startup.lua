_G.selected = "graphs"

local function logs()
    shell.run("logs_printer.lua")
end

local function graphs()
    shell.run("term_graphs.lua")
end

local function music()
    shell.run("music_player.lua")
end

local function uiManager()
    while true do
        local event, key = os.pullEvent("key")

        if key == keys.w then
            _G.selected = "logs"
        elseif key == keys.s then
            _G.selected = "graphs"
        elseif key == keys.a then
            _G.selected = "music"
        end
    end
end

parallel.waitForAll(logs, graphs, music, uiManager)
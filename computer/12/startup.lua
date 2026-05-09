_G.selected = "graphs"

local function logs()
    shell.run("logs_printer.lua")
end

local function graphs()
    shell.run("term_graphs.lua")
end

local function uiManager()
    while true do
        local event, key = os.pullEvent("key")

        if key == keys.w then
            _G.selected = "logs"
        elseif key == keys.s then
            _G.selected = "graphs"
        end
    end
end

parallel.waitForAll(logs, graphs, uiManager)
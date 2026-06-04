arguments = { ... }

os.loadAPI("comm_manager.lua")
os.loadAPI("steam_properties.lua")

--constants
dT = tonumber(arguments[1])
data = tonumber(arguments[2])

beta = {0.000215, 0.001424, 0.001274, 0.002568, 0.000748, 0.000273}
lambda = {0.0124, 0.0305, 0.111, 0.301, 1.14, 3.01}
beta_total = 0.006502

C = {1, 1, 1, 1, 1, 1}
l = 0.00002
n = 1000
k = 0.1


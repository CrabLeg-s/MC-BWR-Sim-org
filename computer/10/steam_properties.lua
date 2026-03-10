local table = { -- pressure, latent heat, sat liquid enthalpy
    {1, 2484, 29},
    {2, 2459, 73},
    {4, 2432, 121},
    {6, 2414, 150},
    {8, 2400, 173},
    {10, 2391, 191},
    {12, 2383, 205},
    {15, 2372, 225},
    {20, 2357, 251},
    {25, 2345, 271},
    {30, 2335, 289},
    {40, 2318, 317},
    {50, 2305, 340},
    {60, 2292, 358},
    {70, 2282, 375},
    {80, 2272, 391},
    {101, 2256, 418},
    {153, 2224, 469},
    {204, 2199, 507},
    {303, 2162, 562},
    {403, 2132, 605},
    {501, 2107, 640},
    {602, 2085, 670},
    {700, 2065, 697},
    {810, 2045, 723},
    {913, 2028, 745},
    {1001, 2014, 762},
    {1489, 1947, 842},
    {2317, 1857, 943},
    {2500, 1840, 961},
    {3005, 1794, 1008},
    {3524, 1751, 1051},
    {4041, 1710, 1090},
    {4465, 1678, 1118},
    {5082, 1633, 1159},
    {5499, 1604, 1184},
    {6035, 1568, 1215},
    {6510, 1536, 1241},
    {7014, 1503, 1268},
    {7438, 1476, 1289},
    {7995, 1441, 1316},
    {8463, 1412, 1338},
    {9078, 1374, 1367},
    {9463, 1350, 1384},
    {10132, 1309, 1413}
}

function getLatentHeat(P)
    if P <= table[1][1] then
        return table[1][2]
    elseif P >= table[#table][1] then
        return table[#table][2]
    end
    
    for i = 1, #table - 1 do
        local P0, h0 = table[i][1], table[i][2]
        local P1, h1 = table[i+1][1], table[i+1][2]

        if P >= P0 and P <= P1 then
            local h = h0 + (h1 - h0) * (P - P0) / (P1 - P0)
            return h
        end
    end
end

function getSatLiquidEnthalpy(P)
    if P <= table[1][1] then
        return table[1][3]
    elseif P >= table[#table][1] then
        return table[#table][3]
    end

    for i = 1, #table - 1 do
        local P0, h0 = table[i][1], table[i][3]
        local P1, h1 = table[i+1][1], table[i+1][3]

        if P >= P0 and P <= P1 then
            local h = h0 + (h1 - h0) * (P - P0) / (P1 - P0)
            return h
        end
    end
end


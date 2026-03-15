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

local table_water = { -- temperature, density, dynamic viscosity, thermal conductivity, specific heat
    {   0,   999.8,   1.791e-3,      0.5610,       4217  },
    {   5,   999.9,   1.519e-3,      0.5710,       4202  },
    {  10,   999.7,   1.307e-3,      0.5800,       4192  },
    {  15,   999.1,   1.138e-3,      0.5890,       4186  },
    {  20,   998.2,   1.002e-3,      0.5980,       4182  },
    {  25,   997.0,   8.900e-4,      0.6070,       4180  },
    {  30,   995.7,   7.975e-4,      0.6150,       4178  },
    {  35,   994.0,   7.194e-4,      0.6230,       4178  },
    {  40,   992.2,   6.531e-4,      0.6310,       4179  },
    {  45,   990.2,   5.963e-4,      0.6370,       4180  },
    {  50,   988.1,   5.471e-4,      0.6430,       4181  },
    {  55,   985.7,   5.040e-4,      0.6490,       4183  },
    {  60,   983.2,   4.665e-4,      0.6540,       4185  },
    {  65,   980.5,   4.335e-4,      0.6590,       4187  },
    {  70,   977.8,   4.042e-4,      0.6630,       4190  },
    {  75,   974.8,   3.781e-4,      0.6670,       4193  },
    {  80,   971.8,   3.547e-4,      0.6700,       4197  },
    {  85,   968.6,   3.337e-4,      0.6730,       4201  },
    {  90,   965.3,   3.147e-4,      0.6750,       4205  },
    {  95,   961.9,   2.975e-4,      0.6770,       4209  },
    { 100,   958.4,   2.818e-4,      0.6790,       4216  },
    { 110,   950.8,   2.545e-4,      0.6820,       4229  },
    { 120,   943.1,   2.317e-4,      0.6830,       4245  },
    { 130,   934.8,   2.118e-4,      0.6840,       4263  },
    { 140,   926.1,   1.943e-4,      0.6830,       4285  },
    { 150,   916.8,   1.788e-4,      0.6820,       4310  },
    { 160,   907.3,   1.651e-4,      0.6800,       4340  },
    { 170,   897.3,   1.528e-4,      0.6770,       4370  },
    { 180,   886.9,   1.417e-4,      0.6740,       4410  },
    { 190,   876.1,   1.317e-4,      0.6700,       4460  },
    { 200,   864.7,   1.226e-4,      0.6650,       4500  },
    { 210,   852.8,   1.143e-4,      0.6600,       4560  },
    { 220,   840.3,   1.067e-4,      0.6540,       4610  },
    { 230,   827.3,   9.970e-5,      0.6470,       4680  },
    { 240,   813.7,   9.320e-5,      0.6400,       4760  },
    { 250,   799.4,   8.710e-5,      0.6320,       4844  },
    { 260,   784.6,   8.150e-5,      0.6240,       4949  },
    { 270,   768.8,   7.630e-5,      0.6150,       5080  },
    { 280,   752.4,   7.140e-5,      0.6050,       5230  },
    { 290,   735.2,   6.680e-5,      0.5950,       5430  },
    { 300,   712.4,   6.260e-5,      0.5800,       5730  },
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

function getVaporEnthalpy(P)
    h = getLatentHeat(P) + getSatLiquidEnthalpy(P)
    return h
end

function getWaterProperties(T, property)

    if property == "density" then
        column = 2
    elseif property == "viscosity" then
        column = 3
    elseif property == "conductivity" then
        column = 4
    elseif property == "specificheat" then
        column = 5
    end

    if T <= table_water[1][1] then
        return table_water[1][column]
    elseif T >= table_water[#table_water][1] then
        return table_water[#table_water][column]
    end
    
    for i = 1, #table_water - 1 do
        local T0, output0 = table_water[i][1], table_water[i][column]
        local T1, output1 = table_water[i+1][1], table_water[i+1][column]

        if T >= T0 and T <= T1 then
            local output = output0 + (output1 - output0) * (T - T0) / (T1 - T0)
            return output
        end
    end
end
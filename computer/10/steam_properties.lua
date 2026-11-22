local table = {
    -- pressure (kPa), latent heat (kJ/kg), sat liquid enthalpy (kJ/kg), cp sat vapor (kJ/kg·K), s_f (kJ/kg·K), s_g (kJ/kg·K), steam_density (kg/m³)
    {    0, 2484,   29, 1.8718, 0.106, 8.977, 0.00614},
    {    1, 2484,   29, 1.8718, 0.106, 8.977, 0.00614},
    {    2, 2459,   73, 1.8725, 0.261, 8.724, 0.01204},
    {    4, 2432,  121, 1.8739, 0.423, 8.475, 0.02352},
    {    6, 2414,  150, 1.8750, 0.521, 8.330, 0.03525},
    {    8, 2400,  173, 1.8759, 0.593, 8.228, 0.04707},
    {   10, 2391,  191, 1.8767, 0.649, 8.150, 0.05889},
    {   12, 2383,  205, 1.8774, 0.696, 8.085, 0.07070},
    {   15, 2372,  225, 1.8785, 0.755, 8.008, 0.08815},
    {   20, 2357,  251, 1.8801, 0.832, 7.908, 0.11765},
    {   25, 2345,  271, 1.8815, 0.893, 7.831, 0.14674},
    {   30, 2335,  289, 1.8828, 0.944, 7.769, 0.17478},
    {   40, 2318,  317, 1.8851, 1.026, 7.670, 0.23526},
    {   50, 2305,  340, 1.8872, 1.091, 7.593, 0.29040},
    {   60, 2292,  358, 1.8891, 1.145, 7.531, 0.34464},
    {   70, 2282,  375, 1.8908, 1.192, 7.480, 0.39623},
    {   80, 2272,  391, 1.8924, 1.233, 7.435, 0.44615},
    {  101, 2256,  418, 1.8954, 1.307, 7.355, 0.54740},
    {  153, 2224,  469, 1.9014, 1.434, 7.223, 0.81642},
    {  204, 2199,  507, 1.9068, 1.530, 7.127, 1.07424},
    {  303, 2162,  562, 1.9163, 1.672, 6.982, 1.53824},
    {  403, 2132,  605, 1.9248, 1.777, 6.896, 1.98066},
    {  501, 2107,  640, 1.9327, 1.860, 6.821, 2.43046},
    {  602, 2085,  670, 1.9408, 1.931, 6.760, 2.87817},
    {  700, 2065,  697, 1.9484, 1.992, 6.708, 3.29271},
    {  810, 2045,  723, 1.9572, 2.057, 6.656, 3.75656},
    {  913, 2028,  745, 1.9653, 2.110, 6.612, 4.19276},
    { 1001, 2014,  762, 1.9723, 2.148, 6.585, 4.55626},
    { 1489, 1947,  842, 2.0072, 2.315, 6.444, 6.57949},
    { 2317, 1857,  943, 2.0709, 2.517, 6.288, 9.89947},
    { 2500, 1840,  961, 2.0874, 2.554, 6.257, 10.42296},
    { 3005, 1794, 1008, 2.1361, 2.646, 6.188, 12.25505},
    { 3524, 1751, 1051, 2.1909, 2.725, 6.124, 14.10819},
    { 4041, 1710, 1090, 2.2506, 2.797, 6.069, 15.97632},
    { 4465, 1678, 1118, 2.3026, 2.847, 6.028, 17.40969},
    { 5082, 1633, 1159, 2.3894, 2.921, 5.974, 19.55834},
    { 5499, 1604, 1184, 2.4590, 2.971, 5.937, 20.98381},
    { 6035, 1568, 1215, 2.5631, 3.028, 5.893, 22.80833},
    { 6510, 1536, 1241, 2.6705, 3.078, 5.853, 24.47761},
    { 7014, 1503, 1268, 2.8082, 3.130, 5.813, 26.19533},
    { 7438, 1476, 1289, 2.9388, 3.170, 5.781, 27.54126},
    { 7995, 1441, 1316, 3.1426, 3.223, 5.745, 29.12779},
    { 8463, 1412, 1338, 3.3487, 3.267, 5.711, 30.40368},
    { 9078, 1374, 1367, 3.6828, 3.327, 5.667, 32.06054},
    { 9463, 1350, 1384, 3.9580, 3.360, 5.642, 32.94635},
    {10132, 1309, 1413, 4.4692, 3.360, 5.619, 34.44516},
}

local table_water = { -- temperature [C], density [kg/m3], dynamic viscosity [Pa.s], thermal conductivity [W/m.K], specific heat [J/kg.K], volumetric thermal expansion coeff. [1/K]
    {   0,   999.8,  1.791e-3,      0.5610,    4217, -6.769e-05 },
    {   5,   999.9,  1.519e-3,      0.5710,    4202,  1.630e-05 },
    {  10,   999.7,  1.307e-3,      0.5800,    4192,  8.813e-05 },
    {  15,   999.1,  1.138e-3,      0.5890,    4186,  1.509e-04 },
    {  20,   998.2,  1.002e-3,      0.5980,    4182,  2.066e-04 },
    {  25,   997.0,  8.900e-4,      0.6070,    4180,  2.569e-04 },
    {  30,   995.7,  7.975e-4,      0.6150,    4178,  3.029e-04 },
    {  35,   994.0,  7.194e-4,      0.6230,    4178,  3.453e-04 },
    {  40,   992.2,  6.531e-4,      0.6310,    4179,  3.849e-04 },
    {  45,   990.2,  5.963e-4,      0.6370,    4180,  4.222e-04 },
    {  50,   988.1,  5.471e-4,      0.6430,    4181,  4.574e-04 },
    {  55,   985.7,  5.040e-4,      0.6490,    4183,  4.910e-04 },
    {  60,   983.2,  4.665e-4,      0.6540,    4185,  5.231e-04 },
    {  65,   980.5,  4.335e-4,      0.6590,    4187,  5.541e-04 },
    {  70,   977.8,  4.042e-4,      0.6630,    4190,  5.841e-04 },
    {  75,   974.8,  3.781e-4,      0.6670,    4193,  6.132e-04 },
    {  80,   971.8,  3.547e-4,      0.6700,    4197,  6.417e-04 },
    {  85,   968.6,  3.337e-4,      0.6730,    4201,  6.695e-04 },
    {  90,   965.3,  3.147e-4,      0.6750,    4205,  6.970e-04 },
    {  95,   961.9,  2.975e-4,      0.6770,    4209,  7.241e-04 },
    { 100,   958.4,  2.818e-4,      0.6790,    4216,  7.510e-04 },
    { 110,   950.8,  2.545e-4,      0.6820,    4229,  8.044e-04 },
    { 120,   943.1,  2.317e-4,      0.6830,    4245,  8.580e-04 },
    { 130,   934.8,  2.118e-4,      0.6840,    4263,  9.124e-04 },
    { 140,   926.1,  1.943e-4,      0.6830,    4285,  9.683e-04 },
    { 150,   916.8,  1.788e-4,      0.6820,    4310,  1.026e-03 },
    { 160,   907.3,  1.651e-4,      0.6800,    4340,  1.087e-03 },
    { 170,   897.3,  1.528e-4,      0.6770,    4370,  1.152e-03 },
    { 180,   886.9,  1.417e-4,      0.6740,    4410,  1.222e-03 },
    { 190,   876.1,  1.317e-4,      0.6700,    4460,  1.297e-03 },
    { 200,   864.7,  1.226e-4,      0.6650,    4500,  1.379e-03 },
    { 210,   852.8,  1.143e-4,      0.6600,    4560,  1.469e-03 },
    { 220,   840.3,  1.067e-4,      0.6540,    4610,  1.570e-03 },
    { 230,   827.3,  9.970e-5,      0.6470,    4680,  1.683e-03 },
    { 240,   813.7,  9.320e-5,      0.6400,    4760,  1.811e-03 },
    { 250,   799.4,  8.710e-5,      0.6320,    4844,  1.958e-03 },
    { 260,   784.6,  8.150e-5,      0.6240,    4949,  2.130e-03 },
    { 270,   768.8,  7.630e-5,      0.6150,    5080,  2.334e-03 },
    { 280,   752.4,  7.140e-5,      0.6050,    5230,  2.580e-03 },
    { 290,   735.2,  6.680e-5,      0.5950,    5430,  2.886e-03 },
    { 300,   712.4,  6.260e-5,      0.5800,    5730,  3.274e-03 },
}

function getSpecificHeat(P)
    if P <= table[1][1] then
        return table[1][4]
    elseif P >= table[#table][1] then
        return table[#table][4]
    end
    
    for i = 1, #table - 1 do
        local P0, c_p0 = table[i][1], table[i][4]
        local P1, c_p1 = table[i+1][1], table[i+1][4]

        if P >= P0 and P <= P1 then
            local c_p = c_p0 + (c_p1 - c_p0) * (P - P0) / (P1 - P0)
            return c_p
        end
    end
end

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

function getSatLiquidEntropy(P)
    if P <= table[1][1] then
        return table[1][5]
    elseif P >= table[#table][1] then
        return table[#table][5]
    end

    for i = 1, #table - 1 do
        local P0, s0 = table[i][1], table[i][5]
        local P1, s1 = table[i+1][1], table[i+1][5]

        if P >= P0 and P <= P1 then
            local s = s0 + (s1 - s0) * (P - P0) / (P1 - P0)
            return s
        end
    end
end

function getSatVaporEntropy(P)
    if P <= table[1][1] then
        return table[1][6]
    elseif P >= table[#table][1] then
        return table[#table][6]
    end

    for i = 1, #table - 1 do
        local P0, s0 = table[i][1], table[i][6]
        local P1, s1 = table[i+1][1], table[i+1][6]

        if P >= P0 and P <= P1 then
            local s = s0 + (s1 - s0) * (P - P0) / (P1 - P0)
            return s
        end
    end
end

function getSteamDensity(P)
    if P <= table[1][1] then
        return table[1][7]
    elseif P >= table[#table][1] then
        return table[#table][7]
    end

    for i = 1, #table - 1 do
        local P0, rho0 = table[i][1], table[i][7]
        local P1, rho1 = table[i+1][1], table[i+1][7]

        if P >= P0 and P <= P1 then
            local rho = rho0 + (rho1 - rho0) * (P - P0) / (P1 - P0)
            return rho
        end
    end
end

function antoineT(P_kPa)
    local P_mmHg = P_kPa * 7.50062
    local A, B, C
    if P_kPa < 101.325 then
        A, B, C = 8.07131, 1730.63, 233.426
    else
        A, B, C = 8.14019, 1810.94, 244.485
    end
    return B / (A - math.log10(P_mmHg)) - C
end

function antoineP(T)
    local A, B, C
    if T < 100 then
        A, B, C = 8.07131, 1730.63, 233.426
    else
        A, B, C = 8.14019, 1810.94, 244.485
    end
    local P_mmHg = 10^(A - B / (T + C))
    local P_kPa = P_mmHg / 7.50062
    return P_kPa
end

function getVaporEnthalpy(P)
    h = getLatentHeat(P) + getSatLiquidEnthalpy(P)
    return h
end

function getSuperheatedEnthalpy(P, T)
    h = getLatentHeat(P) + getSatLiquidEnthalpy(P) + getSpecificHeat(P) * (T - antoineT(P))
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
    elseif property == "beta" then
        column = 6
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
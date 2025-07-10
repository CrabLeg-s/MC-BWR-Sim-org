-- MAIN SIMULATION COMPUTER LOOP --


-- per node table contents: {precursors[6], neutrons, steam_flow, water_flow, fuel_temp, cladding_temp, water_temp, fuel (xenon, iodine, samarium... TODO))

beta = 0.0065
beta_groups = {0.00022, 0.00136, 0.00124, 0.00257, 0.00077, 0.00038}
lambda_groups = {0.0124, 0.0305, 0.1110, 0.3010, 1.1400, 3.0100}
Lambda = 1e-4
timestep = 0.08
rho = 0

local function gaussianElimination(A, b)
    local nEq = #b
    -- Forward elimination
    for i = 1, nEq do
        local pivot = A[i][i]
        if math.abs(pivot) < 1e-12 then
            error("Zero pivot encountered during Gaussian elimination!")
        end
        -- Normalize the pivot row
        for j = i, nEq do
            A[i][j] = A[i][j] / pivot
        end
        b[i] = b[i] / pivot
        -- Eliminate variable i from subsequent rows
        for k = i + 1, nEq do
            local factor = A[k][i]
            for j = i, nEq do
                A[k][j] = A[k][j] - factor * A[i][j]
            end
            b[k] = b[k] - factor * b[i]
        end
    end
    -- Back substitution
    local x = {}
    for i = nEq, 1, -1 do
        x[i] = b[i]
        for j = i + 1, nEq do
            x[i] = x[i] - A[i][j] * x[j]
        end
    end
    return x
  end


neighbours = {
           {5,2},        {1,3,6},      {2,7},
{5,9},     {4,6,10,1},   {5,7,11,2},   {6,8,12,3},   {7,13},
{4,10,14}, {5,9,11,15},  {6,10,12,16}, {7,11,13,17}, {8,12,18},
{9,15},    {10,16,14,19},{11,17,15,20},{12,18,16,21},{13,17},
           {20,15},      {19,21,16},   {20,17}
}


positions = {
        {3, 1}, {5, 1}, {7, 1},
{1, 3}, {3, 3}, {5, 3}, {7, 3}, {9, 3},
{1, 5}, {3, 5}, {5, 5}, {7, 5}, {9, 5},
{1, 7}, {3, 7}, {5, 7}, {7, 7}, {9, 7},
        {3, 9}, {5, 9}, {7, 9}
}


slices = {
{
    {}, {}, {},
{}, {}, {}, {}, {},
{}, {}, {}, {}, {},
{}, {}, {}, {}, {},
    {}, {}, {}
},
{
    {}, {}, {},
{}, {}, {}, {}, {},
{}, {}, {}, {}, {},
{}, {}, {}, {}, {},
    {}, {}, {}
},
{
    {}, {}, {},
{}, {}, {}, {}, {},
{}, {}, {}, {}, {},
{}, {}, {}, {}, {},
    {}, {}, {}
},
{
    {}, {}, {},
{}, {}, {}, {}, {},
{}, {}, {}, {}, {},
{}, {}, {}, {}, {},
    {}, {}, {}
},
{
    {}, {}, {},
{}, {}, {}, {}, {},
{}, {}, {}, {}, {},
{}, {}, {}, {}, {},
    {}, {}, {}
},
}

term.clear()

for i = 1, 21 do
    term.setCursorPos(positions[i][1], positions[i][2])
    term.setBackgroundColor(colours.white)
    term.write(" ")
    term.setBackgroundColor(colours.black) 
end

function interactLoop()
    while true do
        local event, number, x, y = os.pullEvent("mouse_click")
        term.setCursorPos(10, 1)
        paintNeighbours = false
        k = 0
        for i = 1, #positions do
            term.setCursorPos(positions[i][1], positions[i][2])
            term.setBackgroundColor(colours.white)
            term.write(" ")
            term.setBackgroundColor(colours.black)
            if x == positions[i][1] and y == positions[i][2] then
                paintNeighbours = true
                k = i
                term.setCursorPos(positions[i][1], positions[i][2])
                term.setBackgroundColor(colours.red)
                term.write(" ")
                term.setBackgroundColor(colours.black)
            end
        end
        
        if paintNeighbours then
            for j = 1, #neighbours[k] do
                term.setCursorPos(positions[neighbours[k][j]][1], positions[neighbours[k][j]][2])
                term.setBackgroundColor(colours.green)
                term.write(" ")
                term.setBackgroundColor(colours.black)
            end
        end
    
        sleep(0.08)
    end
end

-- Initial conditions: steady-state at critical (? = 0)
-- Neutron population is set to 1000 (arbitrary units)
for i = 1, #slices[1] do
    slices[1][i][1] = {} -- precursor concentrations
    slices[1][i][2] = 1000.0 -- neutron population
    for j = 1, 6 do
        -- At steady state (dC/dt = 0), C[i] = (??/(?*??)) * n
        slices[1][i][1][j] = (beta_groups[j] / (Lambda * lambda_groups[j])) * slices[1][i][2]
    end
end

time = 0
while true do
    for rod_n = 1, 21 do
        local A = {}
        local b_vec = {}
    
        -- Equation for neutron density:
        A[1] = {}
        A[1][1] = 1 - timestep * ((rho - beta) / Lambda)
        for j = 2, 7 do
            -- Use delayed neutron decay constants for groups 1..6
            A[1][j] = - timestep * lambda_groups[j - 1]
        end
        b_vec[1] = slices[1][rod_n][2] -- basically n
    
        -- Equations for precursor groups
        for i = 1, 6 do
            A[i + 1] = {}
            -- Coupling from neutron density:
            A[i + 1][1] = - timestep * (beta_groups[i] / Lambda)
            for j = 2, 7 do
                if j == i + 1 then
                    A[i + 1][j] = 1 + timestep * lambda_groups[i]
                else
                    A[i + 1][j] = 0
                end
            end
            b_vec[i + 1] = slices[1][rod_n][1][i]
        end
    
        -- Solve the system using Gaussian elimination
        local x = gaussianElimination(A, b_vec)
    
        -- Update state: new neutron density and precursor concentrations
        slices[1][rod_n][2] = x[1] + 6000000
    
        for i = 1, 6 do
            slices[1][rod_n][1][i] = x[i + 1]
        end
    
    end

    time = time + timestep
    term.clear()
    term.setCursorPos(1, 1)

    term.write(slices[1][1][2])
    sleep(timestep)
end
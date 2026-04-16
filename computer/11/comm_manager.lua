function sendPID(controller, line, value)
   local drive = peripheral.wrap("drive_0") 
   local mount = drive.getMountPath()
   local path = mount .. "/PID/" .. controller

   --read all lines and put them in a table
   local lines = {}
   if fs.exists(path) then
      local r = fs.open(path, "r")
      for l in r.readLine do
         table.insert(lines, l)
      end
      r.close()
   end

   --modify the specified line in the table
   lines[line] = value

   --rewrite all lines

   local w = fs.open(path, "w")
   for _, l in ipairs(lines) do
      w.writeLine(l)
   end
   w.close()
end

function getPID(controller, line)
   local drive = peripheral.wrap("drive_0") 
   local mount = drive.getMountPath()
   local path = mount .. "/PID/" .. controller

   local r = fs.open(path, "r")
   local output = "N/A"
   local count = 0

   while true do
      local l = r.readLine()
      if l == nil then break end
      count = count + 1
      if count == line then
         output = l
         break
      end
   end

   r.close()

   return output
end

function sendOutput(name, line, value)
   local drive = peripheral.wrap("drive_0") 
   local mount = drive.getMountPath()
   local path = mount .. "/output/" .. name

   --read all lines and put them in a table
   local lines = {}
   if fs.exists(path) then
      local r = fs.open(path, "r")
      for l in r.readLine do
         table.insert(lines, l)
      end
      r.close()
   end

   --modify the specified line in the table
   lines[line] = value

   --rewrite all lines

   local w = fs.open(path, "w")
   for _, l in ipairs(lines) do
      w.writeLine(l)
   end
   w.close()
end

function getOutput(value, line)
   local drive = peripheral.wrap("drive_0") 
   local mount = drive.getMountPath()
   local path = mount .. "/output/" .. value

   local r = fs.open(path, "r")
   local output = "N/A"
   local count = 0

   while true do
      local l = r.readLine()
      if l == nil then break end
      count = count + 1
      if count == line then
         output = l
         break
      end
   end

   r.close()

   return output
end

function sendInput(name, line, value)
   local drive = peripheral.wrap("drive_0") 
   local mount = drive.getMountPath()
   local path = mount .. "/input/" .. name

   --read all lines and put them in a table
   local lines = {}
   if fs.exists(path) then
      local r = fs.open(path, "r")
      for l in r.readLine do
         table.insert(lines, l)
      end
      r.close()
   end

   --modify the specified line in the table
   lines[line] = value

   --rewrite all lines

   local w = fs.open(path, "w")
   for _, l in ipairs(lines) do
      w.writeLine(l)
   end
   w.close()
end

function getInput(value, line)
   local drive = peripheral.wrap("drive_0") 
   local mount = drive.getMountPath()
   local path = mount .. "/input/" .. value

   local r = fs.open(path, "r")
   local output = "N/A"
   local count = 0

   while true do
      local l = r.readLine()
      if l == nil then break end
      count = count + 1
      if count == line then
         output = l
         break
      end
   end

   r.close()

   return output
end
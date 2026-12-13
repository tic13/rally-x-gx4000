package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
rx.start(function(f)
  if f==150 or f==400 then rx.snap(string.format("%s_%d.png",os.getenv("OUT"),f)) end
  if f>=400 then manager.machine:exit() end
end)

package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local OUTP = os.getenv("OUTP")
rx.start(function(f)
  if f % 6 == 0 and f >= 270 and f <= 400 then rx.snap(string.format("%s%04d.png", OUTP, f)) end
  if f == 1500 then manager.machine:exit() end
end)

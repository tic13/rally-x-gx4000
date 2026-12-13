package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local OUTP = os.getenv("OUTP")
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
rx.start(function(f)
  if f % 40 == 0 and f >= 1300 and f <= 2600 then rx.snap(string.format("%s%04d.png", OUTP, f)) end
  if f == 2600 then manager.machine:exit() end
end)

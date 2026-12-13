package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local OUTP = os.getenv("OUTP")
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
for i = 0, 100 do
  local m = ({0x04, 0x01, 0x04, 0x02, 0x08, 0x02, 0x04, 0x01})[(i % 8) + 1]
  rx.press(":kbrow.9", m, 730 + i * 40, 39)
end
rx.start(function(f)
  if f >= 1300 and f < 1420 then rx.snap(string.format("%s%04d.png", OUTP, f)) end
  if f == 1420 then manager.machine:exit() end
end)

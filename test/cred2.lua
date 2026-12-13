package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local OUTP = os.getenv("OUTP")
rx.press(":kbrow.9", 0x20, 300, 10)
rx.start(function(f)
  if f >= 310 and f < 700 and f % 10 == 0 then rx.snap(string.format("%s%04d_%d_%d.png", OUTP, f, sp:read_u8(0x8020), sp:read_u8(0x8021))) end
  if f == 700 then manager.machine:exit() end
end)

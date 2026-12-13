package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local OUTP = os.getenv("OUTP")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
rx.start(function(f)
  if f >= 600 and f < 1000 and f % 2 == 0 then rx.snap(string.format("%s%04d_%d.png", OUTP, f, sp:read_u8(0x8020))) end
  if f == 1000 then manager.machine:exit() end
end)

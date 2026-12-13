package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local OUTP = os.getenv("OUTP")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
rx.start(function(f)
  if f % 8 == 0 and f >= 60 and f <= 2400 then rx.snap(string.format("%s%04d.png", OUTP, f)) end
  if f % 8 == 0 then print(string.format("f%d st%d g%d", f, sp:read_u8(0x8020), sp:read_u8(0x8021))) end
  if f == 2400 then manager.machine:exit() end
end)

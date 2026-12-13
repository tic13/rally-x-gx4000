package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local OUTP = os.getenv("OUTP")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
rx.start(function(f)
  if f % 15 == 0 and f <= 1200 then
    rx.dump(":maincpu", 0x8000, 0x1000, string.format("%s%04d.bin", OUTP, f))
    rx.snap(string.format("%s%04d.png", OUTP, f))
  end
  if f == 1200 then manager.machine:exit() end
end)

package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local OUTP = os.getenv("OUTP")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local last = -1
rx.start(function(f)
  if f >= 520 and f <= 640 then rx.snap(string.format("%s%04d.png", OUTP, f)) end
  local p = sp:read_u8(0xBBD1)
  if p ~= last then print(string.format("f%d page %d", f, p)); last = p end
  if f == 645 then manager.machine:exit() end
end)

package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local OUTP = os.getenv("OUTP")
rx.press(os.getenv("COINP") or ":P1", tonumber(os.getenv("COINM") or "128"), tonumber(os.getenv("TC") or "400"), 8)
rx.start(function(f)
  if f >= tonumber(os.getenv("TC") or "400") + 80 and f < tonumber(os.getenv("TC") or "400") + 200 and f % 4 == 0 then rx.snap(string.format("%s%04d.png", OUTP, f)) end
  if f == tonumber(os.getenv("TC") or "400") + 200 then manager.machine:exit() end
end)

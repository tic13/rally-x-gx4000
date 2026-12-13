package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local OUTP = os.getenv("OUTP")
rx.press(":kbrow.9", 0x20, 300, 10)
for i = 0, 300 do
  local m = ({0x04, 0x01, 0x04, 0x02, 0x08, 0x02, 0x04, 0x01})[(i % 8) + 1]
  rx.press(":kbrow.9", m, 730 + i * 40, 39)
end
rx.start(function(f)
  if f > 900 and sp:read_u8(0x8020) == 2 and os.getenv("ARM") then sp:write_u8(0xBBF7, 1) end
  if f >= 1800 and f <= 1830 and f % 10 == 0 then rx.snap(string.format("%s%04d.png", OUTP, f)) end
  if f == 1830 then manager.machine:exit() end
end)

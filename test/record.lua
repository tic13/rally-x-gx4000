package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local OUTP = os.getenv("OUTP")
for t = 300, 1200, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
for i = 0, 200 do
  local m = ({0x04, 0x01, 0x04, 0x02, 0x08, 0x02, 0x04, 0x01})[(i % 8) + 1]
  rx.press(":kbrow.9", m, 730 + i * 40, 39)
end
local F0 = tonumber(os.getenv("F0") or "0"); local F1 = tonumber(os.getenv("F1") or "0"); local ST = tonumber(os.getenv("STEP") or "10")
rx.start(function(f)
  if f > 1300 and sp:read_u8(0x8020) == 2 then sp:write_u8(0x82D0, 1) end
  if f >= F0 and f < F1 and f % ST == 0 then rx.snap(string.format("%s%05d_%d.png", OUTP, f, sp:read_u8(0x8020))) end
  if f == F1 then manager.machine:exit() end
end)

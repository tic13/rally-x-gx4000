package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local OUTP = os.getenv("OUTP")
for t = 300, 1200, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
for i = 0, 200 do
  local m = ({0x04, 0x01, 0x04, 0x02, 0x08, 0x02, 0x04, 0x01})[(i % 8) + 1]
  rx.press(":kbrow.9", m, 730 + i * 40, 39)
end
local last = -1; local blue = nil
rx.start(function(f)
  if f == 600 then for i = 0, 5 do sp:write_u8(0x8060 + i, 0x40) end; sp:write_u8(0x8066, 0); sp:write_u8(0x8067, 0) end
  local st = sp:read_u8(0x8020)
  if st ~= last then print(string.format("f%d st%d", f, st)); last = st end
  if f >= tonumber(os.getenv("F0") or "99999") and f < tonumber(os.getenv("F0") or "99999") + 100 then rx.snap(string.format("%s%05d.png", OUTP, f)) end
  if f % 100 == 0 and f > 1500 and not os.getenv("F0") then rx.snap(string.format("%s%05d.png", OUTP, f)) end
  if f == 9000 then manager.machine:exit() end
end)

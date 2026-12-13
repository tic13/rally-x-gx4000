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
  if f > 1300 and sp:read_u8(0x8020) == 2 then
    local p = sp:read_u16(0x8990)
    if sp:read_u8(p) ~= 1 then sp:write_u8(p, 1) end   -- score 1xxxxxxx: beats the record
  end
  local st = sp:read_u8(0x8020)
  if st ~= last then print(string.format("f%d st%d", f, st)); last = st end
  if f >= tonumber(os.getenv("F0") or "99999") and f < tonumber(os.getenv("F0") or "99999") + 100 then rx.snap(string.format("%s%05d.png", OUTP, f)) end
  if f % 4 == 0 and f > 5600 and f < 6500 and not os.getenv("F0") then rx.snap(string.format("%s%05d.png", OUTP, f)) end
  if f == 9000 then manager.machine:exit() end
end)

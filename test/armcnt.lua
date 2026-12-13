package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
for i = 0, 400 do
  local m = ({0x04, 0x01, 0x04, 0x02, 0x08, 0x02, 0x04, 0x01})[(i % 8) + 1]
  rx.press(":kbrow.9", m, 730 + i * 40, 39)
end
local f, n, fr, last, play = 0, 0, 0, -1, 0
T = sp:install_write_tap(0xBBF7, 0xBBF7, "arm", function(off, data, mask)
  if data ~= 0 and sp:read_u8(0x8020) == 2 then n = n + 1; if f ~= last then fr = fr + 1; last = f end end
end)
rx.start(function(x)
  f = x
  if x == 100 then sp:write_u8(0xBB8C, 3); sp:write_u8(0xBB8D, 1) end
  if x > 700 and sp:read_u8(0x8020) == 2 then play = play + 1 end
  if x == 7000 then print(string.format("ARMC play %d frames_with_arm %d sets %d", play, fr, n)); manager.machine:exit() end
end)

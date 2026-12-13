package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local OUTP = os.getenv("OUTP")
local t = 1500
rx.press(":kbrow.3", 0x08, t, 6)
for k = 1, 6 do rx.press(":kbrow.9", 0x02, t + 10 + k * 12, 6) end
rx.press(":kbrow.9", 0x08, t + 100, 6)
rx.press(":kbrow.9", 0x10, t + 130, 120)
local seq = {0x01,0x01,0x02,0x02,0x02,0x02,0x02,0x02,0x02,0x08,0x04,0x04,0x04,0x04,0x04,0x04}
for k, m in ipairs(seq) do rx.press(":kbrow.9", m, t + 140 + k * 6, 3) end
rx.at(t + 300, function() rx.snap(OUTP .. "lang_en.png") end)
rx.press(":kbrow.3", 0x08, t + 320, 6)
rx.at(t + 400, function() rx.snap(OUTP .. "play.png") end)
rx.start(function(f) if f == t + 420 then
  local sp = manager.machine.devices[":maincpu"].spaces["program"]
  print(string.format("LANG %d PDMA %02x", sp:read_u8(0xBB8B), sp:read_u8(0xBBC5)))
  manager.machine:exit() end end)

package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local OUTP = os.getenv("OUTP")
local t = 1500
rx.press(":kbrow.3", 0x08, t, 6)
rx.at(t + 60, function() rx.snap(OUTP .. "lang_es.png") end)
for k = 1, 6 do rx.press(":kbrow.9", 0x02, t + 70 + k * 12, 6) end
rx.press(":kbrow.9", 0x08, t + 170, 6)
rx.at(t + 220, function() rx.snap(OUTP .. "lang_en.png") end)
rx.start(function(f) if f == t + 240 then manager.machine:exit() end end)

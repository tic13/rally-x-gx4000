package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local OUTP = os.getenv("OUTP")
local t = 600
rx.press(":kbrow.3", 0x08, t, 6)
local k = t + 30
for i = 1, 5 do rx.press(":kbrow.9", 0x02, k, 6); k = k + 15 end
rx.press(":kbrow.9", 0x08, k, 6); k = k + 15          -- ARRANQUE -> ORIGINAL
for i = 1, 6 do rx.press(":kbrow.9", 0x02, k, 6); k = k + 15 end
rx.at(k, function() rx.snap(OUTP .. "menu.png") end)
rx.press(":kbrow.9", 0x10, k + 5, 6)                  -- fire: REINICIAR
for f = k + 20, k + 800, 40 do rx.at(f, function() rx.snap(string.format("%s%04d.png", OUTP, f)) end) end
rx.at(k + 820, function() manager.machine:exit() end)
rx.start()

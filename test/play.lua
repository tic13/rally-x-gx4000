package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local out = "/home/claude/rx/test/out/"
rx.press(":kbrow.9", 0x20, 300, 10)
rx.press(":kbrow.9", 0x01, 600, 120)
rx.press(":kbrow.9", 0x08, 720, 120)
rx.press(":kbrow.9", 0x10, 760, 10)
rx.press(":kbrow.9", 0x02, 840, 120)
rx.press(":kbrow.9", 0x10, 860, 10)
rx.press(":kbrow.9", 0x04, 960, 120)
for f = 700, 1060, 24 do rx.at(f, function() rx.snap(out .. string.format("play_%04d.png", f)) end) end
rx.at(1061, function() manager.machine:exit() end)
rx.start()

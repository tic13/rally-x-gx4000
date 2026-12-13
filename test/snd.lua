package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local cpc = emu.romname() == "gx4000"
if cpc then rx.press(":kbrow.9", 0x20, 300, 10) rx.press(":kbrow.9", 0x01, 600, 300)
else rx.press(":P1", 0x80, 700, 5) rx.press(":P1", 0x40, 760, 5) rx.press(":P1", 0x20, 1000, 300) end
rx.at(1500, function() manager.machine:exit() end)
rx.start()

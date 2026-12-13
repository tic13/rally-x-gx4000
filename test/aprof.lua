package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
rx.press(":P1", 0x80, 900, 5)
rx.press(":P1", 0x40, 960, 5)
rx.press(":P1", 0x20, 1320, 300)
rx.at(1500, function() manager.machine.debugger:command("trace /home/claude/mamecfg/atrace.log,0,noloop") end)
rx.at(1560, function() manager.machine.debugger:command("trace off") manager.machine:exit() end)
rx.start()

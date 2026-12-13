package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
rx.press(":kbrow.9", 0x20, 300, 10)
rx.press(":kbrow.9", 0x01, 600, 150)
rx.at(800, function() manager.machine.debugger:command("trace /home/claude/mamecfg/trace.log,0,noloop") end)
rx.at(850, function() manager.machine.debugger:command("trace off") manager.machine:exit() end)
rx.start()

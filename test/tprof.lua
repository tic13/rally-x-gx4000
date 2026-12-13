-- tprof.lua: instruction trace of TF frames of play (gx4000), file in env TRACE
package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local T0 = tonumber(os.getenv("T0") or "1000"); local TF = tonumber(os.getenv("TF") or "200")
rx.press(":kbrow.9", 0x20, 300, 10)
rx.press(":kbrow.9", 0x01, 600, 120)
local dirs = {0x01, 0x08, 0x02, 0x04, 0x01, 0x04, 0x02, 0x08}
for i = 0, 40 do rx.press(":kbrow.9", dirs[i % 8 + 1], 730 + i * 45, 40) end
rx.at(T0, function() manager.machine.debugger:command("trace " .. os.getenv("TRACE") .. ",0,noloop") end)
rx.at(T0 + TF, function() rx.snap("/home/claude/rx/test/out/tprof.png"); manager.machine.debugger:command("trace off") manager.machine:exit() end)
rx.start()

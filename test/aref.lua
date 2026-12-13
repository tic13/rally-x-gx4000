-- aref.lua: trace TF frames of arcade play (rallyx/nrallyx drivers) to count main-loop passes
package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local T0 = tonumber(os.getenv("T0") or "1500"); local TF = tonumber(os.getenv("TF") or "240")
rx.press(":P1", 0x80, 900, 5)
rx.press(":P1", 0x40, 960, 5)
local dirs = {0x01, 0x08, 0x02, 0x04}
for i = 0, 30 do rx.press(":P1", ({0x04, 0x08, 0x02, 0x01})[i % 4 + 1] , 1100 + i * 40, 30) end
rx.at(T0, function() manager.machine.debugger:command("trace " .. os.getenv("TRACE") .. ",0,noloop") end)
rx.at(T0 + TF, function() rx.snap("/home/claude/rx/test/out/aref.png"); manager.machine.debugger:command("trace off") manager.machine:exit() end)
rx.start()

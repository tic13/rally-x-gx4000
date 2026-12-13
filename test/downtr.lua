package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
rx.press(":kbrow.9", 0x20, 300, 10)
rx.press(":kbrow.9", 0x01, 600, 120)
local seq = {0x02, 0x02, 0x04, 0x01, 0x01, 0x08, 0x02, 0x01}
for i = 0, 40 do rx.press(":kbrow.9", seq[i % 8 + 1], 730 + i * 45, 44) end
rx.at(900, function() manager.machine.debugger:command("trace " .. os.getenv("TRACE") .. ",0,noloop") end)
rx.at(tonumber(os.getenv("TEND") or "1300"), function() manager.machine.debugger:command("trace off") manager.machine:exit() end)
rx.start()

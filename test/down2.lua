-- down.lua: start a game, drive mostly down, snapshot every frame from F0 for N frames (env OUTP prefix)
package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local F0 = tonumber(os.getenv("F0") or "1100"); local N = tonumber(os.getenv("NF") or "80")
local OUTP = os.getenv("OUTP")
rx.press(":kbrow.9", 0x20, 300, 10)
rx.press(":kbrow.9", 0x01, 600, 120)
local seq = {0x02, 0x02, 0x04, 0x01, 0x01, 0x08, 0x02, 0x01}
for i = 0, 40 do rx.press(":kbrow.9", seq[i % 8 + 1], 730 + i * 45, 44) end
for f = F0, F0 + N - 1 do rx.at(f, function() rx.snap(string.format("%s%04d.png", OUTP, f)) end) end
rx.at(F0 + N, function() manager.machine:exit() end)
rx.start()

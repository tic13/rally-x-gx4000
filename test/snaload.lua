-- snaload.lua: after the snapshot, at the arcade main loop load the new engine blocks (debugger 'load'),
-- then snapshot every frame from F0 for NF frames
package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local F0 = tonumber(os.getenv("F0") or "5"); local N = tonumber(os.getenv("NF") or "40")
local OUTP = os.getenv("OUTP"); local ENG = os.getenv("ENG")
rx.at(2, function()
  if ENG and ENG ~= "" then
    manager.machine.debugger:command("bpset 0C2C,1,{" .. ENG .. "bpclear;g}")
  end
end)
for f = F0, F0 + N - 1 do rx.at(f, function() rx.snap(string.format("%s%04d.png", OUTP, f)) end) end
rx.at(F0 + N, function() manager.machine:exit() end)
rx.start()

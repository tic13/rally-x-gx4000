package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local cpu = manager.machine.devices[":maincpu"]
local sp = cpu.spaces["program"]
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
rx.start(function(f)
  if f>=1130 and f<=1190 and f%6==0 then rx.snap(string.format("/tmp/ez_%04d.png",f)) end
  if f>1190 then manager.machine:exit() end
end)

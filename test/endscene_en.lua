package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local cpu = manager.machine.devices[":maincpu"]
local sp = cpu.spaces["program"]
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
local last=-1
rx.start(function(f)
  if f>40 then sp:write_u8(0xBB8B,1) end
  local e=sp:read_u8(0xBBB8)
  if e~=last then print('F',f,'END',e,'st',sp:read_u8(0x8020)); last=e end
  if f%50==0 and f>=600 and f<=1500 then rx.snap(string.format("/tmp/es_%04d.png",f)) end
  if f>1500 then manager.machine:exit() end
end)

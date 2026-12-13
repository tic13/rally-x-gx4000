package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
local last=-1
rx.start(function(f)
  if f>40 then sp:write_u8(0xBBB9,1) end
  local k=sp:read_u8(0x8020)*100+sp:read_u8(0xBBB8)
  if k~=last then print(string.format("f%d st%d lap%d",f,k//100,k%100)); last=k end
  if f==500 or f==900 then rx.snap(string.format("/tmp/lp_%04d.png",f)) end
  if f>900 then manager.machine:exit() end
end)

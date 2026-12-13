package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
for t = 300, 3000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
local last=""
rx.start(function(f)
  local p=sp:read_u16(0x8990)
  local s="" for i=0,7 do s=s..string.format("%02X ",sp:read_u8(p+i)) end
  if f>100 and s~=last then print(f,string.format("%04X",p),s); last=s end
  if f>1400 then manager.machine:exit() end
end)

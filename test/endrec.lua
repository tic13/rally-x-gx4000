package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
local last=-1
local function hs() local s="" for a=0xBBC6,0xBBCD do s=s..string.format("%02X ",sp:read_u8(a)) end return s end
rx.start(function(f)
  if f>40 then
    local p = sp:read_u16(0x8990)
    for i=0,5 do sp:write_u8(p+i, 9) end
  end
  if sp:read_u8(0xBBB8)==1 and sp:read_u8(0x8020)==3 then sp:write_u8(0x82D0,1) end
  local k=sp:read_u8(0x8020)*10+sp:read_u8(0xBBB8)
  if k~=last then print(string.format("f%d st%d end%d rec%d hs %s",f,k//10,k%10,sp:read_u8(0x82D0),hs())); last=k end
  if f%25==0 and f>=700 and f<=1300 then rx.snap(string.format("/tmp/er_%04d.png",f)) end
  if f>1300 then manager.machine:exit() end
end)

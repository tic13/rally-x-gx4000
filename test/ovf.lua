package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
for t = 300, 3000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
for i = 0, 300 do
  local m = ({0x04, 0x01, 0x04, 0x02, 0x08, 0x02, 0x04, 0x01})[(i % 8) + 1]
  rx.press(":kbrow.9", m, 730 + i * 40, 39)
end
local armed=false
local function sc() local p=sp:read_u16(0x8990); local s="" for i=0,7 do s=s..string.format("%02X ",sp:read_u8(p+i)) end return s end
local last=""
rx.start(function(f)
  if f>40 then sp:write_u8(0xBB8C,1) end
  if f>600 and not armed and sp:read_u8(0x8020)==2 then
    local p=sp:read_u16(0x8990)
    for i=0,7 do sp:write_u8(p+i,9) end
    armed=true; print("armed",f)
  end
  if armed then local s=sc(); if s~=last then print(f,s,"st",sp:read_u8(0x8020)); last=s end end
  if f%100==0 and f>=800 and f<=4000 then rx.snap(string.format("/tmp/ov_%04d.png",f)) end
  if f>4000 then manager.machine:exit() end
end)

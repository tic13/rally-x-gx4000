package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
for t = 300, 3000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
local function add(p)  -- the ROM's $210F routine
  local l=p+2
  while true do
    local a=(sp:read_u8(l)+1)&0x0F
    sp:write_u8(l,a)
    if a<10 then return end
    a=a-10
    sp:write_u8(l,a)
    local lo=l&0xFF
    lo=((lo|8)-1)&0xFF; lo=lo&0xF7
    l=(l&0xFF00)|lo
  end
end
local function show(p) local s="" for i=0,7 do s=s..string.format("%02X ",sp:read_u8(p+i)) end return s end
local armed=false; local n=0
rx.start(function(f)
  if f>700 and not armed and sp:read_u8(0x8020)==2 then
    local p=sp:read_u16(0x8990)
    for _,o in ipairs({2,1,0,7,6,5}) do sp:write_u8(p+o,9) end
    sp:write_u8(p+4,9); sp:write_u8(p+3,0x30)
    armed=true; print("armed",f,show(p))
  end
  if armed and f%20==0 and n<60 then
    local p=sp:read_u16(0x8990)
    add(p); n=n+1
    print(f,n,show(p),"HI",show(0x8060),"PERS",show(0xBBC6),"st",sp:read_u8(0x8020))
    if n==14 or n==20 or n==44 then rx.snap(string.format("/tmp/ov4_%02d.png",n)) end
  end
  if n>=45 or f>3000 then manager.machine:exit() end
end)

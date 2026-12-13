package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
for t = 300, 1500, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
local CH = tonumber(os.getenv("CH") or "0")
local function hx(a) local s="" for i=0,7 do s=s..string.format("%02X ",sp:read_u8(a+i)) end return s end
local last=-1
rx.start(function(f)
  if f>40 and f<1300 then
    sp:write_u8(0xBB8C,CH)
  end
  if f>320 and f<1300 and sp:read_u8(0x8020)>=2 then
    for i,v in ipairs({0,0,0,0x30,0x40,0x40,0x40,0x09}) do sp:write_u8(0x8060+i-1,v) end  -- record 90000 in the game RAM
  end
  local st=sp:read_u8(0x8020)
  if st~=last then print(f,"st",st,"RAM",hx(0x8060),"PERSIST",hx(0xBBC6),"TAINT",sp:read_u8(0xBBBD)); last=st end
  if f==1300 then print("END",hx(0x8060),hx(0xBBC6),sp:read_u8(0xBBBD)); manager.machine:exit() end
end)

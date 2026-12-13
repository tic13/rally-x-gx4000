package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
rx.press(":kbrow.9", 0x20, 300, 8); rx.press(":kbrow.9", 0x20, 340, 8)
for i = 0, 400 do
  local m = ({0x04, 0x01, 0x08, 0x02, 0x08, 0x01, 0x04, 0x02})[(i % 8) + 1]
  rx.press(":kbrow.9", m, 760 + i * 30, 29)
end
local function hx(a) local s="" for i=0,7 do s=s..string.format("%02X ",sp:read_u8(a+i)) end return s end
local last=""; local armed=false
rx.start(function(f)
  if not armed and f>620 and sp:read_u8(0x8020)==2 then
    local p=sp:read_u16(0x8990)
    for i,v in ipairs({9,9,5,0x30,9,9,9,9}) do sp:write_u8(p+i-1,v) end  -- 99999950
    armed=true
  end
  if f>300 then
    local p=sp:read_u16(0x8990)
    local s=hx(p).."| HI "..hx(0x8060).." P "..hx(0xBBC6).." st "..sp:read_u8(0x8020)
    if s~=last then print(f,s); last=s end
  end
  if f>3000 then manager.machine:exit() end
end)

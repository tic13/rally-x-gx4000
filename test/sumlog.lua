package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
rx.start(function(f)
  if f==1501 then local p = sp:read_u8(0x8994) + 256 * sp:read_u8(0x8995); sp:write_u8(p+1, sp:read_u8(p+1) ~ 1) end
  if f == 100 then sp:write_u8(0xBB8C, 3); sp:write_u8(0xBB8D, 1) end
  if f>1495 and f%7==0 and f<1700 then
    local p = sp:read_u8(0x8994) + 256 * sp:read_u8(0x8995)
    local s=0; local t={}
    for i=0,19 do local v=sp:read_u8(p+i); s=s+v; t[#t+1]=string.format("%02x",v) end
    print(f, string.format("st %d 8250 %d ptr %04x sum %02x FL %02x dirty %d attr80 %02x", sp:read_u8(0x8020), sp:read_u8(0x8250), p, s&255, sp:read_u8(0xBBB4), sp:read_u8(0xBBF8), sp:read_u8(0xB900+80)), table.concat(t))
  end
  if f>1700 then manager.machine:exit() end
end)

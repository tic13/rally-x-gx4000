package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local cpu = manager.machine.devices[":maincpu"]
local sp = cpu.spaces["program"]
rx.press(":kbrow.6", 0x10, 300, 6)
local h={}
sp:install_write_tap(0xA1F0,0xA1F0,"p2",function(off,data,mask) local k=string.format('%02X',data); h[k]=(h[k] or 0)+1 end)
local h1={}
sp:install_write_tap(0xA000,0xA000,"p1",function(off,data,mask) local k=string.format('%02X',data); h1[k]=(h1[k] or 0)+1 end)
rx.start(function(f)
  if f%200==0 and f<=2400 then print('T',f,'st',sp:read_u8(0x8020),sp:read_u8(0x8021),'players?',sp:read_u8(0x8003),sp:read_u8(0x8004),sp:read_u8(0x8005)) end
  if f==2400 then
    local t={} for k,v in pairs(h) do t[#t+1]='P2:'..k..'x'..v end
    for k,v in pairs(h1) do t[#t+1]='P1:'..k..'x'..v end
    table.sort(t); print('H',table.concat(t,' '))
    -- credit/lives vars scan
    manager.machine:exit()
  end
end)

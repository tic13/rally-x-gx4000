local sp = manager.machine.devices[":maincpu"].spaces["program"]
local f=0 local z={}
local A={busy=0xBC29,retry=0xBC2A,go=0xBC2B,ok=0xBC2C,skip=0xBC2D}
emu.register_frame_done(function() f=f+1
 if f==400 then for k,a in pairs(A) do z[k]=sp:read_u8(a) end end
 if f==900 then local t={} for k,a in pairs(A) do t[#t+1]=k.."="..((sp:read_u8(a)-z[k])&255) end print(table.concat(t," ")) manager.machine:exit() end end)

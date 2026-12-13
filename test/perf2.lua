local sp = manager.machine.devices[":maincpu"].spaces["program"]
local f=0
emu.register_frame_done(function() f=f+1
 if f==400 then a0=sp:read_u8(0xBC2A) b0=sp:read_u8(0xBC2B) end
 if f==900 then print("retry",(sp:read_u8(0xBC2A)-a0)&255,"go",(sp:read_u8(0xBC2B)-b0)&255) manager.machine:exit() end end)

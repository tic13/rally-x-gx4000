local cpu = manager.machine.devices[":maincpu"]
local sp = cpu.spaces["program"]
local n=0
emu.register_frame_done(function()
  n=n+1
  if n==100 then
    print(string.format("I=%02X IM? vec=%04X ivr=%02X pri=%02X", cpu.state["I"].value, sp:read_u16(0xBFFE), sp:read_u8(0x6805), sp:read_u8(0x6800)))
    local t={} for a=0xA200,0xA21F do t[#t+1]=string.format("%02X",sp:read_u8(a)) end print(table.concat(t," "))
    manager.machine:exit()
  end
end)

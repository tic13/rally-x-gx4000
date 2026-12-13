local done=false
emu.register_frame_done(function()
  if done then return end
  done=true
  for tag, port in pairs(manager.machine.ioport.ports) do
    local s = tag .. ":"
    for name, fld in pairs(port.fields) do s = s .. string.format(" [%s %x]", name, fld.mask) end
    print(s)
  end
  manager.machine:exit()
end)

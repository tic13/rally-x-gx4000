local out = "/home/claude/rx/test/out/"
local cpu = manager.machine.devices[":maincpu"]
local port = manager.machine.ioport.ports[":kbrow.9"]
local fields = {}
for _, fl in pairs(port.fields) do fields[fl.mask] = fl end
local dirs = {0x01, 0x02, 0x04, 0x08}
local f, cur = 0, nil
math.randomseed(7)
emu.register_frame_done(function()
  f = f + 1
  if f % 400 == 300 then fields[0x20]:set_value(1) end
  if f % 400 == 310 then fields[0x20]:clear_value() end
  if f % 40 == 0 then
    if cur then fields[cur]:clear_value() end
    cur = dirs[math.random(4)]
    fields[cur]:set_value(1)
  end
  if f % 50 == 25 then fields[0x10]:set_value(1) end
  if f % 50 == 30 then fields[0x10]:clear_value() end
  if f % 250 == 0 then
    for _, s in pairs(manager.machine.screens) do s:snapshot(out .. string.format("soak_%05d.png", f)) end
    print(f, string.format("PC=%04X", cpu.state["PC"].value))
  end
  if f == 6000 then manager.machine:exit() end
end)

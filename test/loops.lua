local sp = manager.machine.devices[":maincpu"].spaces["program"]
local cpc = emu.romname() == "gx4000"
local fps = cpc and 50 or 60
local n, irq = 0, 0
local counting = false
TAPS = {}
TAPS[1] = sp:install_read_tap(0x8022, 0x8022, "ml", function(o, d, m) if counting then n = n + 1 end end)
TAPS[2] = sp:install_write_tap(0xA181, 0xA181, "irq", function(o, d, m) if counting then irq = irq + 0.5 end end)
local f = 0
local function setin(on, mask)
  local port = manager.machine.ioport.ports[cpc and ":kbrow.9" or ":P1"]
  for _, fl in pairs(port.fields) do if fl.mask == mask then if on then fl:set_value(1) else fl:clear_value() end end end
end
emu.register_frame_done(function()
  f = f + 1
  local t = f / fps
  if not cpc and f == 15*fps then setin(true, 0x80) end
  if not cpc and f == 15*fps+5 then setin(false, 0x80) end
  if f == 16*fps then setin(true, cpc and 0x20 or 0x40) end
  if f == 16*fps+10 then setin(false, cpc and 0x20 or 0x40) end
  if f == 24*fps then counting = true end
  if f == 34*fps then
    print(emu.romname() .. string.format(": main loop %.1f/s, arcade irq %.1f/s", n/10, irq/10))
    manager.machine:exit()
  end
end)

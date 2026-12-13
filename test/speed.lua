-- measure player car scroll speed (px per emulated second) while holding a direction
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local sys = emu.romname()
local cpc = (sys == "gx4000")
local f, acc, lastx, lasty = 0, 0, nil, nil
local fps = cpc and 50 or 60
local function setin(on, mask)
  local port = manager.machine.ioport.ports[cpc and ":kbrow.9" or ":P1"]
  for _, fl in pairs(port.fields) do if fl.mask == mask then if on then fl:set_value(1) else fl:clear_value() end end end
end
local START = cpc and 0x20 or 0x40
local UP = cpc and 0x01 or 0x20
local RIGHT = cpc and 0x08 or 0x08
emu.register_frame_done(function()
  f = f + 1
  local t = f / fps
  if not cpc and t == 15 then setin(true, 0x80) end
  if not cpc and f == 15*fps+5 then setin(false, 0x80) end
  if t == 16 then setin(true, START) end
  if f == 16*fps+10 then setin(false, START) end
  if t == 22 then setin(true, UP) end
  local x, y = sp:read_u8(0x804d), sp:read_u8(0x804f)
  if f > 24*fps and f <= 34*fps then
    acc = acc + math.abs(((x - lastx + 128) & 255) - 128) + math.abs(((y - lasty + 128) & 255) - 128)
  end
  if f == 28*fps then setin(false, UP) setin(true, RIGHT) end
  lastx, lasty = x, y
  if f == 34*fps then print(sys .. string.format(": %.1f px/s", acc/10)) manager.machine:exit() end
end)

local sp = manager.machine.devices[":maincpu"].spaces["program"]
local n, last, f = 0, 0, 0
emu.register_frame_done(function()
  f = f + 1
  local c = sp:read_u8(0x824d)
  if f > 400 then n = n + ((c - last) & 255) end
  last = c
  if f == 1400 then print("arcade: irqs in 1000 frames (60Hz) "..n) manager.machine:exit() end
end)

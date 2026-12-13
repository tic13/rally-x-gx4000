package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
rx.press(":kbrow.3", 0x08, 400, 6)
for i=0,0 do rx.press(":kbrow.9", 0x02, 460+i*12, 4) end   -- down x10

rx.start(function(f)
  if f>40 and os.getenv('EN')=='1' then sp:write_u8(0xBB8B,1) end
  if f==450 or f==700 then rx.snap(string.format(os.getenv("OUT").."_%d.png",f)) end
  if f==700 then print("LOOP",sp:read_u8(0xBBB9)) end
  if f>710 then manager.machine:exit() end
end)

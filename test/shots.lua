package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local G = os.getenv("G")
local PLAY = os.getenv("PLAY")=="1"
if PLAY then
  rx.press(":kbrow.9", 0x20, 300, 8)
  rx.press(":kbrow.9", 0x20, 340, 8)
  for i = 0, 400 do
    local m = ({0x04, 0x01, 0x08, 0x02, 0x08, 0x01, 0x04, 0x02})[(i % 8) + 1]
    rx.press(":kbrow.9", m, 760 + i * 30, 29)
    if i % 13 == 5 then rx.press(":kbrow.9", 0x20, 760 + i*30, 3) end
  end
end
rx.start(function(f)
  if f>40 and PLAY then sp:write_u8(0xBB8C,1) end
  if f%25==0 and f>=100 then rx.snap(string.format("/tmp/man/%s_%s_%05d.png",G,PLAY and "p" or "a",f)) end
  if f>=tonumber(os.getenv("END") or "3000") then manager.machine:exit() end
end)

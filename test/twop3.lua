package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local cpu = manager.machine.devices[":maincpu"]
local sp = cpu.spaces["program"]
rx.press(":kbrow.6", 0x10, 300, 6)
local SEQ=tonumber(os.getenv("SEQ"),16)
local out={}
rx.start(function(f)
  if f>=298 and f<=380 then out[#out+1]=string.format('%d:%02X/%02X/%02X/%d',f,sp:read_u8(SEQ),sp:read_u8(0xA1F0),sp:read_u8(0xA000),sp:read_u8(0x8020)) end
  if f==380 then print('Q',table.concat(out,' ')); manager.machine:exit() end
end)

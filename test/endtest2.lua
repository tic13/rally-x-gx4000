package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local cpu = manager.machine.devices[":maincpu"]
local sp = cpu.spaces["program"]
local PCADDR = tonumber(os.getenv("PCADDR"), 16)
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
local jumped=false
cpu.debug:bpset(tonumber(os.getenv('BPA'),16),'','logerror "HIT ch_round\\n"; g')
cpu.debug:bpset(tonumber(os.getenv('BPB'),16),'','logerror "HIT ch_end\\n"; g')
local log={}
rx.start(function(f)
  if f == 100 then sp:write_u8(0xBB8C, 3) end
  if f>1200 and not jumped and sp:read_u8(0x8020)==2 then
    local p = sp:read_u8(0x898A) + 256 * sp:read_u8(0x898B)
    sp:write_u8(p, 255)
    -- score above record: raise the score bytes? (flag via the game: set #82D0 later)
    cpu.state["PC"].value = PCADDR
    jumped=f; print('JUMP',f)
  end
  if jumped and ((f-jumped)%100==0 or f-jumped<8) and f-jumped<=1800 then
    print('E',f-jumped,'st',sp:read_u8(0x8020),sp:read_u8(0x8021),'end',sp:read_u8(0xBBB8),'rec',sp:read_u8(0x82D0))
  end
  if jumped and f-jumped>1800 then manager.machine:exit() end
end)

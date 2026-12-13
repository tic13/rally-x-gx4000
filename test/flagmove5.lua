package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local OUTP = os.getenv("OUTP")
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
for i = 0, 400 do
  local pat = os.getenv('PAT') == '2' and {0x01, 0x01, 0x08, 0x02, 0x04, 0x01, 0x08, 0x08, 0x02, 0x04} or {0x04, 0x01, 0x04, 0x02, 0x08, 0x02, 0x04, 0x01}
  local m = pat[(i % #pat) + 1]
  rx.press(":kbrow.9", m, 730 + i * 40, 39)
end
local bad, tot, shots = 0, 0, 0
local function pix(x, y)
  local a = 0x4000 + ((((y >> 4) & 3) * 2 + ((x >> 4) & 1)) << 8) + ((y & 15) << 4) + (x & 15)
  return sp:read_u8(a)
end
local done=false
local cpu = manager.machine.devices[":maincpu"]
local cnt={}
T1 = sp:install_write_tap(0xBBF8, 0xBBF8, "w1", function(off, data, mask)
  if done and data==0 then local k=string.format('%04X r%d c%d code%02X attr%02X',cpu.state["PC"].value,sp:read_u8(0xBC9F),sp:read_u8(0xBCA3),sp:read_u8(0xBCA4),sp:read_u8(0xBCA5)); cnt[k]=(cnt[k] or 0)+1 end
end)
rx.start(function(f)
  if f == 100 then sp:write_u8(0xBB8C, 3); sp:write_u8(0xBB8D, 1) end
  local st=sp:read_u8(0x8020)
  if f > 1500 and st == 2 and not done and sp:read_u8(0x8250)==0 and sp:read_u8(0xBBF8)==0 then
    local p = sp:read_u8(0x8994) + 256 * sp:read_u8(0x8995)
    local y = sp:read_u8(p+1)
    sp:write_u8(p+1, y ~ 1)
    print(string.format("MOVED f%d flag0 y %d -> %d", f, y, y ~ 1))
    done=f
  end
  if done and f%100==0 and f<done+1500 then local p = sp:read_u8(0x8994) + 256 * sp:read_u8(0x8995); local q=0; for i=0,19 do q=q+sp:read_u8(p+i) end; print('D',f,'sum',q&255,'FL',sp:read_u8(0xBBB4),'dirty',sp:read_u8(0xBBF8),'late',sp:read_u8(0xBBF9),'8250',sp:read_u8(0x8250),'st',sp:read_u8(0x8020)) end
  if done and f >= done + 300 then
    local p = sp:read_u8(0x8994) + 256 * sp:read_u8(0x8995)
    local want = {}
    for i = 0, 9 do
      local x, y = sp:read_u8(p + 2 * i), sp:read_u8(p + 2 * i + 1)
      if (x & 0xFE) < 32 and y < 56 then want[(x & 0xFE) + 64 * y] = true end
    end
    local extra, miss = {}, {}
    for y = 0, 55 do for x = 0, 31 do
      local v = pix(x, y)
      if v == 3 and not want[x - (x & 1) + 64 * y] then extra[#extra + 1] = x .. "," .. y end
    end end
    for k in pairs(want) do local x, y = k % 64, k // 64; if pix(x, y) ~= 3 then miss[#miss + 1] = x .. "," .. y end end
    print(string.format("RESULT dirty %d extra[%s] miss[%s]", sp:read_u8(0xBBF8), table.concat(extra, " "), table.concat(miss, " ")))
    manager.machine:exit()
  end
  if done and f==done+250 then for k,v in pairs(cnt) do print('SET',k,v) end manager.machine:exit() end
  if f > 6000 then print("NOGAME"); manager.machine:exit() end
end)

-- sprdiff.lua: call the engine's update_sprites (gx4000) with random arcade sprite slots; log its writes
local OUT = io.open(os.getenv("SDOUT"), "w")
local ENTRY = tonumber(os.getenv("SDENTRY")); local N = tonumber(os.getenv("SDN") or "2000")
local cpu = manager.machine.devices[":maincpu"]
local sp = cpu.spaces["program"]
local cur = nil
local function cb(off, data, mask)
  if cur and not (off >= 0xBF00) then cur[#cur + 1] = string.format("%04X=%02X", off, data) end
end
SD_T1 = sp:install_write_tap(0x4000, 0x7fff, "sd1", cb)
SD_T2 = sp:install_write_tap(0xB800, 0xBFFF, "sd2", cb)
math.randomseed(777)
local rnd = math.random
local STUB = 0xBBF0
local frame, n, waiting, wait = 0, 0, false, 0
local function st(k) return cpu.state[k].value end
local function setst(k, v) cpu.state[k].value = v end
local function setup()
  n = n + 1
  for i = 0, 5 do
    local cf, x, y, c = rnd(0, 255), rnd(0, 255), rnd(0, 255), rnd(0, 255)
    if rnd(100) <= 30 then y = rnd(220, 232) end
    sp:write_u8(0x8014 + 2 * i, cf); sp:write_u8(0x8015 + 2 * i, x)
    sp:write_u8(0x8814 + 2 * i, y); sp:write_u8(0x8815 + 2 * i, c)
    if rnd(100) <= 60 then sp:write_u8(0xBC7E + 2 * i, cf); sp:write_u8(0xBC7F + 2 * i, c & 0x3F)
    else sp:write_u8(0xBC7E + 2 * i, rnd(0, 255)); sp:write_u8(0xBC7F + 2 * i, rnd(0, 255)) end
  end
  sp:write_u8(0x8C00, (rnd(100) <= 15) and 0x20 or 0); sp:write_u8(0x8E10, (rnd(100) <= 50) and 0x20 or 0)
  sp:write_u8(STUB, 0xCD); sp:write_u8(STUB + 1, ENTRY & 0xFF); sp:write_u8(STUB + 2, ENTRY >> 8)
  sp:write_u8(STUB + 3, 0x18); sp:write_u8(STUB + 4, 0xFE)
  setst("IFF1", 0); setst("IFF2", 0); setst("SP", 0xBF80); setst("PC", STUB)
  cur = {}; waiting, wait = true, 0
end
emu.register_frame_done(function()
  frame = frame + 1
  if frame < 400 then return end
  if waiting then
    local pc = st("PC")
    if pc < STUB + 3 or pc > STUB + 5 then
      wait = wait + 1
      if wait > 30 then OUT:write(n .. " TIMEOUT " .. string.format("%04X", pc) .. "\n"); OUT:close(); manager.machine:exit() end
      return
    end
    local w = cur; cur = nil
    local nx = {}
    for a = 0xBC16, 0xBC55 do nx[#nx + 1] = string.format("%02X", sp:read_u8(a)) end
    OUT:write(n .. " next=" .. table.concat(nx) .. " n=" .. #w .. " " .. table.concat(w, " ") .. "\n")
    waiting = false
  end
  if n >= N then OUT:close(); manager.machine:exit(); return end
  setup()
end)

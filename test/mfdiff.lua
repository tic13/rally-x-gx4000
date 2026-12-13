-- mfdiff.lua: differential test of the map row/column writers (original ROM vs mapfast).
-- env: MFPASS=orig|new  MFPATCH=<lua table of {addr,byte}>  MFOUT=<file>  MFROW MFCOL (addresses) MFN
local PASS = os.getenv("MFPASS")
local OUT = io.open(os.getenv("MFOUT"), "w")
local ROW = tonumber(os.getenv("MFROW")); local COL = tonumber(os.getenv("MFCOL"))
local N = tonumber(os.getenv("MFN") or "2000")
local cpu = manager.machine.devices[":maincpu"]
local sp = cpu.spaces["program"]
local reg = manager.machine.memory.regions[":maincpu"]
if PASS == "new" then
  for _, p in ipairs(dofile(os.getenv("MFPATCH"))) do reg:write_u8(p[1], p[2]) end
end
local cur = nil
MF_TAP = sp:install_write_tap(0x8000, 0x9fff, "mf", function(off, data, mask)
  if cur and not (off >= 0x8300 and off < 0x8400) and off ~= 0x8056 and off ~= 0x8057 then cur[#cur + 1] = string.format("%04X=%02X", off, data) end
end)
local STUB = 0x9F00
math.randomseed(12345)
local rnd = math.random
local n, waiting, wait = 0, false, 0
local function st(name) return cpu.state[name].value end
local function setst(name, v) cpu.state[name].value = v end
local function pick_x()
  local r = rnd(100)
  if r <= 75 then return rnd(0, 31) elseif r <= 92 then return rnd(0x1C, 0x24) else return rnd(0xF0, 0xFF) end
end
local function pick_y()
  local r = rnd(100)
  if r <= 75 then return rnd(0, 0x37) elseif r <= 92 then return rnd(0x34, 0x3B) else return rnd(0xF0, 0xFF) end
end
local kind
local function setup()
  n = n + 1
  kind = (n % 2 == 0) and "row" or "col"
  for a = 0x9800, 0x9EFF do
    local v = (rnd(100) <= 50) and rnd(0, 7) or rnd(0, 255)
    sp:write_u8(a, v)
  end
  for a = 0x8400, 0x8FFF do sp:write_u8(a, 0x55) end
  local ptr = rnd(0x8400, 0x87FF)
  sp:write_u16(0x8056, ptr)
  sp:write_u8(0x8058, pick_x()); sp:write_u8(0x8059, pick_y())
  sp:write_u8(0x82B1, rnd(0, 255))
  sp:write_u8(0x82D6, rnd(0x40, 0x90))
  sp:write_u8(0xA080, 0)                              -- watchdog
  local target = (kind == "row") and ROW or COL
  sp:write_u8(STUB, 0xCD); sp:write_u8(STUB + 1, target & 0xFF); sp:write_u8(STUB + 2, target >> 8)
  sp:write_u8(STUB + 3, 0x18); sp:write_u8(STUB + 4, 0xFE)
  local d, e = rnd(0, 2), rnd(0, 2)
  setst("BC", rnd(0, 0xFFFF)); setst("DE", d * 256 + e); setst("HL", rnd(0, 0xFFFF))
  setst("IX", rnd(0, 0xFFFF)); setst("IY", rnd(0, 0xFFFF)); setst("AF2", rnd(0, 0xFFFF))
  setst("SP", 0x8400); setst("IFF1", 0); setst("IFF2", 0)
  setst("PC", STUB)
  cur = {}
  OUT:write(string.format("%d %s in BC=%04X DE=%04X IX=%04X IY=%04X AF2=%04X ptr=%04X cell=%04X |",
    n, kind, st("BC"), st("DE"), st("IX"), st("IY"), st("AF2"), ptr, sp:read_u16(0x8058)))
  waiting, wait = true, 0
end
emu.register_frame_done(function()
  if waiting then
    local pc = st("PC")
    if wait == 0 and n == 1 then OUT:write(string.format(" [pc=%04X stub=%02X %02X %02X %02X %02X]", pc, sp:read_u8(STUB), sp:read_u8(STUB+1), sp:read_u8(STUB+2), sp:read_u8(STUB+3), sp:read_u8(STUB+4))) end
    if pc < STUB + 3 or pc > STUB + 5 then
      wait = wait + 1
      if wait > 20 then OUT:write(" TIMEOUT PC=" .. string.format("%04X", st("PC")) .. "\n"); OUT:close(); manager.machine:exit() end
      return
    end
    local w = cur; cur = nil
    OUT:write(string.format(" out BC=%04X DE=%04X IX=%04X IY=%04X AF2=%04X SP=%04X ptr=%04X cell=%04X n=%d ",
      st("BC"), st("DE"), st("IX"), st("IY"), st("AF2"), st("SP"), sp:read_u16(0x8056), sp:read_u16(0x8058), #w))
    OUT:write(table.concat(w, " ") .. "\n")
    waiting = false
  end
  if n >= N then OUT:close(); manager.machine:exit(); return end
  setup()
end)

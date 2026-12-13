import sys,time,json,collections,random
sys.path.insert(0,'/home/claude/ace')
from aceapi import Ace
from start import start_game
a=Ace()
def rd(addr,n=1): return a.cmd(cmd='readMemory',address=addr,size=n,memType='ram',bank=-1)['bytes']
def wr(addr,b): return a.cmd(cmd='writeMemory',address=addr,bytes=b,memType='ram',bank=-1)
bp=int(sys.argv[1],16)
print('start',start_game(rd,wr))
res=[]; t0=time.time(); bpon=False; seen0=False
while time.time()-t0<420:
    s=rd(0x8020,2)
    if s[0]==2:
        if bpon: a.cmd(cmd='setBreakpoints',breakpoints=[]); bpon=False
        wr(0x82D0,[1]); wr(0xBBF4,[random.choice([0xFE,0xFD,0xFB,0xF7])]); time.sleep(0.2); continue
    if s[0]==0 and len(res)>50: break
    if not bpon: a.cmd(cmd='setBreakpoints',breakpoints=[{'address':bp}]); bpon=True; wr(0xBBF4,[0xFF])
    st=a.cmd(cmd='getStatus'); pc=st['z80']['registers']['PC']
    if bp<=pc<=bp+3:
        q=st['asic']['states']
        res.append((q['currentLine'],q['currentChar'],s,rd(0x82D0)[0]))
        a.cmd(cmd='continue')
    time.sleep(0.01)
a.cmd(cmd='setBreakpoints',breakpoints=[]); a.cmd(cmd='continue')
json.dump(res,open(sys.argv[2],'w'))
print(collections.Counter((r[0],r[1]) for r in res))
print(collections.Counter((tuple(r[2]),r[3]) for r in res))

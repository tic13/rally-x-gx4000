import sys,re
a=open(sys.argv[1]).read().split('\n'); b=open(sys.argv[2]).read().split('\n')
bad=0; n=0
for x,y in zip(a,b):
    if not x: continue
    n+=1
    if 'TIMEOUT' in x or 'TIMEOUT' in y: print('TIMEOUT',x[:120],y[-60:]); bad+=1; continue
    kind=x.split()[1]
    def parts(l):
        inp,out=l.split(' | ')
        outs=out.split(' n=')[0]; w=out.split(' n=')[1].split(' ',1)
        regs=dict(re.findall(r'(\w+)=([0-9A-F]{4})',outs))
        if kind=='col':
            for k in ('BC','DE'): regs.pop(k,None)
        return inp,regs,(w[1] if len(w)>1 else '')
    ia,ra,wa=parts(x); ib,rb,wb=parts(y)
    if ia!=ib or ra!=rb or wa!=wb:
        bad+=1
        if bad<=5:
            print('MISMATCH',ia); print(' orig',ra,wa[:200]); print(' new ',rb,wb[:200])
print('cases',n,'mismatches',bad)

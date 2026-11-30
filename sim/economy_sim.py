# Economy sim for DESIGN "Progression" (greedy buyer). Run: python3 sim/economy_sim.py 2.2e5 2.85 10 1.15
import math, sys
# --- model (mirrors Shared/Factory) ---
STAGES=8
VBASE=lambda s: 5*30**(s-1)          # base value per squishy
RAR=[(55,1),(25,2),(12,5),(6,15),(1.8,60),(0.2,300)]
AVG=sum(w*m for w,m in RAR)/100
BELT=[0.6,1.5,4.0]                     # squishies/s per belt tier
SQZ_RATE=[0.5,0.9,1.5,2.5,4.0]
SQZ_MULT=[1,2,4,8,16]
UPG=[1.5,2,3]
BUILD_BONUS=1.25
# chain per stage: (kind, arg, price factor x VBASE(s))
KINDS=[("auto",0),("upg",0),("belt",1),("sqz",1),("bld",0),("upg",1),("sqz",2),("belt",2),("upg",2),("sqz",3),("sqz",4),("gate",0)]
G0=float(sys.argv[1]); GK=float(sys.argv[2]); LV0=float(sys.argv[3]); LVG=float(sys.argv[4]); A0=float(sys.argv[5]) if len(sys.argv)>5 else 4
BUMP={1:1.3,2:2.5,3:1.6,4:1.2,5:1,6:0.85,7:0.7,8:1}
def gate(s): return G0*GK**(s-1)*BUMP[s]
def chain(s):
    n=len(KINDS); g=gate(s)
    return [(k,a,A0*(g/A0)**(i/(n-1))**1.0) for i,(k,a) in enumerate(KINDS)]
MILES=[10,25,50,100,200,300,400,500]
def catch(L): return 2+math.floor(0.9*math.sqrt(L)+1e-9)
def interval(L): return 1+4*0.98**L
def line(B): return 1+0.6*math.log(1+B/4)
def blcost(st): return VBASE(st.i)*8*1.16**st.B
def mile_mult(L):
    m=1
    for x in MILES:
        if L>=x: m*= 3 if x%100==0 else 2
    return m
def nmiles(L): return sum(1 for x in MILES if L>=x)
class St:
    def __init__(s,i): s.i=i; s.open=False; s.auto=False; s.upg=0; s.belt=0; s.sqz=0; s.bld=False; s.L=0; s.B=0; s.next=0
def rate(st):
    c = catch(st.L)/interval(st.L) if st.auto else catch(st.L)*2.2/4.0*0  # manual handled separately
    return c
def income(sts, manual_stage):
    tot=0
    below=0
    for st in sts:
        if not st.open: continue
        c = catch(st.L)/interval(st.L) if st.auto else 0
        if st is manual_stage: c += catch(st.L)*2.0/4.0   # gold-ish throws every 4s
        thr=min(c,min(BELT[st.belt],SQZ_RATE[st.sqz])*line(st.B))
        v=VBASE(st.i)*AVG*math.prod(UPG[:st.upg])*SQZ_MULT[st.sqz]*mile_mult(st.L)*(BUILD_BONUS if st.bld else 1)*(1+0.05*below)
        below+=nmiles(st.L)
        tot+=thr*v
    return tot
def lvcost(st): return VBASE(st.i)*LV0*LVG**st.L
sts=[St(i+1) for i in range(STAGES)]; sts[0].open=True
cash=0; t=0; reached={1:0}
while t<40*3600 and not sts[-1].next>=len(chain(8)):
    manual = next((st for st in reversed(sts) if st.open and not st.auto), None)
    inc=income(sts,manual)
    cash+=inc; t+=1
    # buy loop
    while True:
        cur=[st for st in sts if st.open][-1]
        ch=chain(cur.i)
        opts=[]
        # next chain item on every open stage
        for st in sts:
            if st.open and st.next<len(chain(st.i)):
                k,a,f=chain(st.i)[st.next]
                if k=="gate" and st.i==STAGES: continue
                opts.append((VBASE(st.i)*f,"chain",st))
            if st.open:
                opts.append((lvcost(st),"lv",st)); opts.append((blcost(st),"bl",st))
        opts.sort(key=lambda o:o[0])
        # prefer chain items when affordable; levels only if cheap vs next chain item
        bought=False
        for price,kind,st in opts:
            if kind in ("lv","bl") and price<=cash:
                # a level only if it raises income (a belt level does nothing while the thrower is the bottleneck)
                before=income(sts,manual)
                if kind=="lv": st.L+=1
                elif kind=="bl": st.B+=1
                else: st.B+=1
                gain=income(sts,manual)-before
                if kind=="lv": st.L-=1
                else: st.B-=1
                if gain<=0: continue
            if price<=cash:
                cash-=price; bought=True
                if kind=="lv": st.L+=1
                elif kind=="bl": st.B+=1
                else:
                    k,a,f=chain(st.i)[st.next]; st.next+=1
                    if k=="auto": st.auto=True
                    elif k=="upg": st.upg+=1
                    elif k=="belt": st.belt=a
                    elif k=="sqz": st.sqz=a
                    elif k=="bld": st.bld=True
                    elif k=="gate":
                        n=sts[st.i]; n.open=True; reached[n.i]=t
                break
        if not bought: break
print(" ".join(f"{tt/3600:.2f}" for s,tt in reached.items()))
print("final income/s %.3g"%income(sts,None)); print("levels", [(st.L,st.B) for st in sts])

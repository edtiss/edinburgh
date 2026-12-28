# The walking routes with the fewest crossings, from either side of each street to either side of the others, and to the
# tram stop. Crossings are from OpenStreetMap; pavements it lacks are traced by eye. Crossings on the same light sequence
# count once. Side streets and tram tracks are not counted. Run from the top folder:
# python projects/picardy-junction/pipeline/walking.py
import sys,heapq
sys.path.insert(0,'projects/picardy-junction/pipeline')
from streets import *
OUTDIR='projects/picardy-junction/'
# pavements, traced along the kerbs; x east and y south in metres, as in OpenStreetMap
KERB=[
 [('LW','N'),(92,-134),(60,-86),(38,-55),(26,-41),(-10,-32),(-58,-18),(-78,-14),(-84,-22),(-105,-56),(-114,-74),('BS','N')],
 [(-58,-18),(-58,-12)],
 [('BS','W'),(-124,-60),(-95,-12),(-98,-5),(-114,-2),('YP','W')],
 [('YP','C'),(-97,21),(-83,17),(-68,18),(-56,25),(-38,51),(-36,64),(-38,75),(-33,82),(-30,109),(-31,130),(-36,161),('LS','C')],
 [('LW','O'),(96,-76),(59,-23),(47,-13),(27,8),(6,43),(-3,85),(-10,127),(-15,168),('LS','O')],
 [(-53,11),(-46,13),(-44,5),(-31,2),(0,-6),(13,-10),(15,-5)],[(-46,13),(-29,12),(-22,28),(-20,42)],
 [(-46,0),(-41,-2),(-18,-8),(7,-13),(11,-15)],[(-21,53),(-18,83)]]
END={('LW','N'):(103,-150),('LW','O'):(121,-116),('BS','N'):(-127,-96),('BS','W'):(-142,-88),('YP','W'):(-150,10),('YP','C'):(-150,37),('LS','C'):(-41,195),('LS','O'):(-23,195)}
# crossings: line on the ground, then where you wait
X=[([(26,-41),(27,-37),(28,-33)],[(27,-37)]),([(28,-33),(11,-29),(12,-25),(13,-21),(14,-19),(11,-15)],[(12,-25)]),
 ([(-58,-12),(-57,-9),(-56,-3),(-55,0),(-46,0)],[(-57,-9)]),([(-46,0),(-45,2),(-44,5)],[]),([(11,-15),(12,-13),(13,-10)],[]),
 ([(15,-5),(18,-2),(27,8)],[(18,-2)]),([(-68,18),(-64,13),(-56,12),(-53,11)],[(-60,12)]),([(-78,-14),(-95,-12)],[(-87,-14)]),
 ([(-98,-5),(-96,1),(-94,8),(-85,7),(-83,17)],[(-96,2),(-84,11)]),([(-33,82),(-26,82),(-18,83)],[(-26,82)]),([(-18,83),(-12,84),(-3,85)],[(-12,84)]),([(-20,42),(-21,53)],[(-21,48)])]
f=lambda p:END.get(p,p);G=collections.defaultdict(list)
def add(P,w):
    P=[f(p) for p in P];l=sum(math.dist(a,b) for a,b in zip(P,P[1:]));G[P[0]].append((P[-1],P,w,l));G[P[-1]].append((P[0],P[::-1],w[::-1],l))
for K in KERB:
    for a,b in zip(K,K[1:]):add([a,b],[])
for P,w in X:add(P,w)
def go(a,b):
    a,b=f(a),f(b);h=[(0,0,0,a,[a],[])];seen=set();n=0
    while h:
        c,l,_,u,P,w=heapq.heappop(h)
        if u==b:return P,w,l
        if u in seen:continue
        seen.add(u)
        for v,Q,ww,ll in G[u]:n+=1;heapq.heappush(h,(c+len(ww)*1000+ll,l+ll,n,v,P+Q[1:],w+ww))
NM={'LW':'Leith Walk','YP':'York Place','LS':'Leith Street','BS':'Broughton Street'}
# left and right pavement when walking in towards the junction, and when walking out of it
IN={'LW':('O','N'),'YP':('W','C'),'LS':('C','O'),'BS':('N','W')};OUT={k:v[::-1] for k,v in IN.items()}
PAIR=[('LW','YP'),('LW','LS'),('LW','BS'),('YP','LS'),('YP','BS'),('LS','BS')]
COL=(BL,YE)
def route(a,P,w,c,off,sq):
    Q=[(x+off[0],-y+off[1]) for x,y in P];a.plot(*zip(*Q),c='w',lw=5.5,zorder=5);a.plot(*zip(*Q),c=c,lw=3.2,zorder=5.5,solid_joinstyle='round')
    a.plot(*Q[0],'o',ms=8,c=c,mec='w',zorder=8);a.plot(*Q[-1],marker='s',ls='',ms=8,c=c,mec='w',zorder=8)
    for n,(x,y) in enumerate(w):x+=off[0]*3.2;y-=off[1]*3.2;a.plot(x,-y,'o',ms=11.5,c=c,mec='w',mew=1,zorder=9);a.text(x,-y,str(n+1),color='#1B2127' if c==YE else 'w',fontsize=7.5,fontweight='bold',ha='center',va='center_baseline',zorder=10)
LAB=[('Leith Walk',86,96,58),('York Place',-122,-19,13),('Leith Street',-26,-125,83),('Broughton St',-119,68,-59),('Omni Centre',62,-34,0)]
side={('LW','O'):'Omni side',('LW','N'):'north side',('YP','W'):'north side',('YP','C'):'south side',('LS','C'):'St James side',('LS','O'):'Omni side',('BS','N'):'east side',('BS','W'):'west side'}
pl=lambda n:'no lights' if not n else f"{n} set"+('s' if n>1 else '')+' of lights'
up=lambda s:s[0].upper()+s[1:]
def head(a,t,L):
    a.set_title(t+'\n\n',loc='left',fontsize=12.5,fontweight='bold',pad=6)
    for n,(s,c) in enumerate(L):a.plot(.014,1.062-n*.037,'o',ms=7,c=c,transform=a.transAxes,clip_on=False);a.text(.04,1.05-n*.037,s,transform=a.transAxes,fontsize=9.6,color='#1B2127',fontweight='bold')
def tram(A):
    return min((go(A,p) for p in((-41,-2),(7,-13))),key=lambda r:len(r[1])*1000+r[2])
LIM=(-155,125,-200,155);OFF=((1.2,1.2),(-1.2,-1.2))
if __name__=='__main__':
    every=[]
    for s,t in PAIR:
        fig,ax=plt.subplots(1,2,figsize=(8.2,6),layout='constrained')
        for k,a in enumerate(ax):
            base(a,LIM,LAB);L=[]
            for z in(0,1):
                A=(s,IN[s][z]);B=(t,OUT[t][z if k==0 else 1-z]);P,w,l=go(A,B);every.append(len(w));route(a,P,w,COL[z],OFF[z],0)
                L.append((f'{up(side[A])} to {side[B]}: {pl(len(w))}',COL[z]))
            head(a,('Staying on the same side','Crossing to the other side')[k],L)
        fig.savefig(f"{OUTDIR}walk-{NM[s]}-{NM[t]}.png".lower().replace(' ','-'),dpi=170,facecolor='w');plt.close(fig)
    fig,ax=plt.subplots(2,2,figsize=(8.2,12),layout='constrained');T=[]
    for a,s in zip(ax.flat,NM):
        base(a,LIM,LAB);L=[]
        for z in(0,1):
            P,w,l=tram((s,IN[s][z]));T.append(len(w));route(a,P,w,COL[z],OFF[z],0);L.append((f'{up(side[s,IN[s][z]])}: {pl(len(w))}',COL[z]))
        head(a,'From '+NM[s],L)
    fig.savefig(OUTDIR+'walk-tram-stop.png',dpi=170,facecolor='w')
    print('across the junction: %.2f on average over %d walks'%(sum(every)/len(every),len(every)));print('to the tram stop: %.2f on average over %d walks'%(sum(T)/len(T),len(T)))
    # table rows, in both directions: each start side, with the sets of lights
    for s in NM:
        for t in NM:
            if s==t:continue
            c=[]
            for k in(0,1):
                r=[(len(go((s,IN[s][z]),(t,OUT[t][z if k==0 else 1-z]))[1]),side[s,IN[s][z]]) for z in(0,1)];c.append(', '.join(f'{n} ({x})' for n,x in sorted(r)))
            print(f'| {NM[s]} to {NM[t]} | | {c[0]} | {c[1]} |')
    for s in NM:print(f'| {NM[s]} to the tram stop |',', '.join(f'{len(tram((s,x))[1])} ({side[s,x]})' for x in IN[s]))

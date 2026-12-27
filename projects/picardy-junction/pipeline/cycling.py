# The cycle routes, drawn by hand from cycling them (drawn_routes.json) and matched here to the roads, cycle tracks and
# signals in OpenStreetMap. Turn bans are not in the extract. Run from the top folder:
# python projects/picardy-junction/pipeline/cycling.py
import sys,itertools,functools,heapq
sys.path.insert(0,'projects/picardy-junction/pipeline')
from streets import *
OUTDIR='projects/picardy-junction/'
O=['Leith Walk','York Place','Leith Street','Broughton Street']
D=json.load(open('projects/picardy-junction/pipeline/drawn_routes.json'))
D.sort(key=lambda v:(O.index(v['from']),O.index(v['to']),v['way']))
NT={}
for e in N:NT.setdefault(key(e),{}).update(e['tags'])
XY={}
E=[]  # a,b,way,kind,wrongway
for i,e in enumerate(W):
    t=e.get('tags',{});h=t.get('highway')
    if h in('primary','secondary','tertiary','residential','unclassified'):k='R'
    elif h=='cycleway':k='T'
    elif h in('footway','pedestrian','path') and i in(305,300,301,302):k='F'
    else:continue
    P=[key(p) for p in e['geometry']]
    for a,b in zip(P,P[1:]):
        if a==b:continue
        XY[a]=xy(a);XY[b]=xy(b);ow=t.get('oneway')=='yes' and k!='F' and t.get('oneway:bicycle')!='no'
        E.append((a,b,i,k,0));E.append((b,a,i,k,1 if ow else 0))
LSx=key(W[324]['geometry'][-1]);sg=lambda X,Y:min((key(e) for e in N if e['tags'].get('highway')=='traffic_signals'),key=lambda q:math.dist(xy(q),(X,-Y)))
S1,S2=sg(-29,179),sg(-35,204);TE=key(W[200]['geometry'][-1])
for a,b,k in[(LSx,S1,'R'),(S1,S2,'R'),(TE,S1,'T')]:
    XY[a]=xy(a);XY[b]=xy(b);E+=[(a,b,-2,k,0),(b,a,-2,k,0)]
OUT=collections.defaultdict(list)
for j,e in enumerate(E):OUT[e[0]].append(j)
KC={'R':1,'T':1,'F':1.8};L=[math.dist(XY[e[0]],XY[e[1]]) for e in E]
cost=[l*(KC[e[3]]+(6 if e[4] else 0)) for l,e in zip(L,E)]
near=collections.defaultdict(list);nodes=list(XY)
for a,b in itertools.combinations(nodes,2):
    q=math.dist(XY[a],XY[b])
    if q<7:near[a].append((b,q));near[b].append((a,q))
@functools.lru_cache(None)
def sp(n,lim=45):
    d={n:0};pr={};h=[(0,0,n)];c=0
    while h:
        x,_,u=heapq.heappop(h)
        if x>d[u] or x>lim*3:continue
        for j in OUT[u]:
            v=E[j][1];y=x+cost[j]
            if y<d.get(v,1e9):d[v]=y;pr[v]=(u,j);c+=1;heapq.heappush(h,(y,c,v))
        for v,q in near[u]:
            y=x+q*2+14
            if y<d.get(v,1e9):d[v]=y;pr[v]=(u,-1);c+=1;heapq.heappush(h,(y,c,v))
    return d,pr
def proj(p,e):
    a,b=XY[e[0]],XY[e[1]];dx,dy=b[0]-a[0],b[1]-a[1];t=max(0,min(1,((p[0]-a[0])*dx+(p[1]-a[1])*dy)/(dx*dx+dy*dy)))
    return math.dist(p,(a[0]+dx*t,a[1]+dy*t)),t
def line(v):
    st=[[(s[i],-s[i+1]) for i in range(0,len(s),2)] for s in v['lines']];st=[s for s in st if len(s)>1]
    b=min(itertools.permutations(st),key=lambda o:sum(math.dist(x[-1],y[0]) for x,y in zip(o,o[1:])))
    P=[p for s in b for p in s];o=[P[0]]
    for p in P[1:]:
        while math.dist(o[-1],p)>=4:
            q=4/math.dist(o[-1],p);o.append((o[-1][0]+(p[0]-o[-1][0])*q,o[-1][1]+(p[1]-o[-1][1])*q))
    return o
def match(v):
    ban=(226,265) if (v['from'],v['to'],v['way'])==('Broughton Street','Leith Walk',2) else ()
    P=line(v);prev=None;back=[]
    for n,p in enumerate(P):
        hd=P[min(n+1,len(P)-1)],P[max(n-1,0)];ha=math.atan2(hd[0][1]-hd[1][1],hd[0][0]-hd[1][0]);C={}
        for j,e in enumerate(E):
            if e[2] in ban:continue
            d,t=proj(p,e)
            if d<15:
                a,b=XY[e[0]],XY[e[1]];g=abs((math.atan2(b[1]-a[1],b[0]-a[0])-ha+math.pi)%(2*math.pi)-math.pi)
                C[j]=((d/4)**2+ (1.2 if e[3]=='F' else 0)+(4 if e[4] else 0)+(1.5*(1-math.cos(g))),t)
        cur={};bk={}
        for j,(em,t) in C.items():
            if prev is None:cur[j]=(em,t);bk[j]=None;continue
            best=None
            for i,(c,s) in prev.items():
                if i==j:
                    if t<s-.05*0-2/max(L[j],1):continue
                    tr=0
                    y=abs((t-s)*L[j]-4)/4
                else:
                    d=sp(E[i][1])[0].get(E[j][0])
                    if d is None or d>70:continue
                    y=abs((1-s)*L[i]+d+t*L[j]-4)/4
                z=c+y+em
                if best is None or z<best[0]:best=(z,i)
            if best:cur[j]=(best[0],t);bk[j]=best[1]
        if not cur:raise SystemExit(('broken',v['from'],v['to'],n,p))
        prev=cur;back.append(bk)
    j=min(prev,key=lambda x:prev[x][0]);seq=[j]
    for bk in back[:0:-1]:
        j=bk[j];seq.append(j)
    seq=seq[::-1];o=[seq[0]]
    for i in seq[1:]:
        if i==o[-1]:continue
        u=E[i][0];pr=sp(E[o[-1]][1])[1];mid=[];x=E[o[-1]][1]
        while u!=x:
            w,q=pr[u];mid.append(q if q>=0 else (w,u));u=w
        o+=mid[::-1]+[i]
    path=[];kinds=[]
    for q in o:
        a,b,i,k,w=(E[q] if isinstance(q,int) else (q[0],q[1],-1,'J',0))
        if not path:path=[a]
        path.append(b);kinds.append((i,k,w))
    # drop spurs: out and straight back
    ch=True
    while ch:
        ch=False
        for n in range(len(path)-2):
            if path[n]==path[n+2]:del path[n+1:n+3];del kinds[n:n+2];ch=True;break
    if v['to']=='Leith Street' and path[-1]!=S1 and math.dist(XY[path[-1]],XY[S1])<20:path.append(S1);kinds.append((-2,'T',0))
    return P,path,kinds
BL,RE='#0072BC','#CD4E48'
def stopset(v,p):
    c=[(n,q) for n,q in enumerate(p) if NT.get(q,{}).get('highway') in('crossing','traffic_signals') or NT.get(q,{}).get('railway') in('tram_level_crossing','tram_crossing')]
    o=[]
    c=[z for z in c if z[1]!=S2]
    for x,y in v['stops']:
        r=lambda z:math.dist(XY[z[1]],(x,-y))-(4 if NT[z[1]].get('highway')=='traffic_signals' else 0)
        z=min(c,key=r);o.append((z[0],z[1],math.dist(XY[z[1]],(x,-y))))
    o.sort();return [(XY[q],g) for _,q,g in o if q!=S1]   # leave out the lights at Greenside Row
LAB=[('Leith Walk',66,72,50),('York Place',-94,-38,13),('Leith Street',-50,-140,83),('Broughton St',-86,48,-59),('Omni Centre',56,-24,0)]
WAY={('Leith Street','Leith Walk',1):'across the islands',('Leith Street','Leith Walk',2):'on the road',('Broughton Street','Leith Walk',1):'cycle track',('Broughton Street','Leith Walk',2):'on the road'}
def panel(a,v):
    P,p,k=match(v);o=stopset(v,p);base(a,(-118,102,-210,102),LAB)
    Q=[XY[q] for q in p];kind=['R' if x[1]=='R' else 'T' for x in k];i=0
    a.plot(*zip(*Q),c='w',lw=6,zorder=4.8)
    while i<len(kind):
        j=i
        while j<len(kind) and kind[j]==kind[i]:j+=1
        a.plot(*zip(*Q[i:j+1]),c=BL if kind[i]=='T' else RE,lw=3.8,zorder=5,solid_joinstyle='round',solid_capstyle='round');i=j
    d=0;nx=10
    for u,w in zip(Q,Q[1:]):
        l=math.dist(u,w)
        while l and nx<=d+l:
            q=(nx-d)/l;a.plot(u[0]+(w[0]-u[0])*q,u[1]+(w[1]-u[1])*q,marker=(3,0,math.degrees(math.atan2(w[1]-u[1],w[0]-u[0]))-90),ms=4.8,c='w',mec='none',zorder=6);nx+=18
        d+=l
    for n,(q,_) in enumerate(o):a.plot(*q,'o',ms=13,c='#1B2127',mec='w',mew=1.1,zorder=8);a.text(*q,str(n+1),color='w',fontsize=8.5,fontweight='bold',ha='center',va='center_baseline',zorder=9)
    w=WAY.get((v['from'],v['to'],v['way']))
    a.set_title(f"To {v['to']}"+(f", {w}" if w else '')+'\n',loc='left',fontsize=12.5,fontweight='bold',pad=4)
    a.text(0,1.012,(f"{len(o)} set"+('s' if len(o)!=1 else '')+' of lights' if o else 'No lights'),transform=a.transAxes,fontsize=11,color='#444')
    print(v['from'],'>',v['to'],v['way'],len(o),'furthest a marked stop moved: %.0f m'%max([g for _,g in o],default=0));return len(o)
if __name__=='__main__':
    best={}
    for s in O:
        I=[v for v in D if v['from']==s and not v['none']];r=(len(I)+1)//2
        f,ax=plt.subplots(r,2,figsize=(8.2,6.35*r),squeeze=False,layout='constrained')
        for a,v in zip(ax.flat,I):n=panel(a,v);q=(s,v['to']);best[q]=min(n,best.get(q,99))
        f.savefig(f"{OUTDIR}cycle-{s.lower().replace(' ','-')}.png",dpi=170,facecolor='w');plt.close(f)
    f,ax=plt.subplots(1,2,figsize=(8.2,6.35),layout='constrained')
    for a,v in zip(ax,[v for v in D if (v['from'],v['to'])==('Leith Street','Leith Walk')]):panel(a,v)
    f.savefig(OUTDIR+'cycle-difficult.png',dpi=170,facecolor='w')
    print(len(best),'journeys, average sets of lights by the easier way: %.2f'%(sum(best.values())/len(best)))

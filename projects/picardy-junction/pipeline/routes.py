# Finds the cycle routes through Picardy Place in the OpenStreetMap extract, and draws the difficult ones.
# Turn bans are not in the extract, so check any new route on the ground. Run from the top folder:
# python projects/picardy-junction/pipeline/routes.py <folder for the pictures>
import json,math,collections
d=json.load(open('projects/picardy/data/picardy_streets.json'))['elements']
LA,LO=55.9567,-3.1865
def xy(p): return ((p[1]-LO)*62330*1.0,(p[0]-LA)*111320)
def key(p): return (round(p['lat'],7),round(p['lon'],7))
W=[e for e in d if e['type']=='way'];N=[e for e in d if e['type']=='node']
def dist(a,b):
    a,b=xy(a),xy(b);return math.hypot(a[0]-b[0],a[1]-b[1])
G=collections.defaultdict(list)   # node -> [(node,way,kind)]
NT={key(e):e['tags'] for e in N}
for i,e in enumerate(W):
    t=e.get('tags',{});h=t.get('highway')
    if h not in('primary','secondary','tertiary','cycleway'):continue
    k='T' if h=='cycleway' else 'R';P=[key(p) for p in e['geometry']]
    for a,b in zip(P,P[1:]):
        G[a].append((b,i,k))
        if t.get('oneway')!='yes':G[b].append((a,i,k))
C=(-25,-15);R=112
r=lambda n:math.dist(xy(n),C)
# arms: name -> test on boundary nodes (first node outside circle)
def arm(n):
    x,y=xy(n)
    if r(n)<=R:return None
    if x<-60 and abs(y+30)<40 and y<0:return 'York Place'
    if x<-60 and y>30:return 'Broughton Street'
    if x>40 and y>20:return 'Leith Walk'
    if y<-90 and abs(x)<45:return 'Leith Street'
    return '?'
def ang(a,b,c):
    a,b,c=xy(a),xy(b),xy(c);u=math.atan2(b[1]-a[1],b[0]-a[0]);v=math.atan2(c[1]-b[1],c[0]-b[0]);return abs((math.degrees(v-u)+180)%360-180)
ends=collections.defaultdict(set);starts=collections.defaultdict(set)
for a in list(G):
    for b,i,k in G[a]:
        if arm(a) and r(b)<=R:starts[arm(a)].add((a,b,i,k))
        if arm(b) and r(a)<=R:ends[arm(b)].add(b)
print({k:[(tuple(round(v) for v in xy(s[0])),s[2],s[3]) for s in v] for k,v in starts.items()});print({k:[tuple(round(v) for v in xy(s)) for s in v] for k,v in ends.items()})
def clip(a,b):
    if r(a)<=R and r(b)<=R:return dist(a,b)
    o,n=(a,b) if r(a)>R else (b,a);s=sum(math.dist(xy(o),xy(n))*(1/50) for q in range(50) if math.dist([xy(n)[j]+(xy(o)[j]-xy(n)[j])*(q+.5)/50 for j in(0,1)],C)<=R);return s
out=collections.defaultdict(list)
def go(src,path,ways):
    n=path[-1]
    a=arm(n)
    if a:
        if a!=src and a!='?':out[src,a].append((list(path),list(ways)))
        return
    for b,i,k in G[n]:
        if b in path or ang(path[-2],n,b)>140:continue
        path.append(b);ways.append((i,k));go(src,path,ways);path.pop();ways.pop()
import sys;sys.setrecursionlimit(5000)
for s,v in starts.items():
    if s=='?':continue
    for a,b,i,k in v:go(s,[a,b],[(i,k)])
def stops(p):
    q=[]
    for n in p[1:-1]:
        t=NT.get(n,{})
        if t.get('highway') in('crossing','traffic_signals') or t.get('railway')=='tram_level_crossing':
            if not q or dist(q[-1],n)>12:q.append(n)
    return len(q)
A=['Leith Walk','York Place','Leith Street','Broughton Street'];keep={}
for s in A:
  for t in A:
    if s==t:continue
    L=[]
    for p,w in out[s,t]:
        l=sum(clip(a,b) for a,b in zip(p,p[1:]));road=sum(clip(a,b) for a,b,(i,k) in zip(p,p[1:],w) if k=='R')
        sw=sum(1 for x,y in zip(w,w[1:]) if x[1]!=y[1]);ws=[]
        for i,k in w:
            if not ws or ws[-1]!=f'{k}{i}':ws.append(f'{k}{i}')
        L.append((round(l),round(road),stops(p),sw,' '.join(ws),p,w))
    L.sort(key=lambda x:x[0]);keep[s,t]=L;print(f'== {s} -> {t}: {len(L)}')
    for x in [y for y in L if y[3]<=3][:7]:print('  %dm road%d stops%d sw%d %s'%x[:5])
import matplotlib;matplotlib.use('Agg');import matplotlib.pyplot as plt
BL,RE='#0072BC','#CD4E48'
def pick(s,t,ways):
    for x in keep[s,t]:
        if x[4]==ways:return x
    raise SystemExit((s,t,ways))
R1=[('islands',pick('Leith Street','Leith Walk','R324 R138 R263 T217 T219 T257 T255 T200 T268 T253')),
('crossing',pick('Leith Street','Leith Walk','R324 R138 T201 T200 T268 T253')),
('leithwalk-broughton',pick('Leith Walk','Broughton Street','T253 T268 T200 T255 T270 R132 R17 R2')),
('yorkplace-broughton',pick('York Place','Broughton Street','T220 T270 R132 R17 R2'))]
bb=(-103,97,-104,88)
for name,x in R1:
    f=plt.figure(figsize=(6.01,5.79));a=f.add_axes([0,0,1,1]);a.set_facecolor('#FCFCF7')
    for e in W:
        t=e.get('tags',{});P=[xy(key(p)) for p in e['geometry']];h=t.get('highway')
        if 'building' in t:a.fill(*zip(*P),fc='#E0E3E1',ec='#D3D7D5',lw=.6,zorder=1)
        elif h in('primary','secondary','tertiary'):a.plot(*zip(*P),c='#D3D7D6',lw=11,solid_capstyle='round',zorder=2)
        elif h in('residential','unclassified','service'):a.plot(*zip(*P),c='#D3D7D6',lw=6,solid_capstyle='round',zorder=2)
        elif h=='cycleway':a.plot(*zip(*P),c='#B4BBBF',lw=2.6,zorder=3)
        elif t.get('footway')=='crossing':a.plot(*zip(*P),c='#8D979D',lw=5,ls=(0,(.35,.35)),zorder=3)
        elif 'railway' in t and len(P)>1:a.plot(*zip(*P),c='#A9B0B4',lw=.9,ls='--',zorder=3)
    p,w=list(x[5]),list(x[6])
    far=[key(q) for q in W[253]['geometry']]
    if p[-1] in far:
        e=far[:far.index(p[-1])][::-1];p+=e;w+=[(253,'T')]*len(e)
    if p[0] in far:
        e=far[:far.index(p[0])];p=e+p;w=[(253,'T')]*len(e)+w
    Q=[xy(n) for n in p]
    # blue wherever the route is on a mapped track
    i=0
    while i<len(w):
        j=i
        while j<len(w) and w[j][1]==w[i][1]:j+=1
        a.plot(*zip(*Q[i:j+1]),c='w',lw=7,zorder=4,solid_capstyle='round');a.plot(*zip(*Q[i:j+1]),c=BL if w[i][1]=='T' else RE,lw=4.2,zorder=5,solid_capstyle='butt',solid_joinstyle='round');i=j
    s=0;nx=8
    for u,v in zip(Q,Q[1:]):
        L=math.dist(u,v)
        while nx<=s+L:
            q=(nx-s)/L;m=(u[0]+(v[0]-u[0])*q,u[1]+(v[1]-u[1])*q);a.plot(*m,marker=(3,0,math.degrees(math.atan2(v[1]-u[1],v[0]-u[0]))-90),ms=6,c='w',mec='none',zorder=6);nx+=14
        s+=L
    for tx,x0,y0,rt in [('Leith Walk',73,50,52),('York Place',-88,-25,13),('Leith Street',-39,-88,83),('Broughton St',-83,38,-59),('Omni Centre',62,-24,0)]:
        a.text(x0,y0,tx,rotation=rt,ha='center',va='center',fontsize=9,color='#1B2127',zorder=7,bbox=dict(fc='#FCFCF7',ec='none',pad=.8,alpha=.8))
    a.set_xlim(bb[:2]);a.set_ylim(bb[2:]);a.set_aspect('equal',adjustable='datalim');a.set_xticks([]);a.set_yticks([])
    for q in a.spines.values():q.set_visible(False)
    f.savefig(sys.argv[1]+'/'+name+'.png',dpi=200);plt.close(f);print(name,x[:4])

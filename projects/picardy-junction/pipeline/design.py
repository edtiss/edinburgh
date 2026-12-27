# The rebuilt junction, drawn to scale over OpenStreetMap, with checks that it fits. Metres east and north, as in streets.py.
# Widths follow LTN 1/20: 3.2 m lanes, 3 m two-way cycle track. No traffic has been modelled. Run from the top folder:
# python projects/picardy-junction/pipeline/design.py
import sys,heapq
sys.path.insert(0,'projects/picardy-junction/pipeline')
from streets import *
import numpy as np
from shapely.geometry import LineString,Polygon,Point
from shapely.ops import unary_union
LANE,CYC,TRAM=3.2,3.0,3.2
def curve(P,n=24):   # a smooth line through the points
    P=np.array(P,float);P=np.vstack([2*P[0]-P[1],P,2*P[-1]-P[-2]]);o=[]
    for a,b,c,d in zip(P,P[1:],P[2:],P[3:]):
        t=[0];
        for u,v in((a,b),(b,c),(c,d)):t.append(t[-1]+max(np.linalg.norm(v-u),1e-6)**.5)
        for s in np.linspace(t[1],t[2],n,endpoint=False):
            A1=(t[1]-s)/(t[1]-t[0])*a+(s-t[0])/(t[1]-t[0])*b;A2=(t[2]-s)/(t[2]-t[1])*b+(s-t[1])/(t[2]-t[1])*c;A3=(t[3]-s)/(t[3]-t[2])*c+(s-t[2])/(t[3]-t[2])*d
            B1=(t[2]-s)/(t[2]-t[0])*A1+(s-t[0])/(t[2]-t[0])*A2;B2=(t[3]-s)/(t[3]-t[1])*A2+(s-t[1])/(t[3]-t[1])*A3
            o.append((t[2]-s)/(t[2]-t[1])*B1+(s-t[1])/(t[2]-t[1])*B2)
    return LineString([*o,P[-2]])
way=lambda i:LineString([xy(key(p)) for p in W[i]['geometry']])
TR=[LineString(unary_union([way(i)]).coords) for i in(222,277,234,223,224,278,225,276)]
# where each lane of each approach runs
def off(P,K):   # the same line, moved K[i] metres to the left at each point
    o=[]
    for i,(x,y) in enumerate(P):
        a,b=P[max(i-1,0)],P[min(i+1,len(P)-1)];l=math.dist(a,b);k=K[i] if hasattr(K,'__len__') else K;o.append((x-(b[1]-a[1])/l*k,y+(b[0]-a[0])/l*k))
    return o
side=off
LK=[(-59,-19),(-40,-24),(-20,-28)]                     # the short road: two lanes each way, measured from the inner westbound lane
E1,E2,WI,WO=side(LK,6.4),side(LK,3.2),LK,side(LK,-3.2)
YPC=[(-181.4,-25.9),(-165.5,-21.2),(-112,-5),(-100.9,-1.8)]   # middle of today's two lanes
YA,YB=side(YPC,1.6),side(YPC,-1.6);YPW=[(-85,-10),(-96,-12),(-110,-15),(-165,-30)]   # westbound traffic shares the tram track, as it does now
BSS=[(-134,96),(-113.5,59),(-96.4,29.5),(-89.4,17)];BSN=[(-93,18.5),(-99.6,31),(-116.3,60.5),(-137,98)]
LWC=[(118.6,136.4),(96.8,97),(80.7,70.2),(65.4,50.3),(52.5,33.7),(39.2,20.9),(28,11),(18.3,2.2),(5,-9.3)]   # two lanes into the junction, three at the lights, as now
L1,L2,L3=off(LWC,[1.6]*5+[2.2,3.2,3.2,3.2]),off(LWC,[-1.6]*5+[-1.2,0,0,0]),off(LWC,[-1.6]*5+[-3.4,-3.3,-3.2,-3.2])
LWM=[(45.4,46.9),(55.2,60.1),(75,89.3),(90.6,114.1),(101.7,134.6)];NBX=[(13.7,7.4),(20.5,14.8),(27.2,23.8),(34.5,34.3)]
NA,NB=NBX+[(40.5,43)]+side(LWM,2)[1:],NBX+[(42.5,42.5)]+side(LWM,-1.2)[1:]
LSN1=[(-26,-104),(-21.6,-70),(-17.6,-50)];LSN2=[(-22.8,-104),(-18.4,-70),(-14.4,-50)]
SA=[(-10.8,-50),(-15,-70),(-19.4,-104)];SB=[(x+3.2,y) for x,y in SA]
IA,IB=[(-88,-1.5),(-78,-6.8),(-68,-10.2)],[(-88,-5),(-78,-10.3),(-68.5,-13.6)]   # across the York Place junction
M={ # the ways through the junction: from, to, line
 ('York Place','Leith Walk'):YA+IA+E1+[(-7.5,-17),(3.5,-4.5)]+NA,
 ('York Place','Leith Street'):YB+IB+E2+[(-13,-32),(-10.6,-41)]+SA,
 ('York Place','Broughton Street'):YA+[(-94,3)]+BSN,
 ('Broughton Street','York Place'):BSS+[(-86.5,5),(-89.5,-6)]+YPW[1:],
 ('Broughton Street','Leith Walk'):BSS+[(-80,1),(-70,-8.5)]+E1+[(-7.5,-17),(3.5,-4.5)]+NA,
 ('Broughton Street','Leith Street'):BSS+[(-80.5,0),(-71,-11)]+E2+[(-13,-32),(-10.6,-41)]+SA,
 ('Leith Street','Leith Walk'):LSN2+[(-9.5,-34),(1,-9.5)]+NB,
 ('Leith Street','York Place'):LSN1+[(-19.5,-40.5),(-27,-32.5)]+WO[1::-1]+[(-74,-13)]+YPW,
 ('Leith Street','Broughton Street'):LSN1+[(-19.5,-38),(-28,-28.5)]+WI[1::-1]+[(-75,-7.5),(-86,7)]+BSN,
 ('Leith Walk','Leith Street'):L1+[(1.9,-21),(-2.8,-36)]+SB,
 ('Leith Walk','York Place'):L2+[(-3,-19),(-10.5,-27)]+WO[::-1]+[(-74,-13)]+YPW,
 ('Leith Walk','Broughton Street'):L3+[(-5.5,-17.5),(-12,-24.5)]+WI[::-1]+[(-75,-7.5),(-86,7)]+BSN}
MV={k:curve(v) for k,v in M.items()}
ROAD=unary_union([l.buffer(LANE/2,cap_style=2) for l in MV.values()]).buffer(1.2).buffer(-1.2)
ROAD=unary_union([Polygon(q.exterior,[h for h in q.interiors if Polygon(h).area>150]) for q in getattr(ROAD,'geoms',[ROAD])])
C_YP=curve([(-165,-35.9),(-139,-28.9),(-120,-23.5),(-97,-16.7),(-86,-14.1),(-79,-16),(-73,-22),(-65,-29),(-55,-33.8),(-42,-37.2),(-31,-40.2),(-25.5,-43.5),(-23.4,-47.5)])
C_LW=curve([(123,127),(104,97),(90,74),(72,46),(56,27),(45.5,14),(35.5,5.2),(26.5,-3.6),(15.5,-13.5),(7.5,-31),(1.8,-47),(-2,-57),(-5.5,-82),(-10,-120),(-15,-158),(-18,-180)])
C_X=[LineString([(-23.4,-47.5),(1.8,-47)]),LineString([(-86,-14.1),(-89.6,6),(-92,14)])]    # cycle crossings, at the lights
def inset(P,k,d0,d1,w,t):   # a bay beside the road, with sloping ends
    c,o=LineString(side(P,k-w/2 if k>0 else k+w/2)),LineString(side(P,k+w/2 if k>0 else k-w/2));f=lambda l,d:l.interpolate(d).coords[0]
    return Polygon([f(c,d0),*[f(c,d) for d in np.linspace(d0,d1,9)],f(o,d1-t),*[f(o,d) for d in np.linspace(d1-t,d0+t,9)]]).buffer(0)
BUSBAY=inset(LK,-6.4,12.5,35.5,3.2,4)                  # moved about 15 metres from today's stop
VANBAY=inset(NA[3:7],3.2,.5,16.5,3,2.5)     # loading, on Leith Walk just past the tram tracks
CT=unary_union([C_YP,C_LW]).buffer(CYC/2,cap_style=2)
# pedestrian crossings: line, name, what it crosses
PX=[([(-100.5,8),(-94.2,-18.9)],'York Place'),([(-101.2,24.5),(-86.2,24.5)],'Broughton Street'),([(-51.2,-11.2),(-55,-26.6)],'Short road'),
    ([(-33,-81.5),(-3.5,-85)],'Leith Street, by Greenside Row (already there)'),([(-22,-52.5),(4,-52.5)],'Leith Street'),([(9.6,8.4),(22.8,-6.6)],'Leith Walk, by the tram stop')]
TX=[([(-49.5,9),(-46.3,-6.5)],'tram, west end'),([(10.5,24.5),(12.5,17.2)],'tram, north side'),([(8.6,15),(10.1,9.6)],'tram, south side')]
BLD=unary_union([Polygon([xy(key(q)) for q in e['geometry']]).buffer(0) for e in W if 'building' in e.get('tags',{}) and len(e['geometry'])>3])
RAIL=unary_union([way(i) for i in(222,277,234,223,224,278,225,276)])
TREES=[Point(xy(key(e))) for e in N if e['tags'].get('natural')=='tree']
# walking: fewest sets of lights. Pavements that join up are one place
SIDE={('LW','N'):'north',('BS','N'):'north',('BS','W'):'church',('YP','W'):'church',('YP','C'):'cathedral',('LS','C'):'cathedral',('LW','O'):'omni',('LS','O'):'omni'}
WALK=[('north','church'),('church','cathedral'),('north','cathedral'),('cathedral','omni'),('north','omni')]   # the tram tracks are not counted, so the shops, tram stop and island are one place
def lights(a,b):
    d={a:0};q=[a]
    for u in q:
        for x,y in WALK+[z[::-1] for z in WALK]:
            if x==u and y not in d:d[y]=d[u]+1;q.append(y)
    return d[b]
IN={'LW':('O','N'),'YP':('W','C'),'LS':('C','O'),'BS':('N','W')}
NM={'LW':'Leith Walk','YP':'York Place','LS':'Leith Street','BS':'Broughton Street'}
def checks():
    print('road over a building: %.1f m2; cycle track over a building: %.1f m2; road over cycle track: %.1f m2'%(ROAD.intersection(BLD).area,CT.intersection(BLD).area,ROAD.intersection(CT).area))
    z=ROAD.intersection(CT);print('  overlap at',[tuple(round(c) for c in q.centroid.coords[0]) for q in getattr(z,'geoms',[z]) if not q.is_empty])
    from shapely.ops import nearest_points as NP
    print('  closest: road',[(round(q.x),round(q.y)) for q in NP(ROAD,BLD)],'track',[(round(q.x),round(q.y)) for q in NP(CT,BLD)])
    print('gap between road and building: %.1f m; cycle track and building: %.1f m; road and cycle track: %.1f m'%(ROAD.distance(BLD),CT.distance(BLD),ROAD.intersection(Polygon([(-95,-60),(120,-60),(120,140),(-95,140)])).distance(CT)))
    for k,l in MV.items():
        c=np.array(l.coords);r=1e9;s=0
        for i in range(12,len(c)-12):
            a,b,d=c[i-12],c[i],c[i+12];A=abs((b[0]-a[0])*(d[1]-a[1])-(b[1]-a[1])*(d[0]-a[0]))/2
            if A>1e-6:
                R=math.dist(a,b)*math.dist(b,d)*math.dist(a,d)/(4*A)
                if R<r:r=R;w=b
        g=[]
        for t in(222,277,234,223,224,278,225,276):
            x=l.intersection(way(t))
            for p in getattr(x,'geoms',[x]):
                if p.is_empty or p.geom_type!='Point' or p.x<-90:continue
                u=l.project(p);v=way(t).project(p);h=lambda L,z:math.degrees(math.atan2(L.interpolate(z+1).y-L.interpolate(z-1).y,L.interpolate(z+1).x-L.interpolate(z-1).x));a=abs(h(l,u)-h(way(t),v))%180;g.append(round(min(a,180-a)))
        print('  %-36s tightest curve %3.0f m at (%d,%d); angle to the rails %s'%(' to '.join(k),r,*w,g))
    for P,n in PX+TX:
        l=LineString(P);print('  crossing: %-30s road to cross %.1f m, end to end %.1f m'%(n,l.intersection(unary_union([ROAD,RAIL.buffer(TRAM/2)])).length,l.length))
    lost=[t for t in TREES if t.within(unary_union([ROAD,CT]).buffer(1.2)) and -90<t.x<60 and -110<t.y<60];print('trees in the way:',len(lost),[(round(t.x),round(t.y)) for t in lost])
    print('room to queue on the short road, each lane: %.0f m'%(LineString(LK).length-8))
    for n,g in(('bus bay',BUSBAY),('loading bay',VANBAY)):print(n,'to building %.1f m, over cycle track %.1f m2, gap to cycle track %.1f m, to tram %.1f m'%(g.distance(BLD),g.intersection(CT).area,g.distance(CT),g.distance(RAIL.buffer(1.6))))
    app={'York Place in':(YA,YB),'short road':(E1,E2,WI,WO),'Leith Walk lights':(off(LWC,3.2)[6:8],L2[6:8],L3[6:8],NBX[:2]),'Leith Walk in':(L1[:5],L2[:5]),'Leith Walk out':(side(LWM,2)[1:],side(LWM,-1.2)[1:]),'Leith Street':(LSN1,LSN2,SA,SB)}
    for n,g in app.items():print('  lanes on %-18s %d, closest centres %.1f m, over the tram track %.0f m2'%(n,len(g),min(LineString(x).distance(LineString(y)) for i,x in enumerate(g) for y in g[i+1:]),unary_union([LineString(x).buffer(1.6,cap_style=2) for x in g]).intersection(RAIL.buffer(1.4)).area))
    print('  tightest pavement by the short road crossing, to the tram: %.1f m; by the tram stop: %.1f m'%tuple(ROAD.intersection(Point(*q).buffer(9)).distance(RAIL.buffer(1.6)) for q in((-51,-11),(10,8))))
def counts():
    ev=[];rows=[]
    for s in NM:
        for t in NM:
            if s!=t:
                c=[[lights(SIDE[s,IN[s][z]],SIDE[t,IN[t][::-1][z if k==0 else 1-z]]) for z in(0,1)] for k in(0,1)];rows.append((s,t,c));ev+=c[0]+c[1]
    tr=[lights(SIDE[s,x],'north') for s in NM for x in IN[s]]
    print('walking across %.2f (%d walks); to the tram stop %.2f'%(sum(ev)/len(ev),len(ev),sum(tr)/len(tr)));[print('  ',*r) for r in rows];print('  tram',tr);J={'LW':'B','LS':'B','YP':'A','BS':'A'};pr=[(x,y) for x in NM for y in NM if x!=y]
    car={q:1 if J[q[0]]==J[q[1]] else 2 for q in pr}                     # one or both of the two junctions
    bike={q:(1 if 'BS' in q else 0)+(1 if ('LW' in q or 'LS' in q) and ('YP' in q or 'BS' in q) else 0) for q in pr}   # over York Place, over Leith Street
    print('driving %.2f'%(sum(car.values())/12),car);print('cycling %.2f'%(sum(bike.values())/12),bike)
    print('waiting points at road crossings:',len(PX)+1)   # the Greenside Row crossing stays in two halves
BL='#0072BC'
at=lambda P,x,y:(P,curve(P).project(Point(x,y)))
STOP=[at(YA,-104,-1),at(YB,-103.4,-4.2),at(BSS,-97.8,32),at(E1,-20.5,-21.3),at(E2,-21.2,-24.5),at(WI,-50.4,-21.3),at(WO,-51.2,-24.4),at(LSN1,-18.6,-56),at(LSN2,-15.4,-56),at(L1,24.5,3),at(L2,22.4,6),at(L3,20.3,8.4)]
# bus stops: x, y, moved or not; from OpenStreetMap
BUS=[(-143,-10,0),(-116,80,0),(-120,58,0),(-29,-113,0),(-10.5,-115,0),(*LineString(side(LK,-9.2)).interpolate(22).coords[0],1)]
def draw():
    f,a=plt.subplots(figsize=(8.2,7.05),layout='constrained');a.set_facecolor('#F4F3EC')
    fill=lambda g,**k:[a.fill(*q.exterior.xy,**k) for q in getattr(g,'geoms',[g]) if q.geom_type=='Polygon']
    for i,e in enumerate(W):
        g=e.get('tags',{});Q=[xy(key(q)) for q in e['geometry']];h=g.get('highway')
        if 'building' in g:a.fill(*zip(*Q),fc='#DDE0DD',ec='#CDD1CE',lw=.5,zorder=1)
        elif h in('residential','unclassified','service'):a.plot(*zip(*Q),c='#D3D7D6',lw=5,zorder=.8,solid_capstyle='round')
    a.plot([-21,-21,-26,-29,-35],[-103,-122,-157,-179,-204],c='#BFC5C5',lw=16,solid_capstyle='butt',zorder=1.9)
    fill(RAIL.buffer(TRAM/2,cap_style=2),fc='#E2E4E0',zorder=2.2)
    for q in getattr(ROAD,'geoms',[ROAD]):
        p=__import__('matplotlib.path',fromlist=['Path']);v=[*q.exterior.coords];c=[1]+[2]*(len(v)-2)+[79]
        for r in q.interiors:v+=[*r.coords];c+=[1]+[2]*(len(r.coords)-2)+[79]
        a.add_patch(__import__('matplotlib.patches',fromlist=['P']).PathPatch(p.Path(v,c),fc='#BFC5C5',ec='#8D9697',lw=.6,zorder=2.4))
    for i in(222,277,234,223,224,278,225,276):
        for s in(.72,-.72):
            o=way(i).parallel_offset(abs(s),'left' if s>0 else 'right')
            if not o.is_empty and o.geom_type=='LineString':a.plot(*o.xy,c='#6B7476',lw=.7,zorder=2.6)
    for g in(BUSBAY,VANBAY):fill(g,fc='#D9C36A' if g is VANBAY else '#BFC5C5',ec='#8D9697',lw=.6,zorder=2.5)
    a.fill([-44,-1,7,13,7,0,-41,-44],[4,16,17,14,13,11,1,2],fc='#8F9A9D',zorder=2.7)
    fill(CT,fc=BL,alpha=.9,zorder=3)
    for l in(C_YP,C_LW):a.plot(*l.xy,c='w',lw=.7,ls=(0,(5,4)),zorder=3.1)
    for l in C_X:
        for s in(1.1,-1.1):a.plot(*l.parallel_offset(abs(s),'left' if s>0 else 'right').xy,c=BL,lw=3,ls=(0,(.8,.6)),zorder=3.3)
    dash=dict(c='w',lw=1,zorder=2.8)
    dd=dict(ls=(0,(4,3)),**dash);ln=lambda P,k,**q:a.plot(*curve(side(P,k)).xy,**q)
    ln(E2,1.6,**dd);ln(WI,1.6,**dash);ln(WO,1.6,**dd);ln(LSN1,-1.6,**dd);ln(LSN2,-1.7,**dash);ln(SA,1.6,**dd);ln(LWC[:8],[0]*5+[.5,1.6,1.6],**dd);ln(LWC[5:8],[-2.2,-1.65,-1.6],**dd);ln(LWC[5:8],[-5,-4.95,-4.9],**dash);ln(BSS,-1.8,**dash);ln(YPC,0,**dd);ln(LWM,.4,**dd)
    def arrow(l,d):
        p,q=l.interpolate(d),l.interpolate(d+4.5);a.annotate('',(q.x,q.y),(p.x,p.y),arrowprops=dict(arrowstyle='-|>,head_width=.17,head_length=.3',color='#3C4648',lw=1),zorder=3.4)
    for P in(YA,YB,YPW,BSS,BSN,L1,L2,NA,NB[4:],LSN1,LSN2,SA,SB):
        l=curve(P)
        for d in np.arange(17 if P is BSN else 9 if P in(SA,SB) else 6,l.length-8,26):arrow(l,d)
    for l in(E1,E2,WI[::-1],WO[::-1]):arrow(LineString(l),10);arrow(LineString(l),24)
    arrow(LineString(L3[5:8]),8)
    for P,_ in PX+TX:
        l=LineString(P);n=0
        for d in np.arange(.3,l.length,1.15):
            p,q=l.interpolate(d),l.interpolate(d+.1);h=math.atan2(q.y-p.y,q.x-p.x)+math.pi/2;a.plot([p.x-1.5*math.cos(h),p.x+1.5*math.cos(h)],[p.y-1.5*math.sin(h),p.y+1.5*math.sin(h)],c='#1B2127' if (P,_) in PX else '#8D9697',lw=1.5,zorder=3.6,solid_capstyle='butt')
        for p in(P[0],P[-1])*((P,_) in PX):a.plot(*p,'o',ms=5,c='#CD4E48',mec='w',mew=.7,zorder=6)
    for P,d in STOP:
        l=curve(P);p,q=l.interpolate(d),l.interpolate(d+.1);h=math.atan2(q.y-p.y,q.x-p.x)+math.pi/2;a.plot([p.x-1.45*math.cos(h),p.x+1.45*math.cos(h)],[p.y-1.45*math.sin(h),p.y+1.45*math.sin(h)],c='w',lw=2.6,zorder=3.5,solid_capstyle='butt')
    for x,y,m in BUS:a.text(x,y,'B',ha='center',va='center_baseline',fontsize=7.5,fontweight='bold',color='w',zorder=8,bbox=dict(boxstyle='circle,pad=.28',fc='#6B2C3E' if m else '#5B6569',ec='w',lw=.8))
    q=VANBAY.centroid;a.text(q.x-8,q.y+3,'Loading\nbay',ha='center',va='center',fontsize=8,zorder=7,color='#1B2127')
    for t in TREES:
        if not t.within(unary_union([ROAD,CT]).buffer(1.2)) and not t.within(BLD):a.plot(t.x,t.y,'o',ms=6,c='#7FA98A',mec='none',alpha=.75,zorder=3.5)
    for t,x,y,r in[('Leith Walk',88,64,57),('York Place',-128,-36,15),('Leith Street',-32,-99,82),('Broughton Street',-122,42,-60),('Omni Centre',52,-18,0),('Tram stop',-19,11,14),('St Mary’s Cathedral',-84,-55,0)]:
        a.text(x,y,t,rotation=r,ha='center',va='center',fontsize=9.5,zorder=7,color='w' if t=='Tram stop' else '#1B2127')
    a.set_xlim(-152,104);a.set_ylim(-126,93);a.set_aspect('equal');a.set_xticks([]);a.set_yticks([])
    a.plot([72,92],[-119,-119],c='#1B2127',lw=2);a.text(82,-116.5,'20 metres',ha='center',fontsize=9)
    for s in a.spines.values():s.set_color('#C9CDC9')
    f.savefig('projects/picardy-junction/picardy-rebuilt.png',dpi=190,facecolor='w')
if __name__=='__main__':checks();counts();draw()

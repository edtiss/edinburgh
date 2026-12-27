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
LK=[(-59,-15),(-40,-20),(-20,-25)]                     # middle lane of the short road
def side(P,k):   # the same line, moved k metres to the left
    o=[]
    for i,(x,y) in enumerate(P):
        a,b=P[max(i-1,0)],P[min(i+1,len(P)-1)];l=math.dist(a,b);o.append((x-(b[1]-a[1])/l*k,y+(b[0]-a[0])/l*k))
    return o
LN,LS_=side(LK,3.2),side(LK,-3.2)
YPE=[(-165,-17.5),(-142,-12.2),(-105,-3.3)];YPW=[(-85,-10),(-96,-12),(-110,-15),(-165,-30)]   # westbound traffic shares the tram track, as it does now
BSS=[(-134,96),(-113.5,59),(-96.4,29.5),(-89.4,17)];BSN=[(-93,18.5),(-99.6,31),(-116.3,60.5),(-137,98)]
LWS1=[(118,126),(97.4,95.5),(67.6,51),(51.6,29.6)];LWS2=[(115.4,128),(94.8,97.3),(65.1,53),(49.3,32)]
LWN=[(33,33),(43,43),(55.8,60.3),(84,103),(101,133)]
LSN1=[(-26,-104),(-21.6,-70),(-17.6,-50)];LSN2=[(-22.8,-104),(-18.4,-70),(-14.4,-50)];LSS=[(-10.8,-50),(-15,-70),(-19.4,-104)]
M={ # the ways through the junction: from, to, line
 ('York Place','Leith Walk'):YPE+[(-96,-.9),(-88,-2.6),(-78,-9),(-69,-11.6)]+LN+[(-8,-20),(9,-4),(19.5,11.5),(24.5,25)]+LWN,
 ('York Place','Leith Street'):YPE+[(-96,-.9),(-88,-2.6),(-78,-9),(-69,-11.6)]+[LN[0],(-45,-17.6),LK[2],(-13,-32),(-10.8,-42)]+LSS,
 ('York Place','Broughton Street'):YPE+[(-98,-.6),(-92.4,5)]+BSN,
 ('Broughton Street','York Place'):BSS+[(-86.5,5),(-89.5,-6)]+YPW[1:],
 ('Broughton Street','Leith Walk'):BSS+[(-80,3),(-71,-7)]+LN+[(-8,-20),(9,-4),(19.5,11.5),(24.5,25)]+LWN,
 ('Broughton Street','Leith Street'):BSS+[(-80,3),(-71,-7)]+[LN[0],(-45,-17.6),LK[2],(-13,-32),(-10.8,-42)]+LSS,
 ('Leith Street','Leith Walk'):LSN2+[(-9,-31),(4,-9),(17.5,8.5),(24.5,25)]+LWN,
 ('Leith Street','York Place'):LSN1+[(-18.2,-41),(-23.5,-32)]+LS_[1::-1]+[(-75,-11.2)]+YPW,
 ('Leith Street','Broughton Street'):LSN1+[(-20,-36),(-34,-25),LK[0],(-75,-4),(-86,8)]+BSN,
 ('Leith Walk','Leith Street'):LWS1+[(36,15.5),(15,-3.5),(-1,-25),(-8.4,-40)]+LSS,
 ('Leith Walk','York Place'):LWS2+[(33.5,18),(14,1),(-4,-17.5)]+LS_[::-1]+[(-75,-11.2)]+YPW,
 ('Leith Walk','Broughton Street'):LWS2+[(33.5,18),(14,1),(-4,-17.5),(-34,-25),LK[0],(-75,-4),(-86,8)]+BSN}
MV={k:curve(v) for k,v in M.items()}
ROAD=unary_union([l.buffer(LANE/2,cap_style=2) for l in MV.values()]).buffer(1.2).buffer(-1.2)
ROAD=unary_union([Polygon(q.exterior,[h for h in q.interiors if Polygon(h).area>60]) for q in getattr(ROAD,'geoms',[ROAD])])
C_YP=curve([(-165,-35.9),(-139,-28.9),(-120,-23.5),(-97,-16.7),(-86,-14.1),(-78,-15.1),(-71,-19.5),(-62,-24),(-42,-29),(-31,-35),(-24.6,-41),(-22.6,-47.5)])
C_LW=curve([(123,127),(104,97),(90,74),(72,46),(56,27),(44,15),(33,7),(24.5,-2),(14,-12),(6,-31),(1,-47),(-2,-57),(-5.5,-82),(-10,-120),(-15,-158),(-18,-180)])
C_X=[LineString([(-22.6,-47.5),(1,-47)]),LineString([(-86,-14.1),(-89.6,6),(-92,14)])]    # cycle crossings, at the lights
CT=unary_union([C_YP,C_LW]).buffer(CYC/2,cap_style=2)
# pedestrian crossings: line, name, what it crosses
PX=[([(-100.5,8),(-94.2,-18.9)],'York Place'),([(-101.2,24.5),(-86.2,24.5)],'Broughton Street'),([(-54.5,-8),(-58.5,-21.6)],'Short road, west'),([(-20.5,-17.6),(-24.5,-32)],'Short road, east'),
    ([(-22,-52.5),(3,-52.5)],'Leith Street'),([(6,5.5),(23.5,-9)],'Leith Walk, by the tram stop'),([(35.5,46.5),(59,21.5)],'Leith Walk')]
TX=[([(-49.5,9),(-46.3,-6.5)],'tram, west end'),([(10.5,24.5),(12.5,17.2)],'tram, north side'),([(11.7,15.5),(13.8,8)],'tram, south side')]
BLD=unary_union([Polygon([xy(key(q)) for q in e['geometry']]).buffer(0) for e in W if 'building' in e.get('tags',{}) and len(e['geometry'])>3])
RAIL=unary_union([way(i) for i in(222,277,234,223,224,278,225,276)])
TREES=[Point(xy(key(e))) for e in N if e['tags'].get('natural')=='tree']
# walking: fewest sets of lights. Pavements that join up are one place
SIDE={('LW','N'):'north',('BS','N'):'north',('BS','W'):'church',('YP','W'):'church',('YP','C'):'cathedral',('LS','C'):'cathedral',('LW','O'):'omni',('LS','O'):'omni'}
WALK=[('north','church'),('church','cathedral'),('north','stop'),('stop','island'),('north','island'),('island','cathedral'),('island','omni'),('cathedral','omni'),('north','omni')]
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
    print('room to queue on the short road: %.0f m'%(LineString(LK).length-4))
def counts():
    ev=[];rows=[]
    for s in NM:
        for t in NM:
            if s!=t:
                c=[[lights(SIDE[s,IN[s][z]],SIDE[t,IN[t][::-1][z if k==0 else 1-z]]) for z in(0,1)] for k in(0,1)];rows.append((s,t,c));ev+=c[0]+c[1]
    tr=[lights(SIDE[s,x],'stop') for s in NM for x in IN[s]]
    print('walking across %.2f (%d walks); to the tram stop %.2f'%(sum(ev)/len(ev),len(ev),sum(tr)/len(tr)));[print('  ',*r) for r in rows];print('  tram',tr);J={'LW':'B','LS':'B','YP':'A','BS':'A'};pr=[(x,y) for x in NM for y in NM if x!=y]
    car={q:1 if J[q[0]]==J[q[1]] else 2 for q in pr}                     # one or both of the two junctions
    bike={q:(1 if 'BS' in q else 0)+(1 if ('LW' in q or 'LS' in q) and ('YP' in q or 'BS' in q) else 0) for q in pr}   # over York Place, over Leith Street
    print('driving %.2f'%(sum(car.values())/12),car);print('cycling %.2f'%(sum(bike.values())/12),bike)
    print('crossing points:',len(PX),'on roads,',len(TX),'over the tram')
BL='#0072BC'
at=lambda P,x,y:(P,curve(P).project(Point(x,y)))
STOP=[at(YPE,-105,-3.3),at(BSS,-97.8,32),at(LN,-26,-20.3),at(LK,-26,-23.5),at(LK,-51.5,-17.1),at(LS_,-51.5,-20.3),at(LSN1,-18.6,-56),at(LSN2,-15.4,-56),at(LWS1,56,35),at(LWS2,53.8,37.4)]
def draw():
    f,a=plt.subplots(figsize=(8.2,6.95),layout='constrained');a.set_facecolor('#F4F3EC')
    fill=lambda g,**k:[a.fill(*q.exterior.xy,**k) for q in getattr(g,'geoms',[g]) if q.geom_type=='Polygon']
    for i,e in enumerate(W):
        g=e.get('tags',{});Q=[xy(key(q)) for q in e['geometry']];h=g.get('highway')
        if 'building' in g:a.fill(*zip(*Q),fc='#DDE0DD',ec='#CDD1CE',lw=.5,zorder=1)
        elif h in('residential','unclassified','service'):a.plot(*zip(*Q),c='#D3D7D6',lw=5,zorder=.8,solid_capstyle='round')
    a.plot([-21,-21,-26,-29,-35],[-100,-122,-157,-179,-204],c='#BFC5C5',lw=16,solid_capstyle='butt',zorder=1.9)
    fill(RAIL.buffer(TRAM/2,cap_style=2),fc='#E2E4E0',zorder=2.2)
    for q in getattr(ROAD,'geoms',[ROAD]):
        p=__import__('matplotlib.path',fromlist=['Path']);v=[*q.exterior.coords];c=[1]+[2]*(len(v)-2)+[79]
        for r in q.interiors:v+=[*r.coords];c+=[1]+[2]*(len(r.coords)-2)+[79]
        a.add_patch(__import__('matplotlib.patches',fromlist=['P']).PathPatch(p.Path(v,c),fc='#BFC5C5',ec='#8D9697',lw=.6,zorder=2.4))
    for i in(222,277,234,223,224,278,225,276):
        for s in(.72,-.72):
            o=way(i).parallel_offset(abs(s),'left' if s>0 else 'right')
            if not o.is_empty and o.geom_type=='LineString':a.plot(*o.xy,c='#6B7476',lw=.7,zorder=2.6)
    a.fill([-44,-1,7,13,7,0,-41,-44],[4,16,17,14,13,11,1,2],fc='#8F9A9D',zorder=2.7)
    fill(CT,fc=BL,alpha=.9,zorder=3)
    for l in(C_YP,C_LW):a.plot(*l.xy,c='w',lw=.7,ls=(0,(5,4)),zorder=3.1)
    for l in C_X:
        for s in(1.1,-1.1):a.plot(*l.parallel_offset(abs(s),'left' if s>0 else 'right').xy,c=BL,lw=3,ls=(0,(.8,.6)),zorder=3.3)
    dash=dict(c='w',lw=1,zorder=2.8)
    for P,s in((LK,1.6),(LK,-1.6)):a.plot(*zip(*side(P,s)),ls=(0,(4,3)),**dash)
    a.plot(*zip(*side(LSN1,-1.6)),ls=(0,(4,3)),**dash);a.plot(*zip(*side(LSN2,-1.7)),**dash);a.plot(*zip(*side(LWS1,-1.6)),ls=(0,(4,3)),**dash);a.plot(*zip(*side(BSS,-1.8)),**dash)
    def arrow(l,d):
        p,q=l.interpolate(d),l.interpolate(d+4.5);a.annotate('',(q.x,q.y),(p.x,p.y),arrowprops=dict(arrowstyle='-|>,head_width=.17,head_length=.3',color='#3C4648',lw=1),zorder=3.4)
    for P in(YPE,YPW,BSS,BSN,LWS1,LWS2,LWN,LSN1,LSN2,LSS):
        l=curve(P)
        for d in np.arange(17 if P is BSN else 6,l.length-8,26):arrow(l,d)
    for l in(LineString(LN),LineString(LS_[::-1])):arrow(l,8);arrow(l,24)
    arrow(LineString(LK),26);arrow(LineString(LK[::-1]),24)
    for P,_ in PX+TX:
        l=LineString(P);n=0
        for d in np.arange(.3,l.length,1.15):
            p,q=l.interpolate(d),l.interpolate(d+.1);h=math.atan2(q.y-p.y,q.x-p.x)+math.pi/2;a.plot([p.x-1.5*math.cos(h),p.x+1.5*math.cos(h)],[p.y-1.5*math.sin(h),p.y+1.5*math.sin(h)],c='#1B2127',lw=1.5,zorder=3.6,solid_capstyle='butt')
        for p in(P[0],P[-1]):a.plot(*p,'o',ms=5,c='#CD4E48',mec='w',mew=.7,zorder=6)
    for P,d in STOP:
        l=curve(P);p,q=l.interpolate(d),l.interpolate(d+.1);h=math.atan2(q.y-p.y,q.x-p.x)+math.pi/2;a.plot([p.x-1.45*math.cos(h),p.x+1.45*math.cos(h)],[p.y-1.45*math.sin(h),p.y+1.45*math.sin(h)],c='w',lw=2.6,zorder=3.5,solid_capstyle='butt')
    for t in TREES:
        if not t.within(unary_union([ROAD,CT]).buffer(1.2)) and not t.within(BLD):a.plot(t.x,t.y,'o',ms=6,c='#7FA98A',mec='none',alpha=.75,zorder=3.5)
    for t,x,y,r in[('Leith Walk',88,64,57),('York Place',-125,-33,15),('Leith Street',-31,-88,82),('Broughton Street',-122,42,-60),('Omni Centre',52,-18,0),('Tram stop',-19,11,14),('St Mary’s Cathedral',-84,-55,0)]:
        a.text(x,y,t,rotation=r,ha='center',va='center',fontsize=9.5,zorder=7,color='w' if t=='Tram stop' else '#1B2127')
    a.set_xlim(-136,104);a.set_ylim(-108,92);a.set_aspect('equal');a.set_xticks([]);a.set_yticks([])
    a.plot([72,92],[-101,-101],c='#1B2127',lw=2);a.text(82,-98.5,'20 metres',ha='center',fontsize=9)
    for s in a.spines.values():s.set_color('#C9CDC9')
    f.savefig('projects/picardy-junction/picardy-rebuilt.png',dpi=190,facecolor='w')
if __name__=='__main__':checks();counts();draw()

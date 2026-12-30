# The rebuilt junction, drawn to scale over today's kerbs from OpenStreetMap (osm.py), with checks that it fits.
# New lanes are 3.2 m and the new two-way cycle track 3 m, checked against the Edinburgh Street Design Guidance (C4, G4, PT1). No traffic has been modelled. Run from the top folder:
# python projects/picardy-junction/pipeline/design.py
import sys
sys.path.insert(0,'projects/picardy-junction/pipeline')
from osm import *
from shapely.ops import nearest_points
LANE,CYC=3.2,3.0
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
side=off
LK=[(-59,-19),(-40,-24),(-20,-28)]                     # the short road: two lanes each way, measured from the inner westbound lane
E1,E2,WI,WO=side(LK,6.4),side(LK,3.2),LK,side(LK,-3.2)
YPC=[(-181.4,-25.9),(-165.5,-21.2),(-112,-5),(-100.9,-1.8)]
YA,YB=side(YPC,1.6),side(YPC,-1.6);YPW=[(-83.9,-10.2),(-92.8,-11.8),(-103.7,-14.5),(-153.1,-29.9)]   # westbound traffic shares the tram track, as it does now
OS=[(-147,113),(-136.5,98.2),(-121.2,70.2),(-110.8,51.4),(-88.4,15.3)]   # Broughton Street: two lanes south, one north, as now
B1,B2,BN=side(OS,4.1),side(OS,1.4),side(OS[::-1],2.2)
LWC=[(118.6,136.4),(96.8,97),(80.7,70.2),(65.4,50.3),(52.5,33.7),(39.2,20.9),(28,11),(18.3,2.2),(5,-9.3)]   # two lanes in, three at the lights, as now
L1,L2,L3=off(LWC,[1.6]*5+[2,2.4,2.4,2.8]),off(LWC,[-1.6]*5+[-1.2,-.8,-.8,-.4]),off(LWC,[-1.6]*5+[-3.4,-4,-4,-3.6])
LWM=[(45.4,46.9),(55.2,60.1),(75,89.3),(90.6,114.1),(101.7,134.6)];NBX=[(13.2,8),(20.2,15.2),(27.2,23.8),(34.5,34.3)]
NA,NB=NBX+[(40.5,43)]+side(LWM,1.6)[1:],NBX+[(42.5,42.5)]+side(LWM,-1.6)[1:]
LSC=[(-9.8,-41),(-12.2,-54.4),(-14.1,-71.6),(-15.8,-86),(-19.6,-109.5)]   # Leith Street as one road, two lanes each way: its centre line, heading south
LSS=side(LSC,3.2);LSN=side(LSC,-3.2)[:0:-1]
N1,N2=side(LSN,1.6),side(LSN,-1.6);S1,S2=side(LSS,1.6),side(LSS,-1.6)
IA,IB=[(-88,-1.5),(-78,-6.8),(-68,-10.2)],[(-88,-5),(-78,-10.3),(-68.5,-13.6)]   # across the York Place junction
M={ # the ways through the junction: from, to, line
 ('York Place','Leith Walk'):YA+IA+E1+[(-7.5,-17),(3.5,-4)]+NA,
 ('York Place','Leith Street'):YB+IB+E2+[(-12.5,-31)]+S2,
 ('York Place','Broughton Street'):YA+[(-94.5,3)]+BN,
 ('Broughton Street','York Place'):B2+[(-85,4),(-86,-5)]+YPW[1:],
 ('Broughton Street','Leith Walk'):B1+[(-78.5,3),(-70,-7.5)]+E1+[(-7.5,-17),(3.5,-4)]+NA,
 ('Broughton Street','Leith Street'):B2+[(-81,1),(-71,-11)]+E2+[(-12.5,-31)]+S2,
 ('Leith Street','Leith Walk'):N2+[(-10.5,-37),(-3.5,-20),(4,-6)]+NB,
 ('Leith Street','York Place'):N1+[(-19,-44),(-24.5,-34.5)]+WO[1::-1]+[(-74,-13)]+YPW,
 ('Leith Street','Broughton Street'):N1+[(-18,-42),(-23,-32)]+WI[1::-1]+[(-77,-7),(-87,6)]+BN,
 ('Leith Walk','Leith Street'):L1+[(1,-20),(-2.6,-32)]+S1,
 ('Leith Walk','York Place'):L2+[(-3,-19),(-10.5,-27)]+WO[::-1]+[(-74,-13)]+YPW,
 ('Leith Walk','Broughton Street'):L3+[(-6,-17.5),(-12.5,-24.5)]+WI[::-1]+[(-77,-7),(-87,6)]+BN}
MV={k:curve(v) for k,v in M.items()}
ZONE=Polygon([(-79,-30),(-79,12),(-60,16),(-52,20),(30,45),(43,49),(49,37),(43,20),(20,-2),(3,-30),(-3,-53),(-8,-80),(-10.5,-95),(-23.9,-96),(-28,-119),(-36,-119),(-36,-80),(-34,-66),(-46,-58),(-60,-30)])   # where today's roads would be replaced
LINESU=unary_union([l.buffer(LANE/2,cap_style=2) for l in MV.values()])
KEEP=TODAY.difference(ZONE)
def bay(P,k,d0,d1,w,t,sx=1):   # a bay beside a lane: k is the kerb, w how far it is set back, t the length of the sloping ends. It reaches 1.5 m into the lane, so there is no gap
    l=lambda q,d:LineString(side(P,q)).interpolate(d).coords[0];u=1 if k>0 else -1
    return Polygon([*[l(k-u*1.5,d) for d in np.linspace(d0,d1,12)],*[l(k+u*w,d) for d in np.linspace(d1-t,d0+t,12)]]).buffer(0)
# buses stop at the kerb, in the lane nearest to it, so the kerb runs straight and there is nothing to pull out of
def stopbox(P,k,d0,d1):
    e=[LineString(side(P,k+w)) for w in(-1.4,1.4)];return Polygon([*[e[0].interpolate(d).coords[0] for d in np.linspace(d0,d1,12)],*[e[1].interpolate(d).coords[0] for d in np.linspace(d1,d0,12)]])
BUSBAY=stopbox(LK,-3.2,9.5,32)                         # moved about 15 metres from today's stop
BUSBAY2=stopbox(LK,6.4,9.5,32)                          # a new stop opposite, on the tram stop side
VANBAY=bay(NA,1.6,30,49,2.6,5)                         # loading, where the old north road joined Leith Walk
ROAD=unary_union([LINESU.intersection(ZONE.buffer(3)),KEEP,VANBAY,LineString([(-34,-73),(-19,-74.3)]).buffer(2.4,cap_style=2)]).buffer(1.5).buffer(-2.3).buffer(.8).difference(BLD)
ROAD=unary_union([ROAD,ROAD.buffer(5).buffer(-5).intersection(ZONE.buffer(-4)).intersection(box(-79,-80,4,-6))]).buffer(-1).buffer(1)   # rounder corners at the kerb
ROAD=unary_union([Polygon(q.exterior,[h for h in q.interiors if Polygon(h).area>(110 if Polygon(h).within(ZONE.buffer(4)) else 5)]) for q in getattr(ROAD,'geoms',[ROAD]) if q.area>50])
C_YP=curve([(-88,-14.3),(-82.5,-13.7),(-77,-15.9),(-71.5,-21.5),(-65,-29),(-55,-33.8),(-45,-37.2),(-38,-40.8),(-31,-44.6),(-25,-47.6),(-20.5,-48.5)])
C_X=LineString([(-23,-48.3),(-2.5,-48),(1.8,-47.9)])    # two-way cycle crossing of Leith Street, at the lights
# into Broughton Street, one way: over York Place beside the pedestrian crossing and straight into the northbound lane, as the pavement by the church is only about 3 m wide
C_IN=curve([(-88.6,-16),(-89.4,-10.5),(-90.4,-3),(-90.3,3),(-89.8,8.6)])
# out of Broughton Street, one way: along the pavement north of the tram tracks, then straight over the tracks and the road beside the pedestrian crossing
C_OUT=curve([(-84.2,12),(-79,10.2),(-72.5,9.6),(-66.5,9.4),(-62.6,7.2),(-60.9,3),(-60.2,-3),(-59.7,-10),(-59.6,-18),(-60.1,-25),(-60.6,-31.5)])
OLDCYC=CYCLE.difference(Polygon([(-85,-9),(-85,-17),(-60,-30),(-33,-49),(-33,-86),(-11.5,-86),(-8.6,-82),(-7.4,-72),(-8,-52),(13,0),(17,-3),(40,12),(20,32),(-90,25)]))
TRK=[(C_YP,CYC),(C_X,CYC),(C_IN,2),(C_OUT,2)]
NEWCYC=unary_union([l.buffer(w/2,cap_style=2,join_style=1) for l,w in TRK]+[OLDCYC]).buffer(1.2).buffer(-1.2)      # rounded where tracks meet
CT=unary_union([q for q in getattr(NEWCYC.difference(ROAD.buffer(.05)),'geoms',[NEWCYC.difference(ROAD.buffer(.05))]) if q.area>2])
WALK_=unary_union([WALKWAY,ZONE.difference(TRAMS)])
# pedestrian crossings: line, name
PX=[([(-97.9,5.2),(-92.4,-17)],'York Place'),([(-92,9),(-81.2,14.6)],'Broughton Street'),([(-51.2,-11.2),(-55,-26.6)],'Short road'),
    ([(-21.5,-53.5),(-2,-53.5)],'Leith Street'),([(8.8,9.3),(23,-6.6)],'Leith Walk, by the tram stop')]
TX=[([(-49.5,9),(-46.3,-6.5)],'west end'),([(10.5,24.5),(12.5,17.2)],'north side'),([(8.6,15),(10.1,9.6)],'south side')]
TREES=[p for p,t in PTS if t.get('natural')=='tree']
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
    v=box(VIEW[0],VIEW[2],VIEW[1],VIEW[3]);a,b=TODAY.intersection(v).area,ROAD.intersection(v).area;z=ZONE.buffer(3)
    print('road space in view: today %.0f m2, rebuilt %.0f m2 (%+.0f%%); in the part that changes: %.0f and %.0f m2'%(a,b,100*(b/a-1),TODAY.intersection(z).area,ROAD.intersection(z).area))
    lm=sum(l.intersection(z).length*float(t.get('lanes',1)) for l,t in MAIN);new=unary_union([l.buffer(.05) for l in MV.values()])
    print('lane length today in that part: %.0f m'%lm)
    x=LINESU.difference(ROAD);print('lanes outside the drawn road: %.0f m2'%x.area,[(round(q.centroid.x),round(q.centroid.y),round(q.area)) for q in getattr(x,'geoms',[x]) if q.area>2])
    x=ROAD.difference(ZONE.buffer(3)).difference(TODAY.buffer(.8));print('kerbs moved outside the rebuilt part: %.0f m2'%x.area,[(round(q.centroid.x),round(q.centroid.y),round(q.area)) for q in getattr(x,'geoms',[x]) if q.area>2])
    for n,g in(('road',ROAD),('cycle track',CT),('bus stop',BUSBAY),('bus stop opposite',BUSBAY2),('loading bay',VANBAY)):print(' ',n,'over building %.1f m2, over cycle track %.1f m2, to building %.1f m'%(g.intersection(BLD).area,0 if n=='cycle track' else g.intersection(CT).area,g.distance(BLD)))
    x=ROAD.intersection(CT);print('  road/track overlap at',[(round(q.centroid.x),round(q.centroid.y),round(q.area,1)) for q in getattr(x,'geoms',[x]) if q.area>.3])
    print('loading bay inside today\'s road: %.0f%%'%(100*VANBAY.intersection(TODAY).area/VANBAY.area),'length %.0f'%LineString(VANBAY.minimum_rotated_rectangle.exterior.coords[1:3]).length)
    print('new cycle track to building %.1f m, to bus bay %.1f m; short road to tram track %.1f m'%(C_YP.buffer(1.5).distance(BLD),C_YP.buffer(1.5).distance(BUSBAY),LINESU.intersection(box(-57,-40,-22,0)).distance(RAIL.buffer(1.6))))
    for k,l in MV.items():
        c=np.array(l.coords);r=1e9
        for i in range(12,len(c)-12):
            p,q,d=c[i-12],c[i],c[i+12];A=abs((q[0]-p[0])*(d[1]-p[1])-(q[1]-p[1])*(d[0]-p[0]))/2
            if A>1e-6:
                R=math.dist(p,q)*math.dist(q,d)*math.dist(p,d)/(4*A)
                if R<r:r,w=R,q
        print('  %-36s tightest curve %3.0f m at (%d,%d)'%(' to '.join(k),r,*w))
    for P,n in PX:l=LineString(P);print('  crossing: %-46s road to cross %.1f m, end to end %.1f m'%(n,l.intersection(ROAD).length,l.length))
    print('new stop opposite to tram track %.1f m, to west tram crossing %.1f m'%(BUSBAY2.distance(RAIL.buffer(1.6)),BUSBAY2.distance(LineString(TX[0][0]))));print('bus stop moves %.0f m'%math.dist(NEWBUS[-2][:2],(-62,-29)));print('trees in the way:',len(lost()));print('room to queue on the short road, each lane: %.0f m'%(LineString(LK).length-8))
    for n,g in {'York Place in':(YA,YB),'Broughton Street in':(B1,B2),'short road':(E1,E2,WI,WO),'Leith Walk lights':(L1[6:8],L2[6:8],L3[6:8],NBX[:2]),'Leith Walk out':(NA[5:],NB[5:]),'Leith Street':(N1,N2),'Leith Street out':(S1,S2)}.items():print('  lanes on %-20s %d, closest centres %.1f m'%(n,len(g),min(LineString(x).distance(LineString(y)) for i,x in enumerate(g) for y in g[i+1:])))
lost=lambda:[t for t in TREES if Point(t).within(unary_union([ROAD,CT]).buffer(1)) and Point(t).within(ZONE.buffer(6))]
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
    print('waiting points at road crossings:',len(PX))
BUS=[(*p,0) for p,t in PTS if t.get('highway')=='bus_stop' and VIEW[0]<p[0]<VIEW[1] and VIEW[2]<p[1]<VIEW[3]]
NEWBUS=[b for b in BUS if math.dist(b[:2],(-62,-29))>6]+[(*LineString(side(LK,-7.4)).interpolate(20).coords[0],1),(*LineString(side(LK,10.8)).interpolate(22).coords[0],1)]
dash,dd=dict(c='mark'),dict(c='mark gap')   # solid and dashed lines on the road
def blue(a,l,w,road):   # where a track crosses a road: darker blue with white dashes, from kerb to kerb
    a.area(l.buffer(w/2,cap_style=2).intersection(road),'cross',3.2)
    for k in('left','right'):
        e=l.parallel_offset(w/2-.15,k).intersection(road)
        for q in getattr(e,'geoms',[e]):
            if q.length>1:a.line(q.coords,'edge',3.3)
def new_map(a):
    ground(a,ROAD,CT,WALK_,lost())
    a.area(VANBAY.difference(LINESU).intersection(ROAD.buffer(-.15)),'load',2.6)
    for q in(BUSBAY,BUSBAY2):a.line(q.exterior.coords,'box',2.8)   # where buses stop
    for l,w in TRK[1:]:blue(a,l,w,ROAD)
    for l,D_ in((C_IN,(8,18)),(C_OUT,(7,19,40))):
        for d in D_:arrow(a,l,d)
    ln=lambda P,k,**q:a.line(curve(side(P,k)).coords,z=2.8,**q)
    ln(E2,1.6,**dd);ln(WI,1.6,**dash);ln(WO,1.6,**dd);ln(LSN,0,**dd);ln(LSS[1:],0,**dd);ln(LSC[1:],0,**dash);ln(LWC[:8],[0]*5+[.4,.8,.8],**dd);ln(LWC[5:8],[-2.3,-2.4,-2.4],**dd);ln(LWC[5:8],[-5.3,-5.7,-5.7],**dash);ln(YPC,0,**dd);ln(LWM,0,**dd);ln(OS,2.75,**dd);ln(OS,-.3,**dash)
    for P,o,g in[(YA,6,26),(YB,6,26),(YPW,8,26),(B1,18,24),(B2,18,24),(BN,14,26),(L1,46,26),(L2,46,26),(NA[4:],22,26),(NB[4:],22,26),(N1,6,30),(N2,6,30),(S1,17,60),(S2,17,60),(E1,10,14),(E2,10,14),(WI[::-1],6,14),(WO[::-1],6,14)]:
        l=curve(P)
        for d in np.arange(o,l.length-8,g):arrow(a,l,d)
    for P,_ in PX:stripes(a,P)
    for P,_ in TX:stripes(a,P,'zeb over-tram')
    for P,x,y in[(YA,-104,-1),(YB,-103.4,-4.2),(B1,-86.3,19.9),(B2,-88.6,18.4),(E1,-20.5,-21.3),(E2,-21.2,-24.5),(WI,-50.4,-21.3),(WO,-51.2,-24.4),(N1,-17.4,-57),(N2,-14.2,-57),(L1,24.5,5),(L2,22.4,7.4),(L3,20.3,9.6)]:
        l=curve(P);d=l.project(Point(x,y));p,q=l.interpolate(d),l.interpolate(d+.1);bar(a,p.x,p.y,math.degrees(math.atan2(q.y-p.y,q.x-p.x)))
    q=VANBAY.centroid;a.text((q.x-21,q.y-1),'Loading bay','lab');a.line([(q.x-9.5,q.y-.8),(q.x-1,q.y)],'leader',7)
    finish(a,LAB,NEWBUS)
# today's road crossings, as counted in walking.py
TODAYX=[[(27.6,41),(26,33.5)],[(11.4,28.6),(13,21.8)],[(14.6,4),(20.6,-4)],[(-57.8,12.6),(-56,3.6)],[(-53.6,-11.4),(-68,-16)],[(-92,9),(-81.2,14.6)],[(-97.6,4.4),(-95.4,-4.5)],[(-85.5,-6),(-83.4,-13.6)],[(-33,-81.5),(-23.5,-82)],[(-17,-83.5),(-6,-84.5)],[(-22.5,-41.5),(-21,-54.5)]]
# today's cycle crossings and lanes through the junction: line, width. From OpenStreetMap, placed on the red surfacing in the aerial photo where it shows
TODAYC=[(curve([(-62.5,-11),(-65,-7.5),(-68,-4.4),(-72,-3.2),(-77,-2.6),(-80.3,.4),(-85,6.5)]),1.7),   # past the cathedral into Broughton Street
 (LineString([(-73,-12.6),(-66,-11),(-53,-7.6)]),2.6),                                             # York Place to the middle
 (LineString([(-58.1,13.8),(-55.8,2.4)]),4.6),                                                      # north side, shared with pedestrians
 (curve([(15.5,27.6),(20,27.4),(24.5,26),(28,23),(29.8,19),(30,15),(29.3,11),(29,6)]),1.7),        # north side to the track by the Omni Centre
 (curve([(9.5,3.6),(12,2.4),(14.6,-.4),(16.2,-3.4),(17.5,-6.5)]),2.6),                             # middle to the Omni Centre
 (LineString([(-25.2,-41),(-23.6,-58)]),2.4),(LineString([(-32,-76.6),(-22,-76.4)]),2.4),(LineString([(-17,-75.8),(-7,-77.4)]),2.4)]   # over Leith Street
def old_map(a):
    ground(a,TODAY,CYCLE,WALKWAY)
    for l,t in MAIN:
        P=list(l.coords)
        if t.get('name')=='Broughton Street':
            Q=side(OS,2.75);a.line(Q,z=2.8,**dd);a.line(side(OS,-.3),z=2.8,**dash);continue
        n=int(t.get('lanes',1))
        if t.get('lanes:backward'):n=0
        for k in range(1,n):a.line(side(P,(k-n/2)*3.1),z=2.8,**dd)
        if l.length>14:
            for k in range(n):arrow(a,LineString(side(P,(k-(n-1)/2)*3.1)),l.length/2-2)
    for P in(B1,B2,BN):arrow(a,LineString(P),45)
    for l,w in TODAYC:blue(a,l,w,TODAY)
    for P in TODAYX:stripes(a,P)
    finish(a,LAB,BUS)
if __name__=='__main__':
    checks();counts()
    for n,g,t in(('today',old_map,'Map of the junction today, from OpenStreetMap, with every lane, crossing, cycle track and bus stop'),
      ('rebuilt',new_map,'Map of the simpler junction, drawn to scale: two sets of junction lights joined by one short road south of the tram stop, with every lane, crossing, cycle track and bus stop, and a loading bay on Leith Walk')):
        a=Map(VIEW,3.2);g(a);open(f'projects/picardy-junction/picardy-{n}.svg','w').write(a.out(t,'pm-plan')+'\n')

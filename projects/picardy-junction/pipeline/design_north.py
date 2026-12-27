# A second rebuilt junction, to compare with design.py: this one keeps the road by the shops and takes out the one in front of the
# cathedral, like the Y junction the council looked at in 2014. Same rules and checks. No traffic has been modelled. Run from the top folder:
# python projects/picardy-junction/pipeline/design_north.py
import sys
sys.path.insert(0,'projects/picardy-junction/pipeline')
from design import *
import design as DS
u=np.array([53.5,16.2]);u=u/np.hypot(*u);nn=np.array([-u[1],u[0]])
EDGE={-65:12.1,-45:10.8,-25:9.9,-5:9.0,8:8.4}                      # metres from the middle of the tram stop to the edge of the northern track
def nr(k):return [tuple(np.array([x,(x+20)*u[1]/u[0]+4])+nn*(e+.4+1.6+3.2*k)) for x,e in EDGE.items()]   # road by the shops: 0 and 1 go west, 2 and 3 east
K=[nr(k) for k in range(3)]                                        # road by the shops: one lane west (0) and two east (1, 2)
Q=L1[5:]+[(1,-20),(-2.6,-32)]+S1                                   # Leith Street, southbound lane beside the Omni Centre
SO,SI,NI,NO=Q,side(Q,-3.2),side(Q,-6.4)[::-1],side(Q,-9.6)[::-1]
KEEP=unary_union([PLATFORM,TRAMS.intersection(box(-60,-20,20,40))])
def turn(a,b):   # the widest circular turn from the last leg of a to the first leg of b that stays clear of the tram stop
    p,q=np.array(a[-2],float),np.array(a[-1],float);r,t=np.array(b[0],float),np.array(b[1],float);d=(q-p)/np.hypot(*(q-p));e=(t-r)/np.hypot(*(t-r))
    m=np.linalg.solve(np.array([d,-e]).T,r-p);X=p+d*m[0];th=math.acos(np.clip(d@e,-1,1));best=None
    for R in np.arange(4,30,.25):
        T=R*math.tan(th/2);A,B=X-d*T,X+e*T;c=np.array([-d[1],d[0]])*(1 if d[0]*e[1]-d[1]*e[0]>0 else -1);C=A+c*R
        a0=math.atan2(*(A-C)[::-1]);w=(math.atan2(*(B-C)[::-1])-a0+math.pi)%(2*math.pi)-math.pi
        arc=[tuple(C+R*np.array([math.cos(a0+w*f),math.sin(a0+w*f)])) for f in np.linspace(0,1,9)]
        if LineString(arc).buffer(1.6).intersects(KEEP):break
        best=(R,arc)
    TURNS.append(best[0]);k=best[1]
    keepa=[x for x in a if (np.array(x)-k[0])@d<-2];keepb=[x for x in b if (np.array(x)-k[-1])@e>2]
    return keepa+k+keepb
TURNS=[]
LI=[L1[:6],off(LWC,[-1.6]*5+[-1.2,-.8,-.8,-.4])[:5]]
toW=[(-83.9,-10.2)]+YPW[1:];W0=K[0][::-1];EAST=[(20,34.2),(32,38.8),(41,46)]+side(LWM,1.6)[1:];toB=[(-79,6),(-86.5,10)]+BN
M={('York Place','Leith Walk'):YA+K[2]+EAST,
 ('York Place','Leith Street'):turn(YB+K[1],SI)+[],
 ('York Place','Broughton Street'):YA+[(-94.5,3)]+BN,
 ('Broughton Street','York Place'):B2+[(-85,4),(-86,-5)]+YPW[1:],
 ('Broughton Street','Leith Walk'):B1+K[2]+EAST,
 ('Broughton Street','Leith Street'):turn(B2+K[1],SI),
 ('Leith Street','Leith Walk'):NI[:-1]+[(33.8,23.6),(40.3,34)]+side(LWM,-1.6),
 ('Leith Street','York Place'):turn(NO,W0+toW),
 ('Leith Street','Broughton Street'):turn(NO,W0+toB),
 ('Leith Walk','Leith Street'):LI[0]+Q[1:],
 ('Leith Walk','York Place'):LI[1]+[(39,30.6),(24,27.2)]+W0+toW,
 ('Leith Walk','Broughton Street'):LI[1]+[(39,30.6),(24,27.2)]+W0+toB}
MV={k:curve(v) for k,v in M.items()}
ZONE=Polygon([(-80,-30),(-80,5),(-84,14),(-78,26),(18,54),(44,56),(50,46),(46,16),(24,-4),(3,-30),(-3,-53),(-8,-80),(-10.5,-95),(-23.9,-96),(-28,-119),(-36,-119),(-36,-80),(-34,-66),(-46,-58),(-60,-30)])
LINESU=unary_union([l.buffer(1.6,cap_style=2) for l in MV.values()])
ROAD=unary_union([LINESU.intersection(ZONE.buffer(3)),TODAY.difference(ZONE),LineString([(-34,-73),(-19,-74.3)]).buffer(2.4,cap_style=2)]).buffer(1.5).buffer(-2.3).buffer(.8)
ROAD=unary_union([Polygon(q.exterior,[h for h in q.interiors if Polygon(h).area>60 and not box(15,20,46,52).contains(Polygon(h).centroid)]) for q in getattr(ROAD,'geoms',[ROAD]) if q.area>50]).difference(PLATFORM)
OVER=ROAD.intersection(BLD).area
ROAD=ROAD.difference(BLD)
C_P=curve([(-88,-14.8),(-80,-14.4),(-70,-13.4),(-56,-10.2),(-40,-6.3),(-22,-1.6),(-10,.8),(-3.5,.2)])
C_X=LineString([(-3.5,.2),(12.6,-14.6)])
BUSBAY=inset(NO,3.1,58,75,3.2,2.5)
CT=unary_union([OLDCYC,C_P.buffer(CYC/2,cap_style=2)]).difference(ROAD.buffer(.4)).buffer(-.7).buffer(.7)
WALK_=unary_union([WALKWAY,ZONE.difference(TRAMS)])
PX=[([(-100.5,3.6),(-94.6,-17.2)],'York Place'),([(-101,24),(-84.5,24)],'Broughton Street'),([(-52.2,22.6),(-48.7,9.6)],'by the shops, west'),([(-5.1,31.6),(-1.4,18.8)],'by the shops, east'),([(-7.5,-3.6),(9.2,-19)],'Leith Street')]
BUS=[b for b in DS.BUS if math.dist(b[:2],(-62,-29))>6]+[(*LineString(side(NO,7.6)).interpolate(66).coords[0],1)]
DS.WALK=[('north','church'),('church','cathedral'),('north','cathedral'),('cathedral','omni')]   # the tram stop is now on the cathedral side
DS.PX=PX
def checks():
    z=box(VIEW[0],VIEW[2],VIEW[1],VIEW[3]);a,b,c=(g.intersection(z).area for g in(TODAY,ROAD.union(BUSBAY),DS.ROAD.union(DS.BUSBAY)))
    print('road space: today %.0f, this one %.0f (%+.0f%%), the short-road one %.0f (%+.0f%%)'%(a,b,100*(b/a-1),c,100*(c/a-1)))
    zz=ZONE.union(DS.ZONE);print('in the part either would change: %.0f, %.0f, %.0f'%tuple(g.intersection(zz).area for g in(TODAY,ROAD.union(BUSBAY),DS.ROAD.union(DS.BUSBAY))))
    print('road that would hit buildings %.1f m2; over cycle track %.1f; over tram platform %.1f'%(OVER,ROAD.intersection(CT).area,ROAD.intersection(PLATFORM).area))
    x=LINESU.difference(ROAD).intersection(ZONE);print('lanes that do not fit %.0f m2'%x.area,[(round(q.centroid.x),round(q.centroid.y),round(q.area)) for q in getattr(x,'geoms',[x]) if q.area>1])
    for t,g in(('today',TODAY),('this one',ROAD)):
        w=[]
        for p in range(-66,25,4):
            b=np.array([p,(p+20)*u[1]/u[0]+4.]);l=LineString([b,b+nn*60]);r=l.intersection(g);h=l.intersection(BLD)
            k=max(l.project(Point(c)) for q in getattr(r,'geoms',[r]) if q.geom_type=='LineString' for c in q.coords);w.append(round(l.project(nearest_points(Point(b),h)[1])-k,1))
        print('pavement by the shops',t,'narrowest %.1f'%min(w),w)
    print('turns round the end of the tram stop, metres:',[float(t) for t in TURNS])
    for k,l in MV.items():
        c=np.array(l.coords);r=1e9
        for i in range(12,len(c)-12):
            p,q,d=c[i-12],c[i],c[i+12];A=abs((q[0]-p[0])*(d[1]-p[1])-(q[1]-p[1])*(d[0]-p[0]))/2
            if A>1e-6:
                R=math.dist(p,q)*math.dist(q,d)*math.dist(p,d)/(4*A)
                if R<r:r,at=R,q
        print('  %-36s tightest curve %3.0f m at (%d,%d)'%(' to '.join(k),r,*at))
    for P,n in PX:l=LineString(P);print('  crossing: %-22s road to cross %.1f m'%(n,l.intersection(ROAD).length))
    T=[t for t in TREES if Point(t).within(unary_union([ROAD,CT,BUSBAY]).buffer(1)) and Point(t).within(ZONE.buffer(6))];print('trees lost',len(T));return T
def new_map(a,T):
    ground(a,ROAD,CT,WALK_,T);patch(a,BUSBAY,C['road'],C['redge'],.7,2.02)
    for l,w in[(C_X,CYC),(C_IN,2),(C_OUT,2)]:
        a.fill(*l.buffer(w/2,cap_style=2).exterior.xy,fc='#8fb0ff',ec='none',zorder=3.2)
        for k in('left','right'):a.plot(*l.parallel_offset(w/2-.15,k).xy,c='w',lw=1.5,ls=(0,(1.3,1)),zorder=3.3)
        if w==2:arrow(a,l,l.length*.3);arrow(a,l,l.length*.72)
    for P in(B1,B2):
        l=curve(P);d=l.project(Point(-92.5,28));a.fill(*LineString([l.interpolate(d-5.2+.5*i).coords[0] for i in range(10)]).buffer(1.35,cap_style=2).exterior.xy,fc='#c9d8ff',ec='none',zorder=2.6)
    ln=lambda P,k,**q:a.plot(*curve(side(P,k)).xy,**q)
    ln(K[0],1.6,**dash);ln(K[1],1.6,**dd);ln(Q[2:],-1.6,**dd);ln(Q[2:],-4.8,**dash);ln(Q[2:],-8,**dd);ln(LWC[:5],0,**dd);ln(YPC,0,**dd);ln(LWM[1:],0,**dd);ln(OS,2.75,**bd);ln(OS,-.3,**bl)
    for P,o,g in[(YA,6,26),(YB,6,26),(YPW,8,26),(B1,18,24),(B2,18,24),(BN,14,26),(M['Leith Walk','Leith Street'],46,26),(LI[1],46,26),(side(LWM,1.6),12,26),(side(LWM,-1.6),12,26),(NO,8,34),(NI,8,34),(SO,34,34),(SI,34,34),(K[1],14,24),(K[2],14,24),(W0,20,24)]:
        l=curve(P)
        for d in np.arange(o,l.length-6,g):arrow(a,l,d)
    for P,_ in PX:stripes(a,P)
    for P in([(-49.5,9),(-46.3,-6.5)],[(-1.6,19.5),(2.6,5.2)]):stripes(a,P,'#8D9697',False)
    for P,x,y in[(YA,-104,-1),(YB,-103.4,-4.2),(B1,-93.4,32.2),(B2,-95.8,31),(K[1],-9,24),(K[2],-10,27.5),(W0,-46,10),(NO,-9.5,-16),(NI,-5.5,-18.5),(M['Leith Walk','Leith Street'],52,31),(M['Leith Walk','York Place'],50,33.5)]:
        l=curve(P);d=l.project(Point(x,y));p,q=l.interpolate(d),l.interpolate(d+.1);bar(a,p.x,p.y,math.degrees(math.atan2(q.y-p.y,q.x-p.x)))
    finish(a,LAB,BUS)
if __name__=='__main__':
    T=checks();counts()
    tr=[lights(SIDE[q,x],'cathedral') for q in NM for x in IN[q]];print('to the tram stop from the cathedral side, which replaces the figure above: %.2f'%(sum(tr)/len(tr)),tr)
    f,a=plt.subplots(figsize=(8.4,7.35),layout='constrained');new_map(a,T);f.savefig('projects/picardy-junction/picardy-rebuilt-north.png',dpi=190,facecolor='w')

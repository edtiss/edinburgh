# Today's junction from OpenStreetMap (projects/picardy-junction/data/osm.json): kerbs, roads, tracks and trees. The colours
# are the site's, in assets/edtiss.scss (.pm-map). Kerbs it lacks, and the lanes on Broughton Street, are traced from Google's aerial photo.
import json,math
import numpy as np
from shapely.geometry import LineString,Polygon,Point,box
from shapely.ops import unary_union
from svg import Map
D=json.load(open('projects/picardy-junction/data/osm.json'))
LINES=[(LineString(l['q']),l['t']) for l in D['lines'] if len(l['q'])>1]
AREAS=[(unary_union([Polygon(p[0],p[1:]).buffer(0) for p in a['q']]),a['t']) for a in D['areas']]
PTS=[(tuple(p['p']),p['t']) for p in D['points']]
def off(P,K):   # the same line, moved K[i] metres to the left at each point
    o=[]
    for i,(x,y) in enumerate(P):
        a,b=P[max(i-1,0)],P[min(i+1,len(P)-1)];l=math.dist(a,b);k=K[i] if hasattr(K,'__len__') else K;o.append((x-(b[1]-a[1])/l*k,y+(b[0]-a[0])/l*k))
    return o
MAIN=[(l,t) for l,t in LINES if t.get('highway') in('primary','secondary','tertiary')]
BLD=unary_union([g for g,t in AREAS if 'building' in t])
KIND=lambda t:t.get('area:highway') or ('pedestrian' if t.get('highway')=='pedestrian' else None)
CYCLE=unary_union([g for g,t in AREAS if KIND(t)=='cycleway'])
# traced from the photo: Broughton Street's west pavement and York Place's north pavement
BSW=[(-141,96),(-114.5,50),(-105.4,35),(-95.4,20),(-91,11.5),(-91.5,6.5),(-95,4),(-105,1),(-120,-3.5),(-150,-12.3),(-190,-24)]
BSE=[(-102.5,54),(-109.5,67),(-124.5,94),(-135,112)]   # and its east pavement, further up
BSC=[(-97,40.5),(-90.7,30),(-84.7,19),(-81.7,14),(-79.6,11),(-70,14),(-70,45)]   # and its east pavement at the corner
TRACED=unary_union([Polygon(BSW+[(-190,96)]).buffer(0),LineString(BSE).buffer(5,single_sided=True),Polygon(BSC)]).difference(BLD)
WALKWAY=unary_union([g for g,t in AREAS if KIND(t) in('footway','pedestrian','traffic_island','steps')]+[TRACED])
RAILS=[l for l,t in LINES if t.get('railway')=='tram'];RAIL=unary_union(RAILS)
# trams have their own space, except where roads cross and on York Place westbound
TRAMS=unary_union([RAIL.intersection(box(-59,-20,20,40)).buffer(1.6,cap_style=2),RAIL.intersection(box(33,15,140,200)).buffer(1.6,cap_style=2),
  RAIL.intersection(Polygon([(-190,-40),(-97,-10.2),(-97,5),(-190,-15)])).buffer(1.6,cap_style=2)])
PLATFORM=Polygon([(-59,-1),(-44,4),(-1,16),(15,20),(18,17),(20,13),(0,8.5),(-41,-1),(-58,-6)])
solid=unary_union([BLD,WALKWAY,CYCLE,TRAMS,PLATFORM])
TODAY=unary_union([l.buffer(11 if t.get('name') in('Leith Walk','London Road','Broughton Street') or l.centroid.x>30 else 8.5) for l,t in MAIN]).difference(solid.buffer(.05))
TODAY=max(getattr(TODAY.buffer(-.7).buffer(.7),'geoms',[TODAY]),key=lambda g:g.area)
VIEW=(-150,100,-122,95)
def ground(a,road,cycle,walk,trees_lost=()):
    for g,t in AREAS:
        if t.get('leisure') in('garden','park') or t.get('landuse')=='grass':a.area(g.difference(unary_union([road,BLD])),'grass',1)
    a.area(walk.difference(unary_union([road,cycle])),'pave',1.2)
    for l,t in LINES:
        if t.get('highway') in('residential','unclassified','service','living_street') and not t.get('tunnel'):a.line(l.coords,'lane',1.4)
        elif t.get('highway')=='steps':a.line(l.coords,'steps',1.5)
    a.area(BLD,'bld',1.6);a.area(road,'kerb',2);a.area(cycle,'cyc',2.2)
    for l in RAILS:
        for h in('left','right'):
            o=l.parallel_offset(.72,h)
            for q in getattr(o,'geoms',[o]):
                if not q.is_empty:a.line(q.coords,'rail',2.6)
    a.area([*zip([-44,-1,7,13,7,0,-41],[4,16,17,14,13,11,1])],'stop',2.7)
    for p,t in PTS:
        if t.get('natural')=='tree' and p not in trees_lost and not Point(p).within(BLD):a.dot(p,4.5,'tree',2.9)
def stripes(a,P,c='zeb',w=1.5):
    l=LineString(P);h=math.atan2(P[-1][1]-P[0][1],P[-1][0]-P[0][0])+math.pi/2
    for d in np.arange(.3,l.length,1.15):p=l.interpolate(d);a.line([(p.x+s*w*math.cos(h),p.y+s*w*math.sin(h)) for s in(1,-1)],c,3.6)
def arrow(a,l,d):
    if d+4.5>l.length:return
    p,q=l.interpolate(d),l.interpolate(d+4.5);a.line([(p.x,p.y),(q.x,q.y)],'arrow',3.4);a.head((q.x,q.y),math.atan2(q.y-p.y,q.x-p.x),4,'arrowhead',3.4)
def bar(a,x,y,h,w=1.45):   # where traffic stops; h is the direction of travel in degrees
    h=math.radians(h)+math.pi/2;a.line([(x-w*math.cos(h),y-w*math.sin(h)),(x+w*math.cos(h),y+w*math.sin(h))],'halt',3.5)
def finish(a,labels,buses):
    for t,x,y,r in labels:a.text((x,y),t,'lab',r,7)
    for x,y,m in buses:c='bus new' if m else 'bus';a.square((x,y),7,c,8);a.text((x,y),'B',c,0,8)
    x,y=a.at((70,-115));a.add(8,f'<path class="scale" d="M{x:.1f} {y:.1f}h{20*a.k:.1f}"/>');a.text((80,-109.5),'20 metres','lab',0,8)
LAB=[('Leith Walk',84,57,56),('York Place',-122,-35.5,15),('Leith Street',-36,-101,82),('Broughton Street',-124,40,-60),('Omni Centre',52,-22,0),('Tram stop',-19,11,14),('St Mary’s Cathedral',-84,-60,0)]

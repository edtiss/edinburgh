# Today's junction from OpenStreetMap (projects/picardy-junction/data/osm.json): kerbs, roads, tracks and trees, drawn in
# OpenStreetMap's own colours. Kerbs it lacks, and the lanes on Broughton Street, are traced from Google's aerial photo.
import json,math,re
import numpy as np
import matplotlib;matplotlib.use('Agg');import matplotlib.pyplot as plt
from matplotlib.path import Path;from matplotlib.patches import PathPatch
from shapely.geometry import LineString,Polygon,Point,box
from shapely.ops import unary_union
plt.rcParams['font.family']=['Inter','DejaVu Sans']
MA=re.search(r'maroon:"(#\w{6})',open('assets/colours.js').read())[1]   # the site's maroon, for what I've added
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
C=dict(land='#f2efe9',build='#d9d0c9',bedge='#c3b6aa',ped='#dddde8',pedge='#b9b9c8',road='#fcd6a4',redge='#a06b00',sec='#f7fabf',sedge='#707d05',grass='#cdebb0',cyc='#c9d9ff',blue='#0000ff',rail='#444444',tree='#8fc488')
VIEW=(-150,100,-122,95)
def patch(a,g,fc,ec='none',lw=.6,z=1,**k):
    for q in getattr(g,'geoms',[g]):
        if q.geom_type!='Polygon' or q.is_empty:continue
        v,c=[],[]
        for r in[q.exterior,*q.interiors]:
            v+=[*r.coords];c+=[1]+[2]*(len(r.coords)-2)+[79]
        a.add_patch(PathPatch(Path(v,c),fc=fc,ec=ec,lw=lw,zorder=z,**k))
def ground(a,road,cycle,walk,trees_lost=()):
    a.set_facecolor(C['land'])
    for g,t in AREAS:
        if t.get('leisure') in('garden','park') or t.get('landuse')=='grass':patch(a,g.difference(unary_union([road,BLD])),C['grass'],z=1)
    patch(a,walk.difference(unary_union([road,cycle])),C['ped'],C['pedge'],.5,1.2)
    for l,t in LINES:
        if t.get('highway') in('residential','unclassified','service','living_street') and not t.get('tunnel'):a.plot(*l.xy,c='#c8c8c8',lw=6,zorder=1.3,solid_capstyle='round');a.plot(*l.xy,c='w',lw=5,zorder=1.4,solid_capstyle='round')
        elif t.get('highway')=='steps':a.plot(*l.xy,c='#fa8072',lw=2,ls=(0,(.6,.4)),zorder=1.5)
    patch(a,BLD,C['build'],C['bedge'],.5,1.6)
    bs=Polygon([(-160,130),(-92,2),(-66,8),(-100,130)])
    patch(a,road,C['road'],C['redge'],.7,2);patch(a,road.intersection(bs.intersection(box(-190,14,0,140))),C['sec'],'none',0,2.05)
    patch(a,cycle,C['cyc'],'#7f9fe8',.5,2.2)
    for l in RAILS:
        for s in(.72,-.72):
            o=l.parallel_offset(abs(s),'left' if s>0 else 'right')
            for q in getattr(o,'geoms',[o]):
                if not q.is_empty:a.plot(*q.xy,c=C['rail'],lw=.6,zorder=2.6)
    a.fill([-44,-1,7,13,7,0,-41,-44],[4,16,17,14,13,11,1,2],fc='#a9a9bd',ec='#8585a0',lw=.5,zorder=2.7)
    for p,t in PTS:
        if t.get('natural')=='tree' and p not in trees_lost and not Point(p).within(BLD):a.plot(*p,'o',ms=6,c=C['tree'],mec='none',alpha=.8,zorder=2.9)
def stripes(a,P,c='#1b2127',dots=True,w=1.5):
    l=LineString(P)
    for d in np.arange(.3,l.length,1.15):
        p,q=l.interpolate(d),l.interpolate(min(d+.1,l.length));h=math.atan2(P[-1][1]-P[0][1],P[-1][0]-P[0][0])+math.pi/2;a.plot([p.x-w*math.cos(h),p.x+w*math.cos(h)],[p.y-w*math.sin(h),p.y+w*math.sin(h)],c=c,lw=1.5,zorder=3.6,solid_capstyle='butt')
    if dots:[a.plot(*p,'o',ms=5,c=MA,mec='w',mew=.7,zorder=6) for p in(P[0],P[-1])]
def arrow(a,l,d):
    if d+4.5>l.length:return
    p,q=l.interpolate(d),l.interpolate(d+4.5);a.annotate('',(q.x,q.y),(p.x,p.y),arrowprops=dict(arrowstyle='-|>,head_width=.16,head_length=.28',color='#5b4a2a',lw=.9),zorder=3.4)
def bar(a,x,y,h,w=1.45):   # where traffic stops; h is the direction of travel in degrees
    h=math.radians(h)+math.pi/2;a.plot([x-w*math.cos(h),x+w*math.cos(h)],[y-w*math.sin(h),y+w*math.sin(h)],c='w',lw=2.6,zorder=3.5,solid_capstyle='butt')
def finish(a,labels,buses):
    for t,x,y,r in labels:a.text(x,y,t,rotation=r,ha='center',va='center',fontsize=9,zorder=7,color='#1b2127',path_effects=[__import__('matplotlib.patheffects',fromlist=['x']).withStroke(linewidth=2.4,foreground=(1,1,1,.75))])
    for x,y,m in buses:a.text(x,y,'B',ha='center',va='center_baseline',fontsize=7.5,fontweight='bold',color='w',zorder=8,bbox=dict(boxstyle='round,pad=.25',fc=MA if m else '#0092da',ec='w',lw=.8))
    a.set_xlim(*VIEW[:2]);a.set_ylim(*VIEW[2:]);a.set_aspect('equal');a.set_xticks([]);a.set_yticks([])
    a.plot([70,90],[-115,-115],c='#1b2127',lw=2,zorder=8);a.text(80,-112.5,'20 metres',ha='center',fontsize=8.5,zorder=8);a.text(VIEW[0]+2,VIEW[2]+2,'© OpenStreetMap contributors',fontsize=7,color='#555',zorder=8)
    for s in a.spines.values():s.set_color('#b9b9c8')
LAB=[('Leith Walk',84,57,56),('York Place',-122,-35.5,15),('Leith Street',-36,-101,82),('Broughton Street',-124,40,-60),('Omni Centre',52,-22,0),('Tram stop',-19,11,14),('St Mary’s Cathedral',-84,-60,0)]

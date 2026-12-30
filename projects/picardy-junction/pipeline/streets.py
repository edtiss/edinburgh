# The streets around Picardy Place, from OpenStreetMap (projects/picardy/data/picardy_streets.json), and how to draw them.
import json,math,collections
from svg import Map
d=json.load(open('projects/picardy/data/picardy_streets.json'))['elements']
LA,LO=55.9567,-3.1865
def xy(p): return ((p[1]-LO)*62330*1.0,(p[0]-LA)*111320)   # metres east and north
def key(p): return (round(p['lat'],7),round(p['lon'],7))
W=[e for e in d if e['type']=='way'];N=[e for e in d if e['type']=='node']
VIEW=(-138,118,-132,112)
LAB=[('Leith Walk',40,94,56),('York Place',-112,-41,13),('Leith Street',-49,-98,83),('Broughton Street',-84,54,-59),('Omni Centre',64,-30,0)]
def base():   # the streets, drawn once on the page and shown under every route
    m=Map(VIEW,1.6)
    for i,e in enumerate(W):
        g=e.get('tags',{});Q=[xy(key(q)) for q in e['geometry']];h=g.get('highway')
        if i in(139,196):continue   # the edge of the St James Quarter; a crossing north of the Omni Centre that isn't there
        if 'building' in g:m.area(Q,'bld',1)
        elif h in('primary','secondary','tertiary'):m.line(Q,'road',2)
        elif h in('residential','unclassified','service'):m.line(Q,'road side',2)
        elif h=='cycleway':m.line(Q,'track',3)
        elif g.get('footway')=='crossing':m.line(Q,'zebra',3)
        elif g.get('railway')=='tram':m.line(Q,'tram',3)
    for Q in([(-92,9),(-81.2,14.6)],[(-57.8,12.6),(-56,3.6)]):m.line(Q,'zebra',3)   # crossings it lacks
    m.line([(-26,-157),(-29,-179),(-35,-204)],'road',2)   # missing from the extract
    m.area([*zip([-44,-1,7,13,7,0,-41],[4,16,17,14,13,11,1])],'stop',3)
    return m
def route():   # an empty map to draw a route on
    m=Map(VIEW,1.6)
    for t,x,y,r in LAB:m.text((x,y),t,'lab',r,4)
    return m
def show(m,label):return m.out(label,'pm-route','<use href="#pm-streets"/>')
def drawroute(m,Q,kind,stops,road='road-way'):   # kind: R (road) or T (cycle track) for each leg of the route Q
    i=0
    m.line(Q,'halo',4.8)
    while i<len(kind):
        j=i
        while j<len(kind) and kind[j]==kind[i]:j+=1
        m.line(Q[i:j+1],'way '+('track-way' if kind[i]=='T' else road),5);i=j
    d=0;nx=10
    for u,w,t in zip(Q,Q[1:],kind):
        l=math.dist(u,w)
        while l and nx<=d+l:
            q=(nx-d)/l;m.head((u[0]+(w[0]-u[0])*q,u[1]+(w[1]-u[1])*q),math.atan2(w[1]-u[1],w[0]-u[0]),3.6,'tip '+('track-way' if t=='T' else road));nx+=18
        d+=l
    for n,q in enumerate(stops):m.dot(q,9.5,'num',8);m.text(q,str(n+1),'num',0,9)
LIGHTS=lambda n:'No legal route' if n is None else f"{n} set{'s' if n!=1 else ''} of lights" if n else 'No lights'
def panel_html(title,note,svg):return f'<div class="pm-panel"><b>{title}</b>{note}{svg}</div>'

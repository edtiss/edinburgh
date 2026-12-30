# A map as SVG for the web page. Shapes are given in metres and carry a class, not a colour: the colours are in
# assets/edtiss.scss (.pm-map), so the maps follow the site's light and dark pages and the words stay sharp at any size.
import math
from html import escape
class Map:
    def __init__(s,view,k):s.x0,s.x1,s.y0,s.y1=view;s.k=k;s.w,s.h=(s.x1-s.x0)*k,(s.y1-s.y0)*k;s.items=[]   # k: drawing units in a metre
    def at(s,p):return (p[0]-s.x0)*s.k,(s.y1-p[1])*s.k
    def add(s,z,t):s.items.append((z,t))
    def seen(s,P,m=8):xs,ys=[p[0] for p in P],[p[1] for p in P];return max(xs)>s.x0-m and min(xs)<s.x1+m and max(ys)>s.y0-m and min(ys)<s.y1+m
    def d(s,P,close=False):
        o=[]
        for p in P:
            q='%.1f %.1f'%s.at(p)
            if not o or q!=o[-1]:o.append(q.replace('.0 ',' ').removesuffix('.0'))
        return 'M'+'L'.join(o)+('Z' if close else '')
    def line(s,P,c,z=1):
        P=list(P)
        if s.seen(P):s.add(z,f'<path class="{c}" d="{s.d(P)}"/>')
    def area(s,g,c,z=1):   # a shapely shape, or a list of points
        if isinstance(g,list):t=s.d(g,True) if s.seen(g) else ''
        else:t=''.join(s.d(r.coords,True) for q in getattr(g,'geoms',[g]) if q.geom_type=='Polygon' and not q.is_empty and s.seen(q.exterior.coords) for r in[q.exterior,*q.interiors])
        if t:s.add(z,f'<path class="{c}" d="{t}"/>')
    def dot(s,p,r,c,z=8):
        if s.seen([p],0):x,y=s.at(p);s.add(z,f'<circle class="{c}" cx="{x:.1f}" cy="{y:.1f}" r="{r}"/>')
    def square(s,p,r,c,z=8):x,y=s.at(p);s.add(z,f'<rect class="{c}" x="{x-r:.1f}" y="{y-r:.1f}" width="{2*r}" height="{2*r}"/>')
    def text(s,p,t,c='',turn=0,z=9):x,y=s.at(p);s.add(z,f'<text class="{c}" x="{x:.1f}" y="{y:.1f}"'+(f' transform="rotate({-turn} {x:.1f} {y:.1f})"' if turn else '')+f'>{escape(t)}</text>')
    def head(s,p,h,r,c,z=6):   # an arrowhead at p, pointing h radians anticlockwise from east
        x,y=s.at(p);q=[(x+r*a*math.cos(h+b),y-r*a*math.sin(h+b)) for a,b in((1,0),(.9,2.5),(.9,-2.5))]
        if s.seen([p],0):s.add(z,f'<path class="{c}" d="M'+'L'.join('%.1f %.1f'%i for i in q)+'Z"/>')
    def body(s):return ''.join(t for _,t in sorted(s.items,key=lambda i:i[0]))
    def out(s,label,c='',under=''):return f'<svg class="pm-map {c}" viewBox="0 0 {s.w:.0f} {s.h:.0f}" role="img" aria-label="{escape(label)}">{under}{s.body()}</svg>'

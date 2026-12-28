# The streets around Picardy Place, from OpenStreetMap (projects/picardy/data/picardy_streets.json), and how to draw them.
import json,math,collections,re
PAL=dict(re.findall(r'(\w+):"(#\w{6})"',open('assets/colours.js').read().split('}')[0]))   # the site's colours, set in R/colours.R
BL,YE,MA=PAL['blue'],PAL['yellow'],PAL['maroon']   # cycle track or path; road; cars, or no legal route
import matplotlib;matplotlib.use('Agg');import matplotlib.pyplot as plt
plt.rcParams['font.family']=['Inter','DejaVu Sans'];plt.rcParams['figure.constrained_layout.h_pad']=.12
d=json.load(open('projects/picardy/data/picardy_streets.json'))['elements']
LA,LO=55.9567,-3.1865
def xy(p): return ((p[1]-LO)*62330*1.0,(p[0]-LA)*111320)   # metres east and north
def key(p): return (round(p['lat'],7),round(p['lon'],7))
W=[e for e in d if e['type']=='way'];N=[e for e in d if e['type']=='node']
def base(a,lim,labels):
    a.set_facecolor('#F0F0EC')
    for i,e in enumerate(W):
        g=e.get('tags',{});Q=[xy(key(q)) for q in e['geometry']];h=g.get('highway')
        if i in(139,196):continue   # the edge of the St James Quarter; a crossing north of the Omni Centre that isn't there
        if 'building' in g:a.fill(*zip(*Q),fc='#E4E4DE',zorder=1)
        elif h in('primary','secondary','tertiary'):a.plot(*zip(*Q),c='#D6D6CE',lw=9,solid_capstyle='round',zorder=2)
        elif h in('residential','unclassified','service'):a.plot(*zip(*Q),c='#D6D6CE',lw=5,solid_capstyle='round',zorder=2)
        elif h=='cycleway':a.plot(*zip(*Q),c='#AEB6BA',lw=1.8,zorder=3)
        elif g.get('footway')=='crossing':a.plot(*zip(*Q),c='#A9B0B4',lw=4,ls=(0,(.35,.35)),zorder=3)
        elif g.get('railway')=='tram':a.plot(*zip(*Q),c='#A9B0B4',lw=.8,ls='--',zorder=3)
    for Q in([(-92,9),(-81.2,14.6)],[(-57.8,12.6),(-56,3.6)]):a.plot(*zip(*Q),c='#A9B0B4',lw=4,ls=(0,(.35,.35)),zorder=3)   # crossings it lacks
    a.plot([-26,-29,-35],[-157,-179,-204],c='#D6D6CE',lw=9,solid_capstyle='round',zorder=2)   # missing from the extract
    a.fill([-44,-1,7,13,7,0,-41,-44],[4,16,17,14,13,11,1,2],fc='#BDBDB4',zorder=3)
    for t,x,y,r in labels:a.text(x,y,t,rotation=r,ha='center',va='center',fontsize=8.5,zorder=4.5,color='#1B2127',bbox=dict(fc='#F0F0EC',ec='none',pad=.6,alpha=.7))
    a.set_xlim(*lim[:2]);a.set_ylim(*lim[2:]);a.set_aspect('equal');a.set_xticks([]);a.set_yticks([])
    for s in a.spines.values():s.set_color('#BDBDB4')
def drawroute(a,Q,kind,stops,road=YE):   # kind: R (road) or T (cycle track) for each leg of the route Q
    i=0
    a.plot(*zip(*Q),c='w',lw=6,zorder=4.8)
    while i<len(kind):
        j=i
        while j<len(kind) and kind[j]==kind[i]:j+=1
        a.plot(*zip(*Q[i:j+1]),c=BL if kind[i]=='T' else road,lw=3.8,zorder=5,solid_joinstyle='round',solid_capstyle='round');i=j
    d=0;nx=10
    for u,w in zip(Q,Q[1:]):
        l=math.dist(u,w)
        while l and nx<=d+l:
            q=(nx-d)/l;a.plot(u[0]+(w[0]-u[0])*q,u[1]+(w[1]-u[1])*q,marker=(3,0,math.degrees(math.atan2(w[1]-u[1],w[0]-u[0]))-90),ms=4.8,c='w',mec='none',zorder=6);nx+=18
        d+=l
    for n,q in enumerate(stops):a.plot(*q,'o',ms=13,c='#1B2127',mec='w',mew=1.1,zorder=8);a.text(*q,str(n+1),color='w',fontsize=8.5,fontweight='bold',ha='center',va='center_baseline',zorder=9)
def heading(a,t,n):   # n: how many sets of lights, or None if the journey can't be made
    a.set_title(t+'\n',loc='left',fontsize=12.5,fontweight='bold',pad=4)
    a.text(0,1.012,'No legal route' if n is None else f"{n} set"+('s' if n!=1 else '')+' of lights' if n else 'No lights',transform=a.transAxes,fontsize=11,color='#444')

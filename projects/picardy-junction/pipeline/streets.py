# The streets around Picardy Place, from OpenStreetMap (projects/picardy/data/picardy_streets.json), and how to draw them.
import json,math,collections
import matplotlib;matplotlib.use('Agg');import matplotlib.pyplot as plt
plt.rcParams['font.family']=['Inter','DejaVu Sans'];plt.rcParams['figure.constrained_layout.h_pad']=.12
d=json.load(open('projects/picardy/data/picardy_streets.json'))['elements']
LA,LO=55.9567,-3.1865
def xy(p): return ((p[1]-LO)*62330*1.0,(p[0]-LA)*111320)   # metres east and north
def key(p): return (round(p['lat'],7),round(p['lon'],7))
W=[e for e in d if e['type']=='way'];N=[e for e in d if e['type']=='node']
def base(a,lim,labels):
    a.set_facecolor('#FCFCF7')
    for i,e in enumerate(W):
        g=e.get('tags',{});Q=[xy(key(q)) for q in e['geometry']];h=g.get('highway')
        if i==139:continue   # the edge of the St James Quarter
        if 'building' in g:a.fill(*zip(*Q),fc='#E3E5E3',zorder=1)
        elif h in('primary','secondary','tertiary'):a.plot(*zip(*Q),c='#D3D7D6',lw=9,solid_capstyle='round',zorder=2)
        elif h in('residential','unclassified','service'):a.plot(*zip(*Q),c='#D3D7D6',lw=5,solid_capstyle='round',zorder=2)
        elif h=='cycleway':a.plot(*zip(*Q),c='#AEB6BA',lw=1.8,zorder=3)
        elif g.get('footway')=='crossing':a.plot(*zip(*Q),c='#A9B0B4',lw=4,ls=(0,(.35,.35)),zorder=3)
        elif g.get('railway')=='tram':a.plot(*zip(*Q),c='#A9B0B4',lw=.8,ls='--',zorder=3)
    a.plot([-26,-29,-35],[-157,-179,-204],c='#D3D7D6',lw=9,solid_capstyle='round',zorder=2)   # missing from the extract
    a.fill([-44,-1,7,13,7,0,-41,-44],[4,16,17,14,13,11,1,2],fc='#C9CDC9',zorder=3)
    for t,x,y,r in labels:a.text(x,y,t,rotation=r,ha='center',va='center',fontsize=8.5,zorder=4.5,color='#1B2127',bbox=dict(fc='#FCFCF7',ec='none',pad=.6,alpha=.7))
    a.set_xlim(*lim[:2]);a.set_ylim(*lim[2:]);a.set_aspect('equal');a.set_xticks([]);a.set_yticks([])
    for s in a.spines.values():s.set_color('#C9CDC9')

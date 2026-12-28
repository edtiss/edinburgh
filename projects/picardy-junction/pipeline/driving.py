# Sets of lights on every bus or car journey through the junction today, following the one-way roads in OpenStreetMap.
# Lights in the same sequence count once. The lights at Greenside Row and further down Leith Walk are left out. Run from the top folder:
# python projects/picardy-junction/pipeline/driving.py
import sys,heapq
sys.path.insert(0,'projects/picardy-junction/pipeline')
from streets import *
SETS={'Leith Walk':[(46,27)],'east side':[(18,2),(15,-1)],'south side':[(-17,-48)],'Leith Street, southbound':[(-11,-74)],'cathedral, westbound':[(-59,-18)],'cathedral, northbound':[(-53,-16)],
 'Leith Street, northbound':[(-25,-86)],'Leith Street, top':[(-29,-59)],'York Place':[(-101,-2)],'Broughton Street':[(-87,14)],'north side':[(21,36)],'tram, east end':[(23,24)]}
G=collections.defaultdict(list)
for e in W:
    t=e.get('tags',{})
    if t.get('highway') in('primary','secondary','tertiary'):
        Q=[key(p) for p in e['geometry']]
        for a,b in zip(Q,Q[1:]):
            l=math.dist(xy(a),xy(b));G[a].append((b,l))
            if t.get('oneway')!='yes':G[b].append((a,l))
nodes=set(G)|{b for v in G.values() for b,_ in v};nr=lambda x,y:min(nodes,key=lambda q:math.dist(xy(q),(x,y)))
O=['Leith Walk','York Place','Leith Street','Broughton Street']
A=dict(zip(O,[nr(119,136),nr(-181,-26),nr(-21,-122),nr(-160,130)]));Z=dict(A);Z['Leith Walk']=nr(107,147);Z['York Place']=nr(-153,-30)
# OpenStreetMap's turn rules at the mouth of Broughton Street (relations 3946925 and 9682739, read on 28 December 2026): traffic from
# York Place must go straight on into Picardy Place, and traffic from the lane past the cathedral must go into Broughton Street.
MOUTH,INTO,ON,YP,LANE=nr(-81,4),nr(-83,7),nr(-57,9),nr(-96,-1),nr(-76,-1)
BAN={(YP,MOUTH,INTO),(LANE,MOUTH,ON)}
def go(a,b):
    h=[(0,0,None,a,[a])];seen=set();n=0
    while h:
        d,_,w,u,p=heapq.heappop(h)
        if u==b:return p
        if (w,u) in seen:continue
        seen.add((w,u))
        for v,l in G[u]:
            if v!=w and (w,u,v) not in BAN:n+=1;heapq.heappush(h,(d+l,n,u,v,p+[v]))
if __name__=='__main__':
    tot=[]
    for s in O:
        for t in O:
            if s==t:continue
            p=[xy(q) for q in go(A[s],Z[t])];on=[k for k,v in SETS.items() if any(math.dist(q,c)<1.5 for q in p for c in v)]
            if t=='Broughton Street':on=[k for k in on if k!='Broughton Street']   # same sequence as the lights before it
            tot.append(len(on));print(s,'>',t,len(on),on)
    LAB=[('Leith Walk',66,72,50),('York Place',-94,-38,13),('Leith Street',-47,-100,83),('Broughton St',-86,48,-59),('Omni Centre',56,-24,0)]
    for s in O:   # a picture for each starting street
        f,ax=plt.subplots(2,2,figsize=(8.2,9.7),layout='constrained')
        for a,t in zip(ax.flat,[t for t in O if t!=s]):
            base(a,(-118,102,-128,102),LAB)
            p=[xy(q) for q in go(A[s],Z[t])];st=[];seen={'Broughton Street'} if t=='Broughton Street' else set()
            for q in p:
                for k,v in SETS.items():
                    if k not in seen and any(math.dist(q,c)<1.5 for c in v):seen.add(k);st.append(q)
            drawroute(a,p,['R']*(len(p)-1),st,MA);heading(a,f'To {t}',len(st))
        ax.flat[3].axis('off');f.savefig(f"projects/picardy-junction/drive-{s.lower().replace(' ','-')}.png",dpi=170,facecolor='w');plt.close(f)
    print('average %.2f over %d journeys'%(sum(tot)/len(tot),len(tot)))

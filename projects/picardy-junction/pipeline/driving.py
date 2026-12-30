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
def panels():   # {(from, to): [a map]}
    tot=[];out={}
    for s in O:
        for t in O:
            if s==t:continue
            p=[xy(q) for q in go(A[s],Z[t])];st=[];on=[];seen={'Broughton Street'} if t=='Broughton Street' else set()   # same sequence as the lights before it
            for q in p:
                for k,v in SETS.items():
                    if k not in seen and any(math.dist(q,c)<1.5 for c in v):seen.add(k);on.append(k);st.append(q)
            tot.append(len(st));print(s,'>',t,len(on),on)
            m=route();drawroute(m,p,['R']*(len(p)-1),st,'car-way')
            out[s,t]=[panel_html(f'{s} to {t}',f'<span>{LIGHTS(len(st))}</span>',show(m,f'Bus and car route from {s} to {t}: {LIGHTS(len(st)).lower()}'))]
    print('average %.2f over %d journeys'%(sum(tot)/len(tot),len(tot)))
    return out
if __name__=='__main__':panels()

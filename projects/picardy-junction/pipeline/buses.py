# Buses through Picardy Place on a normal weekday, from the timetables, by the street they arrive and leave by.
# Download the Scottish timetables (400 MB) from https://data.bus-data.dft.gov.uk/timetable/download/gtfs-file/scotland/ then run from the top folder:
# python projects/picardy-junction/pipeline/buses.py path/to/download.zip 2027-01-20
# Writes data/buses.csv. Takes a few minutes. Trams, and buses that only touch one of the four streets, are left out.
import collections,csv,datetime,io,sys,zipfile
z=zipfile.ZipFile(sys.argv[1]);D=datetime.date.fromisoformat(sys.argv[2]);K=D.strftime('%Y%m%d');W=D.strftime('%A').lower()
rows=lambda n:csv.DictReader(io.TextIOWrapper(z.open(n),'utf-8-sig'))
xy=lambda la,lo:((lo+3.1865)*62330,(la-55.9567)*111320)   # metres from the middle of the junction
GATE={'Leith Walk':((45,105),(120,40)),'York Place':((-140,15),(-128,-55)),'Leith Street':((-65,-108),(25,-108)),'Broughton Street':((-155,50),(-85,92))}   # a line across each street
def crosses(p,q,a,b):
    o=lambda u,v,w:(v[0]-u[0])*(w[1]-u[1])-(v[1]-u[1])*(w[0]-u[0])
    return o(p,q,a)*o(p,q,b)<0 and o(a,b,p)*o(a,b,q)<0
# lights on each journey: today from driving.py, simpler junction from design.py
A,Y,L,B='Leith Walk','York Place','Leith Street','Broughton Street'
TODAY={(A,Y):4,(A,L):3,(A,B):4,(Y,A):2,(Y,L):4,(Y,B):5,(L,A):4,(L,Y):3,(L,B):3,(B,A):2,(B,Y):5,(B,L):4}
SIMPLE={(A,L):1,(L,A):1,(Y,B):1,(B,Y):1}   # the rest take two
routes={r['route_id'] for r in rows('routes.txt') if r['route_type']!='0'}
on={c['service_id'] for c in rows('calendar.txt') if c[W]=='1' and c['start_date']<=K<=c['end_date']}
for c in rows('calendar_dates.txt'):
    if c['date']==K:(on.add if c['exception_type']=='1' else on.discard)(c['service_id'])
trips={t['trip_id']:t['shape_id'] for t in rows('trips.txt') if t['service_id'] in on and t['route_id'] in routes}
S=collections.defaultdict(list)
for l in io.TextIOWrapper(z.open('shapes.txt'),'utf-8'):
    if ',55.95' in l or ',55.960' in l:
        s,a,o,n=l.split(',')[:4];a,o=float(a),float(o)
        if 55.9535<a<55.9605 and -3.195<o<-3.1795:S[s].append((int(n),*xy(a,o)))
way={}
for s,P in S.items():
    P.sort();h=[]
    for (i,*p),(j,*q) in zip(P,P[1:]):
        if j-i==1:h+=[g for g,(a,b) in GATE.items() if crosses(p,q,a,b) and h[-1:]!=[g]]
    if len(h)==2:way[s]=tuple(h)
C=collections.Counter(way[s] for s in trips.values() if s in way);n=sum(C.values())
with open('projects/picardy-junction/data/buses.csv','w',newline='') as f:
    w=csv.writer(f,lineterminator='\n');w.writerow(['from','to','buses','lights_today','lights_simpler'])
    for k,v in C.most_common():w.writerow([*k,v,TODAY[k],SIMPLE.get(k,2)])
print(D,n,'buses; average lights today %.2f, simpler %.2f'%(sum(v*TODAY[k] for k,v in C.items())/n,sum(v*SIMPLE.get(k,2) for k,v in C.items())/n))

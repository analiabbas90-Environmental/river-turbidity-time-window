# water frequency over up to 40 clear images (2021-2025, Mar-Nov) in a 4 x 4 km box
import sys;sys.path.insert(0,'.')
from s2 import *
from concurrent.futures import ThreadPoolExecutor as T
import warnings;warnings.filterwarnings('ignore');H2=2000
def lst(s):
    t=st(s)[:3]
    with T(16) as e: return sum(e.map(lambda a:ls(t,*a),[(Y,m) for Y in range(2021,2026) for m in range(3,12)]),[])
def rd(a):
    s,p=a;x,y=st(s)[3:]
    try:
        k=win(p,'SCL',x,y,H2)
        if np.isin(k,[0,1,8,9,10,11]).mean()>.05: return None
        g=win(p,'B03',x,y,H2).astype(float);w=win(p,'B11',x,y,H2).astype(float);return (g-w)/(g+w)>0,p
    except Exception: return None
for s in sys.argv[1:]:
    L=lst(s);L=L[::max(1,len(L)//140)]
    with T(24) as e: R=[r for r in e.map(rd,[(s,p) for p in L]) if r]
    R=R[:60];f=np.mean([r[0] for r in R],0);np.save(f'raw/freq_{s}.npy',f)
    p=R[len(R)//2][1];x,y=st(s)[3:];np.save(f'raw/rgb_{s}.npy',np.dstack([win(p,c,x,y,H2) for c in('B04','B03','B02')]));print(s,len(R),p.split('/')[-2])

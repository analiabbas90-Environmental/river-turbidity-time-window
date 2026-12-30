"""01_image_points_nakdong.py - Nakdong study: image point of each station.
The agency gives station addresses, not coordinates. Each river position (ANCHOR) was set from the
bridge or weir distance named by the agency, and checked on a Sentinel-2 picture (error up to a few 100 m).
Image point = water pixel (20 m) farthest from land within 200 m of the anchor.
Water = scene class 6 in at least 90 % of the clear images of April, May and October 2022.
Usage: python 01_image_points_nakdong.py <output folder>"""
import os,re,sys,urllib.request,numpy as np,rasterio,pandas as pd
from rasterio.windows import from_bounds
from rasterio.warp import transform
from scipy.ndimage import distance_transform_edt as edt
from concurrent.futures import ThreadPoolExecutor as T
import matplotlib;matplotlib.use('Agg');import matplotlib.pyplot as plt
os.environ.update(GDAL_DISABLE_READDIR_ON_OPEN='EMPTY_DIR',GDAL_HTTP_TIMEOUT='20',GDAL_HTTP_MAX_RETRY='3')
H='https://sentinel-cogs.s3.us-west-2.amazonaws.com/';O=sys.argv[1];h=1700
# code, name, lat, lon, shift east (m), shift north (m), tile, basis of the position
A=[('S02022','Hoesang',36.4445,128.2605,-200,800,'DF','Gyeongcheon bridge, about 2 km above Sangju weir'),
('S02020','Sinam',36.4035,128.3055,0,0,'DF','Jungdong bridge, road number 392'),
('S02021','Dogae',36.2725,128.3435,-30,-450,'DF','Ilseon bridge, 5 km above Gumi weir'),
('S02012','Haepyeong',36.1960,128.3720,-600,-300,'DF','Sungseon bridge, 5 km below the Gam river'),
('S02019','Gumi',36.0835,128.3930,-60,-150,'DF','Nam-Gumi bridge, below the works outlet'),
('S02015','Chilgok',36.0600,128.3920,-500,950,'DE','Nakdong bridge, 6.9 km above Chilgok weir'),
('S02003','Waegwan',35.9800,128.3920,-50,-120,'DE','Second Waegwan bridge, 4.5 km below Chilgok weir'),
('S02009','Dasan',35.8580,128.4150,-300,-750,'DE','Woram pump station, 5 km above Gangjeong-Goryeong weir'),
('S02002','Goryeong',35.7560,128.3860,0,-100,'DE','Goryeong bridge, 3.5 km above Dalseong weir'),
('S02005','Jeokpo',35.6108,128.3588,-150,0,'DE','Yulji bridge, 3 km above Hapcheon-Changnyeong weir'),
('S02007','Chilseo',35.3840,128.4450,200,300,'DE','1 km below the Nam river'),
('S02006','Cheongam',35.3850,128.5200,-200,1050,'DE','3.5 km above Changnyeong-Haman weir'),
('S02008','Changam',35.3870,128.8330,-300,-350,'DE','Sin-Samnangjin bridge, 1.2 km below the Miryang river'),
('S02017','Sangdong',35.3480,128.9330,0,0,'DE','bank at Yeocha-ri, 5 km above Maeri intake')]
def ls(t,m):
    x=urllib.request.urlopen(f'{H}?list-type=2&delimiter=/&prefix=sentinel-s2-l2a-cogs/52/S/{t}/2022/{m}/').read().decode()
    return [(t,f'{H}sentinel-s2-l2a-cogs/52/S/{t}/2022/{m}/{u}/') for u in sorted(set(re.findall(r'/(S2[^/<]+)/<',x)))]
L=[q for t in ('DF','DE') for m in (4,5,10) for q in ls(t,m)]
def rd(q):
    t,p=q;o={}
    with rasterio.open(p+'SCL.tif') as s:
        for c,n,la,lo,dx,dy,k,_ in A:
            if k!=t: continue
            x,y=transform('EPSG:4326',s.crs,[lo],[la]);x,y=x[0]+dx,y[0]+dy
            w=from_bounds(x-1000,y-1000,x+1000,y+1000,s.transform).round_offsets().round_lengths()
            o[c]=(s.read(1,window=w),s.window_transform(w),x,y)
    return p,o
with T(16) as e: R=list(e.map(rd,L))
rows=[];best={}
for c,n,la,lo,dx,dy,k,b in A:
    S=[(p,o[c]) for p,o in R if c in o];a=np.array([v[0] for _,v in S]);tr,x,y=S[0][1][1:]
    clear=~np.isin(a,(0,1,3,8,9,10,11));full=clear.mean((1,2))>.95;a=a[full];W=(a==6).mean(0)>=.9
    D=edt(W)*20;r,q=np.indices(W.shape);X=tr.c+20*(q+.5);Y=tr.f-20*(r+.5);d=np.hypot(X-x,Y-y)
    m=np.where(d<=200,D,-1);i=np.unravel_index(m.argmax(),m.shape)
    # 10 m grid, centre of a 10 m pixel
    px,py=X[i]+5,Y[i]+5;ln,lt=transform('EPSG:32652','EPSG:4326',[px],[py])
    rows.append(dict(site=c,station=n,lon=round(ln[0],6),lat=round(lt[0],6),x_utm=px,y_utm=py,tile='52S'+k,images=len(a),dist_land_m=round(D[i]),basis=b))
D=pd.DataFrame(rows);D.to_csv(f'{O}/nk_image_points.csv',index=False);print(D.drop(columns='basis').to_string())
P={'DF':H+'sentinel-s2-l2a-cogs/52/S/DF/2022/5/S2A_52SDF_20220504_0_L2A/','DE':H+'sentinel-s2-l2a-cogs/52/S/DE/2022/5/S2A_52SDE_20220524_0_L2A/'}
def g(r):
    with rasterio.open(P[r['tile'][3:]]+'TCI.tif') as s: return s.read(window=from_bounds(r['x_utm']-900,r['y_utm']-900,r['x_utm']+900,r['y_utm']+900,s.transform))
with T(7) as e: I=list(e.map(g,rows))
f,ax=plt.subplots(3,5,figsize=(20,12.4))
for a in ax.flat:a.axis('off')
for a,r,i in zip(ax.flat,rows,I):
    a.imshow(np.clip(i.transpose(1,2,0)*1.5,0,255).astype('uint8'),extent=(-900,900,-900,900));a.add_patch(plt.Rectangle((-15,-15),30,30,fill=False,ec='yellow',lw=2));a.plot(0,0,'r+',ms=18);a.set_title(f"{r['station']} ({r['dist_land_m']} m to land)")
plt.tight_layout();plt.savefig(f'{O}/nk_image_points.png',dpi=65)

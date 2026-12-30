"""01_image_points.py - tidal Elbe: image point of each station.
Point = water pixel (10 m) farthest from land within 150 m of the station. Water = MNDWI > 0 in
at least 90 % of the clear Apr-Oct images used, so tidal flats that fall dry are not water.
Usage: python 01_image_points.py <folder with scl_YYYY.csv> <output folder>"""
import sys,os,re,numpy as np,pandas as pd,rasterio
from rasterio.windows import Window
from rasterio.warp import transform
from concurrent.futures import ThreadPoolExecutor as T
os.environ.update(GDAL_DISABLE_READDIR_ON_OPEN='EMPTY_DIR',GDAL_HTTP_TIMEOUT='20',GDAL_HTTP_MAX_RETRY='3')
I,O=sys.argv[1:3]
ST={'Bunthaus_WGMN':(570662.222,5924155.001),'Seemannshoeft_WGMN':(558703.077,5932715.805),'Blankenese_WGMN':(553353.227,5934403.24),'LZ_hanskalbsand_oberflaeche':(544511.799,5935414.936),'LZ_juelsand_oberflaeche':(537664.584,5940063.188),'FGG_Elbe_012':(532703.661,5947758.21),'LZ_pagensand_nord_oberflaeche':(531367.204,5951558.738),'LZ_rhinplate_nord_oberflaeche':(524520.07,5960955.098)}
S=list(ST);ids=[]
for y in (2019,2022,2024):
    d=pd.read_csv(f'{I}/scl_{y}.csv',names=['id',*S]);d=d[d[S[0]]!='ERR'];d=d[d[S].astype(int).sum(axis=1)==8]
    d=d[d.id.str[14:16].astype(int).between(4,10)].drop_duplicates(subset='id')
    d['day']=d.id.str[10:18];d=d.drop_duplicates('day');ids+=d.id.tolist()[::max(1,len(d)//7)][:7]
print(len(ids),ids)
H=100
def g(i):
    y,m=i[10:14],int(i[14:16]);u=f'https://sentinel-cogs.s3.us-west-2.amazonaws.com/sentinel-s2-l2a-cogs/32/U/NE/{y}/{m}/{i}/';o={}
    with rasterio.open(u+'B03.tif') as a, rasterio.open(u+'B11.tif') as b, rasterio.open(u+'SCL.tif') as c, rasterio.open(u+'TCI.tif') as t:
        for n,(e,no) in ST.items():
            r,q=a.index(e,no);r-=r%2;q-=q%2
            x=a.read(1,window=Window(q-H,r-H,2*H,2*H)).astype(float)
            z=b.read(1,window=Window(q//2-H//2,r//2-H//2,H,H)).repeat(2,0).repeat(2,1).astype(float)
            s=c.read(1,window=Window(q//2-H//2,r//2-H//2,H,H)).repeat(2,0).repeat(2,1)
            off=1000 if False else 0
            bad=np.isin(s,[0,1,3,8,9,10,11])
            o[n]=(np.where(bad,np.nan,(x-z>0).astype(float)),t.read(window=Window(q-H,r-H,2*H,2*H)),r-H,q-H,a.transform)
    return o
with T(7) as e: R=list(e.map(g,ids))
rows=[];tci={}
for n,(e,no) in ST.items():
    W=np.nan_to_num(np.nanmean([r[n][0] for r in R],0),nan=0)>=.9
    L,P=np.nonzero(~W);_,_,r0,c0,tr=R[0][n];best=(-1,)
    for r in range(2*H):
        for c in range(2*H):
            X,Y=tr*(c+c0+.5,r+r0+.5);d=np.hypot(X-e,Y-no)
            if d<=150 and W[r,c]:
                k=10*np.sqrt(((L-r)**2+(P-c)**2).min()) if len(L) else 999
                if k>best[0]: best=(k,X,Y,d,r,c)
    lo,la=transform('EPSG:32632','EPSG:4326',[best[1]],[best[2]]);so,sa=transform('EPSG:32632','EPSG:4326',[e],[no])
    rows.append(dict(station=n,sta_lon=round(so[0],6),sta_lat=round(sa[0],6),lon=round(lo[0],6),lat=round(la[0],6),x_utm=best[1],y_utm=best[2],dist_station_m=round(best[3]),dist_land_m=round(best[0])))
    im=R[0][n][1].copy()
    tci[n]=(im,best[4],best[5],int((tr.f-no)/10-r0),int((e-tr.c)/10-c0))
D=pd.DataFrame(rows);D.to_csv(f'{O}/te_image_points.csv',index=False);print(D.to_string())
import matplotlib;matplotlib.use('Agg');import matplotlib.pyplot as plt
f,a=plt.subplots(2,4,figsize=(16,8.6))
for x,(n,(im,r,c,sr,sc)) in zip(a.flat,tci.items()):
    x.imshow(im.transpose(1,2,0));x.plot(sc,sr,'r+',ms=14,mew=2);x.add_patch(plt.Rectangle((c-1.5,r-1.5),3,3,fill=False,ec='yellow',lw=1.5));x.set_title(n,fontsize=10);x.axis('off')
plt.tight_layout();plt.savefig(f'{O}/te_image_points.png',dpi=80)

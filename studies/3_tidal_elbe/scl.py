# Scene class (SCL) at the eight tidal Elbe stations, one year per run; input of 01_image_points.py.
# Usage: python scl.py <year>   writes scl_<year>.csv in the current folder
import re,urllib.request,urllib.parse,sys,csv,os
from concurrent.futures import ThreadPoolExecutor as T
import rasterio,numpy as np
from rasterio.windows import Window
os.environ.update(GDAL_DISABLE_READDIR_ON_OPEN='EMPTY_DIR',AWS_NO_SIGN_REQUEST='YES',GDAL_HTTP_TIMEOUT='15',GDAL_HTTP_MAX_RETRY='2')
H='https://sentinel-cogs.s3.us-west-2.amazonaws.com/'
ST={'Bunthaus_WGMN':(570662,5924155),'Seemannshoeft_WGMN':(558703,5932716),'Blankenese_WGMN':(553353,5934403),'LZ_hanskalbsand_oberflaeche':(544512,5935415),'LZ_juelsand_oberflaeche':(537665,5940063),'FGG_Elbe_012':(532704,5947758),'LZ_pagensand_nord_oberflaeche':(531367,5951559),'LZ_rhinplate_nord_oberflaeche':(524520,5960955)}
y=sys.argv[1]
L=[]
for m in range(1,13):
    x=urllib.request.urlopen(H+'?list-type=2&delimiter=/&prefix='+urllib.parse.quote(f'sentinel-s2-l2a-cogs/32/U/NE/{y}/{m}/'),timeout=30).read().decode()
    L+=re.findall(r'<Prefix>([^<]*S2[^<]*)</Prefix>',x)
def g(p):
    try:
        with rasterio.open(H+p+'SCL.tif') as s:
            o=[]
            for n,(e,no) in ST.items():
                r,c=s.index(e,no); a=s.read(1,window=Window(c-8,r-8,17,17))
                w=np.lib.stride_tricks.sliding_window_view((a==6),(3,3)).all((2,3))
                o.append(int(w.any()))
            return [p.split('/')[-2],*o]
    except Exception as ex: return [p,'ERR',str(ex)[:80]]
with T(16) as e: R=list(e.map(g,L))
csv.writer(open(f'scl_{y}.csv','w')).writerows(R)
print(y,len(L),'err',sum(r[1]=='ERR' for r in R),[r for r in R if r[1]=='ERR'][:1])

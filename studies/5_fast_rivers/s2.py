# Helper functions to read Sentinel-2 L2A from the public AWS archive (used by freq.py).
# Needs exp.csv (USGS site file with site_no, dec_lat_va, dec_long_va) and cand.txt (site list) in the current folder.
import os,re,urllib.request,urllib.parse,numpy as np,pandas as pd,mgrs,rasterio
from pyproj import Transformer
os.environ.update(GDAL_DISABLE_READDIR_ON_OPEN='EMPTY_DIR',AWS_NO_SIGN_REQUEST='YES',GDAL_HTTP_TIMEOUT='20',GDAL_HTTP_MAX_RETRY='3',GDAL_HTTP_RETRY_DELAY='1',VSI_CACHE='TRUE')
H='https://sentinel-cogs.s3.us-west-2.amazonaws.com/'
e=pd.read_csv('exp.csv',dtype=str).drop_duplicates('site_no').set_index('site_no')
C=[l.split() for l in open('cand.txt')]
def st(s):
    la,lo=float(e.loc[s].dec_lat_va),float(e.loc[s].dec_long_va);m=mgrs.MGRS().toMGRS(la,lo,MGRSPrecision=0)
    z=int(m[:-3]);x,y=Transformer.from_crs(4326,32600+z,always_xy=True).transform(lo,la);return z,m[-3],m[-2:],x,y
def ls(t,y,m):
    z,b,q=t
    for i in range(3):
        try:
            x=urllib.request.urlopen(H+'?list-type=2&delimiter=/&prefix='+urllib.parse.quote(f'sentinel-s2-l2a-cogs/{z}/{b}/{q}/{y}/{m}/'),timeout=30).read().decode()
            return re.findall(r'<Prefix>([^<]*S2[^<]*)</Prefix>',x)
        except Exception: pass
    print('LISTFAIL',t,y,m);return []
def win(p,b,x,y,h):
    from rasterio.windows import from_bounds
    with rasterio.open(H+p+b+'.tif') as s:
        return s.read(1,window=from_bounds(x-h,y-h,x+h,y+h,s.transform),out_shape=(int(2*h/10),)*2,boundless=True,fill_value=0)

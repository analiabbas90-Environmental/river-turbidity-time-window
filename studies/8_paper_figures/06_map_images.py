# =============================================================================
# 06_map_images.py
#
# Purpose : background pictures of Figure 1: (1) shaded relief for the maps, (2) Sentinel-2 true-colour image chips: two dates per system
#           (Figure 1i) and ten overpasses in a row at one station (Figure 2).
#           Standard processing only: crop, reprojection, hillshade, and one brightness factor that is the same for all chips.
# Input   : tables\stations_xy.csv, data\world_land.geojson, open data from the internet (no account needed):
#           elevation = Terrain Tiles (AWS Open Data); images = Sentinel-2 L2A true-colour files (Earth Search, AWS Open Data)
# Output  : data\img\relief_*.png, data\img\chip_*.png, data\map_frames.csv, data\chips.csv
# Needs   : pip install numpy rasterio pillow
# Usage   : python 06_map_images.py <paper2 folder>       (only if the maps change: the pictures are already in data\img)
# =============================================================================
import csv, io, json, math, os, sys, urllib.request
from concurrent.futures import ThreadPoolExecutor
import numpy as np, rasterio
from PIL import Image
from rasterio.features import geometry_mask
from rasterio.transform import from_bounds
from rasterio.warp import Resampling, reproject, transform
from rasterio.windows import Window

os.environ.update(GDAL_DISABLE_READDIR_ON_OPEN="EMPTY_DIR", AWS_NO_SIGN_REQUEST="YES")
root = sys.argv[1] if len(sys.argv) > 1 else r"<data root>\paper2"
out = os.path.join(root, "data", "img"); os.makedirs(out, exist_ok=True)
xy = list(csv.DictReader(open(os.path.join(root, "tables", "stations_xy.csv"), encoding="utf-8")))
DEM = "https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{}/{}/{}.png"
R = 6378137 * math.pi

def tile(a):
    z, x, y = a
    for i in range(4):
        try: return a, np.asarray(Image.open(io.BytesIO(urllib.request.urlopen(DEM.format(z, x % 2**z, y), timeout=40).read())).convert("RGB")).astype("float32")
        except Exception:
            if i == 3: raise

def dem(z, w, s, e, n):                              # mosaic in Web Mercator that covers lon/lat bounds
    X = lambda lo: (lo + 180) / 360 * 2**z
    Y = lambda la: (1 - math.asinh(math.tan(math.radians(la))) / math.pi) / 2 * 2**z
    x0, x1, y0, y1 = int(X(w)), int(X(e)), int(Y(n)), int(Y(s))
    A = np.zeros(((y1 - y0 + 1) * 256, (x1 - x0 + 1) * 256), "float32")
    with ThreadPoolExecutor(16) as ex:
        for (_, x, y), t in ex.map(tile, [(z, x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)]):
            A[(y - y0) * 256:(y - y0 + 1) * 256, (x - x0) * 256:(x - x0 + 1) * 256] = t[..., 0] * 256 + t[..., 1] + t[..., 2] / 256 - 32768
    u = 2 * R / 2**z
    return A, from_bounds(-R + x0 * u, R - (y1 + 1) * u, -R + (x1 + 1) * u, R - y0 * u, A.shape[1], A.shape[0])

def ramp(t, cols):
    c = np.array([[int(h[i:i + 2], 16) for i in (1, 3, 5)] for h in cols], float); p = np.linspace(0, 1, len(cols))
    return np.stack([np.interp(t, p, c[:, i]) for i in range(3)], -1)

def shade(H, strength):                              # light from the north-west; contrast set by the relief of the map itself
    gy, gx = np.gradient(H); s = np.percentile(np.hypot(gx, gy), 95) + 1e-6; gx, gy = gx / s * strength, gy / s * strength
    nz = 1 / np.sqrt(1 + gx**2 + gy**2); L = np.array([-.5, -.5, .7071])
    return np.clip((-gx * L[0] - gy * L[1] + L[2]) * nz, 0, 1) / .7071

ASP = dict(te=1.3, nk=1.2, dl=1.5, oh=1.42, mk=1.42, uc=1.42, sx=1.02); PAD = dict(te=1.3, nk=1.2, dl=1.25, oh=1.22, mk=1.22, uc=1.3, sx=1.35)
rows = []
for s in ASP:
    lo = [float(r["lon"]) for r in xy if r["system"] == s]; la = [float(r["lat"]) for r in xy if r["system"] == s]
    crs = "+proj=laea +lat_0=%f +lon_0=%f +units=km" % ((min(la) + max(la)) / 2, (min(lo) + max(lo)) / 2)
    X, Y = transform("EPSG:4326", crs, lo, la); w = max(max(X) - min(X), (max(Y) - min(Y)) * ASP[s]) * PAD[s]; h = w / ASP[s]
    cx, cy = (min(X) + max(X)) / 2, (min(Y) + max(Y)) / 2; x0, x1, y0, y1 = cx - w / 2, cx + w / 2, cy - h / 2, cy + h / 2
    rows.append([s, crs, x0, x1, y0, y1]); W = 1100; Hh = round(W / ASP[s])
    ex, ey = transform(crs, "EPSG:4326", [x0, x1, x0, x1, cx, cx], [y0, y0, y1, y1, y0, y1])
    z = min(12, max(5, math.ceil(math.log2(156.543 * math.cos(math.radians(np.mean(la))) / (w / W)))))
    A, T = dem(z, min(ex), min(ey), max(ex), max(ey)); H = np.zeros((Hh, W), "float32")
    reproject(A, H, src_transform=T, src_crs="EPSG:3857", dst_transform=from_bounds(x0, y0, x1, y1, W, Hh), dst_crs=crs, resampling=Resampling.bilinear)
    t = np.clip((H - np.percentile(H, 2)) / (max(np.percentile(H, 98) - np.percentile(H, 2), 40)), 0, 1)
    rgb = ramp(t, ["#eef3e6", "#f6efdc", "#eadcc3", "#dccab0"]) * (1 - .42 * (1 - np.clip(shade(H, 1.0), 0, 1.12)))[..., None]
    Image.fromarray(np.clip(rgb, 0, 255).astype("uint8")).save(os.path.join(out, f"relief_{s}.png")); print(s, "zoom", z, "width km", round(w))
csv.writer(open(os.path.join(root, "data", "map_frames.csv"), "w", newline="")).writerows([["system", "crs", "x0", "x1", "y0", "y1"]] + rows)

# world map, longitude/latitude
b = (-131, 3, 138, 73); W, Hh = 2400, round(2400 * 70 / 269); A, T = dem(4, *b); H = np.zeros((Hh, W), "float32"); D = from_bounds(*b, W, Hh)
reproject(A, H, src_transform=T, src_crs="EPSG:3857", dst_transform=D, dst_crs="EPSG:4326", resampling=Resampling.bilinear)
sea = geometry_mask([f["geometry"] for f in json.load(open(os.path.join(root, "data", "world_land.geojson"), encoding="utf-8"))["features"]], (Hh, W), D)
L = ramp(np.clip(H / 3500, 0, 1)**.6, ["#e9efdf", "#f4ecd8", "#e6d5b8", "#d6c1a2"]) * (1 - .4 * (1 - np.clip(shade(np.where(sea, 0, H), .9), 0, 1.1)))[..., None]
S = ramp(np.clip(-H / 6000, 0, 1), ["#dcebf2", "#c9dfea", "#b7d2e1"]); rgb = np.where(sea[..., None], S, L)
Image.fromarray(np.clip(rgb, 0, 255).astype("uint8")).save(os.path.join(out, "relief_world.png"))

# Sentinel-2 chips, 5.6 x 5.6 km, 10 m pixels. Two matched images of one station, at most 5 days apart, whose rise in turbidity
# is close to the 90 % value of all changes in that system; cloud-free pairs on a wide river were picked by eye.
B = "https://sentinel-cogs.s3.us-west-2.amazonaws.com/sentinel-s2-l2a-cogs/"
N, BRIGHT = 560, 1.15
CH = [("te", "LZ_pagensand_nord_oberflaeche", "32/U/NE/2025/9/S2C_32UNE_20250925_0_L2A", "32/U/NE/2025/9/S2C_32UNE_20250928_0_L2A", 1.37),
      ("nk", "Changam", "52/S/DE/2023/10/S2A_52SDE_20231026_0_L2A", "52/S/DE/2023/10/S2B_52SDE_20231031_0_L2A", 1.73),
      ("dl", "Sac_Decker", "10/S/FH/2017/9/S2A_10SFH_20170927_0_L2A", "10/S/FH/2017/10/S2B_10SFH_20171002_0_L2A", 1.64),
      ("oh", "Hazleton", "16/S/DH/2022/5/S2B_16SDH_20220517_0_L2A", "16/S/DH/2022/5/S2B_16SDH_20220520_0_L2A", 2.47),
      ("mk", "Randolph", "15/S/UD/2018/9/S2A_15SUD_20180922_0_L2A", "15/S/UD/2018/9/S2B_15SUD_20180927_1_L2A", 2.64),
      ("uc", "StateLine", "12/S/XJ/2022/6/S2B_12SXJ_20220623_0_L2A", "12/S/XJ/2022/6/S2A_12SXJ_20220628_0_L2A", 4.38)]
def chip(s, st, p, name, px=N):
    r = next(r for r in xy if r["system"] == s and r["station"] == st)
    with rasterio.open(B + p + "/TCI.tif") as f:
        X, Y = transform("EPSG:4326", f.crs, [float(r["lon"])], [float(r["lat"])]); i, j = f.index(X[0], Y[0])
        im = np.moveaxis(f.read(window=Window(j - N // 2, i - N // 2, N, N), out_shape=(3, px, px), boundless=True, fill_value=0, resampling=Resampling.average), 0, 2)
    Image.fromarray(np.clip(im * BRIGHT, 0, 255).astype("uint8")).save(os.path.join(out, name)); d = p.split("_")[-3]; return f"{d[:4]}-{d[4:6]}-{d[6:]}"
info = []
for s, st, p1, p2, ratio in CH: info.append([s, st, chip(s, st, p1, f"chip_{s}_1.png"), chip(s, st, p2, f"chip_{s}_2.png"), ratio, p1.split("/")[-1], p2.split("/")[-1]]); print(info[-1])
csv.writer(open(os.path.join(root, "data", "chips.csv"), "w", newline="")).writerows([["system", "station", "date1", "date2", "ratio", "scene1", "scene2"]] + info)

# film strip: ten overpasses in a row at Hermann (Missouri), 17 July to 31 August 2020; clear = the image is in the matched data
FILM = [("20200717", 1), ("20200722", 0), ("20200727", 0), ("20200801", 0), ("20200806", 1), ("20200811", 0), ("20200816", 1), ("20200821", 1), ("20200826", 1), ("20200831", 0)]; rows = []
for k, (d, clear) in enumerate(FILM):
    u = B.split("sentinel-s2")[0] + f"?list-type=2&delimiter=/&prefix=sentinel-s2-l2a-cogs/15/S/XC/2020/{int(d[4:6])}/"
    q = [x.split("<")[0] for x in urllib.request.urlopen(u, timeout=40).read().decode().split("<Prefix>") if d in x][-1].strip("/")
    chip("mk", "Hermann", q.split("cogs/")[1], f"film_{k}.png", 280); rows.append([k, 5 * k, f"{d[:4]}-{d[4:6]}-{d[6:]}", clear, q.split("/")[-1]])
csv.writer(open(os.path.join(root, "data", "film.csv"), "w", newline="")).writerows([["k", "day", "date", "clear", "scene"]] + rows); print(rows)

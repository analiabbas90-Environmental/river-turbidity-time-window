"""01_image_points_fast_rivers.py

Purpose : one fixed Sentinel-2 image point per station, for the Upper Colorado (6)
          and the Ohio basin (6). No turbidity value is used here.
Method  : water frequency (MNDWI > 0) in 27-60 clear images, 2021-2025, March-November,
          4 x 4 km box around the station (freq.py). Channel = pixels under water in
          >= 90 % of the images, in water bodies longer than 1 km (Cameo 600 m, because gravel
          bars cut the channel there); ponds drop out, checked by eye.
          Point = place with the largest distance to the bank within 500 m of the
          station; if that channel is < 80 m wide, within 1,000 m, then 1,900 m.
          Points stay 200-500 m away from weirs and bridges seen in the images.
Output  : fr_image_points.csv, fr_image_points.png (check by eye)
Usage   : run in the folder with raw/freq_<site>.npy and raw/rgb_<site>.npy
"""
import sys; sys.path.insert(0, '.')
from s2 import *
from scipy import ndimage as nd
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
S = {'09095500': ('Cameo', 'Colorado'), '09163500': ('StateLine', 'Colorado'), '09180500': ('Cisco', 'Colorado'),
     '09152500': ('GunnisonGJ', 'Gunnison'), '09261000': ('Jensen', 'Green_UT'), '09315000': ('GreenRiverUT', 'Green_UT'),
     '03216070': ('Ironton', 'Ohio'), '03612600': ('Olmsted', 'Ohio'), '03378500': ('NewHarmony', 'Wabash'),
     '03374100': ('Hazleton', 'White'), '03290500': ('Lockport', 'Kentucky'), '03321500': ('Spottsville', 'Green_KY')}
# structures seen by eye in the zoomed images: (metres east, metres north of the station), minimum distance (m)
AVOID = {'03321500': (-20, 90, 500), '03290500': (0, 0, 400), '03374100': (-10, 20, 200)}
rows = []; fig, ax = plt.subplots(3, 4, figsize=(16, 13)); ax = ax.ravel()
for j, (s, (n, riv)) in enumerate(S.items()):
    f = np.load(f'raw/freq_{s}.npy'); rgb = np.load(f'raw/rgb_{s}.npy'); z, b, q, x, y = st(s)
    lab, k = nd.label(f >= .5, np.ones((3, 3))); size = [max(np.ptp(a) for a in np.where(lab == i)) for i in range(1, k + 1)]
    river = np.isin(lab, [j0 + 1 for j0, v in enumerate(size) if v >= (60 if s == '09095500' else 100)]); d = nd.distance_transform_edt((f >= .90) & river) * 10
    r, c = np.indices(f.shape); D = np.hypot(r - 199.5, c - 199.5) * 10
    if s in AVOID:
        ex, no, far = AVOID[s]; d[np.hypot((c - 199.5) * 10 - ex, (199.5 - r) * 10 - no) < far] = 0
    for R in (500, 1000, 1900):
        m = np.where(D <= R, d, 0); i = np.unravel_index(m.argmax(), m.shape)
        if 2 * m.max() >= 80: break
    else:
        o = [(np.where(D <= R, d, 0).max(), R) for R in (500, 1000, 1900)]; best = max(v for v, _ in o); R = min(R for v, R in o if v == best)
        m = np.where(D <= R, d, 0); i = np.unravel_index(m.argmax(), m.shape)
    d5 = nd.distance_transform_edt((f >= .5) & river) * 10; med = 2 * d5[max(0, i[0]-2):i[0]+3, max(0, i[1]-2):i[1]+3].max()
    # pixel (row, col) centre in the box, box origin not on the 10 m grid, so 5 m accuracy; GEE snaps to the grid
    px, py = x - 2000 + i[1] * 10 + 5, y + 2000 - i[0] * 10 - 5
    lon, lat = Transformer.from_crs(32600 + z, 4326, always_xy=True).transform(px, py)
    rows.append(dict(system='Upper Colorado' if s[0:2] == '09' else 'Ohio basin', site_no=s, station=n, river=riv, lon=round(lon, 6), lat=round(lat, 6),
                     crs=f'EPSG:{32600 + z}', width_always_water_m=round(2 * m.max()), width_median_m=round(med), distance_to_station_m=round(D[i]),
                     freq_min_3x3=round(f[i[0] - 1:i[0] + 2, i[1] - 1:i[1] + 2].min(), 2)))
    q0, q1 = max(0, i[0] - 40), max(0, i[1] - 40); g = np.clip(rgb / np.percentile(rgb, 99), 0, 1)[q0:q0 + 81, q1:q1 + 81]
    a = ax[j]; a.imshow(g, interpolation='nearest'); a.add_patch(plt.Rectangle((i[1] - q1 - 1.5, i[0] - q0 - 1.5), 3, 3, fill=False, ec='magenta', lw=2))
    a.contour(f[q0:q0 + 81, q1:q1 + 81] >= .9, [.5], colors='yellow', linewidths=.8); a.set_title(f'{n}: always water {round(2*m.max())} m, median {round(med)} m'); a.set_xticks([]); a.set_yticks([])
o = pd.DataFrame(rows); o.to_csv('fr_image_points.csv', index=False); print(o.to_string())
plt.tight_layout(); plt.savefig('fr_image_points.png', dpi=65)

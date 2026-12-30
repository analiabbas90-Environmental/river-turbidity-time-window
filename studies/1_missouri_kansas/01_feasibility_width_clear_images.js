// =============================================================================
// 01_feasibility_width_clear_images.js
// Run in  : Google Earth Engine Code Editor
//
// Purpose : Feasibility check of USGS turbidity stations in two candidate
//           rivers. No modelling.
//             Delta    : 31 stations, Sacramento-San Joaquin Delta, California
//             Missouri : 7 stations;  Kansas : 5 stations
//           A. River width and mid-channel point near each station.
//           B. For every Sentinel-2 L2A image: number of clear water pixels in
//              the 3x3 mid-channel window.
// Same as the Elbe study:
//   - water mask MNDWI > 0 on the April-October median 2019-2025
//   - clear pixel: Cloud Score+ cs_cdf >= 0.60 and SCL not in
//     {0, 1, 3, 8, 9, 10, 11}; water pixel: SCL = 6 or the spectral rule
//   - exact 3x3 window of 10 m pixels, width = 2 x distance to the bank
// Different from the Elbe study:
//   - search radius r: 150 m in the Delta (same as the Elbe, because channels
//     lie close together), 300 m on the Missouri and Kansas rivers (their USGS
//     coordinates can be on the bank or on a bridge)
//   - UTM zone per station: 10N (Delta), 14N or 15N (Missouri, Kansas)
// Output  : Google Drive, folder "third_river", three CSV files:
//           tr_station_width.csv, tr_clear_images_delta.csv,
//           tr_clear_images_missouri_kansas.csv
// =============================================================================

// ---- 1. Stations (USGS site file, WGS84 / NAD83) ----------------------------
var STATIONS = [
  {id: '11455095', name: 'ShipCh_Freeport', river: 'Delta', lon: -121.583642, lat: 38.476869, crs: 'EPSG:32610', r: 150},
  {id: '11447650', name: 'Sac_Freeport', river: 'Delta', lon: -121.501617, lat: 38.455664, crs: 'EPSG:32610', r: 150},
  {id: '11455136', name: 'ShipCh_Clarksburg', river: 'Delta', lon: -121.614556, lat: 38.404444, crs: 'EPSG:32610', r: 150},
  {id: '11455140', name: 'ToeDrain', river: 'Delta', lon: -121.644722, lat: 38.349167, crs: 'EPSG:32610', r: 150},
  {id: '11455142', name: 'ShipCh_Courtland', river: 'Delta', lon: -121.643889, lat: 38.341667, crs: 'EPSG:32610', r: 150},
  {id: '11455276', name: 'ShagSlough', river: 'Delta', lon: -121.692428, lat: 38.307858, crs: 'EPSG:32610', r: 150},
  {id: '11455165', name: 'MinerSlough', river: 'Delta', lon: -121.630833, lat: 38.291667, crs: 'EPSG:32610', r: 150},
  {id: '11455280', name: 'CacheSl_Hastings', river: 'Delta', lon: -121.709167, lat: 38.275556, crs: 'EPSG:32610', r: 150},
  {id: '11447890', name: 'Sac_AboveDCC', river: 'Delta', lon: -121.518287, lat: 38.257692, crs: 'EPSG:32610', r: 150},
  {id: '11455335', name: 'ShipCh_RioVista', river: 'Delta', lon: -121.666667, lat: 38.256111, crs: 'EPSG:32610', r: 150},
  {id: '11336600', name: 'DeltaCrossCh', river: 'Delta', lon: -121.505278, lat: 38.244722, crs: 'EPSG:32610', r: 150},
  {id: '11455315', name: 'CacheSl_Liberty', river: 'Delta', lon: -121.684286, lat: 38.243011, crs: 'EPSG:32610', r: 150},
  {id: '11447905', name: 'Sac_BelowGeorgiana', river: 'Delta', lon: -121.522731, lat: 38.238804, crs: 'EPSG:32610', r: 150},
  {id: '11455338', name: 'ShipCh_Marker51', river: 'Delta', lon: -121.673956, lat: 38.237392, crs: 'EPSG:32610', r: 150},
  {id: '11447903', name: 'GeorgianaSl', river: 'Delta', lon: -121.517500, lat: 38.237222, crs: 'EPSG:32610', r: 150},
  {id: '11336680', name: 'SMokelumne', river: 'Delta', lon: -121.491111, lat: 38.225556, crs: 'EPSG:32610', r: 150},
  {id: '11336685', name: 'NMokelumne', river: 'Delta', lon: -121.507222, lat: 38.223333, crs: 'EPSG:32610', r: 150},
  {id: '11455385', name: 'CacheSl_Ryer', river: 'Delta', lon: -121.658003, lat: 38.193956, crs: 'EPSG:32610', r: 150},
  {id: '11455420', name: 'Sac_RioVista', river: 'Delta', lon: -121.687008, lat: 38.153281, crs: 'EPSG:32610', r: 150},
  {id: '11336790', name: 'LittlePotatoSl', river: 'Delta', lon: -121.496111, lat: 38.096389, crs: 'EPSG:32610', r: 150},
  {id: '11455478', name: 'Sac_Decker', river: 'Delta', lon: -121.737177, lat: 38.093252, crs: 'EPSG:32610', r: 150},
  {id: '11455485', name: 'Sac_Toland', river: 'Delta', lon: -121.767286, lat: 38.077808, crs: 'EPSG:32610', r: 150},
  {id: '11455498', name: 'Sac_Marker5', river: 'Delta', lon: -121.835808, lat: 38.065781, crs: 'EPSG:32610', r: 150},
  {id: '11455495', name: 'Sac_Marker10', river: 'Delta', lon: -121.799889, lat: 38.059831, crs: 'EPSG:32610', r: 150},
  {id: '11313460', name: 'SJ_Prisoners', river: 'Delta', lon: -121.557222, lat: 38.059444, crs: 'EPSG:32610', r: 150},
  {id: '11337190', name: 'SJ_Jersey', river: 'Delta', lon: -121.688843, lat: 38.052142, crs: 'EPSG:32610', r: 150},
  {id: '11185185', name: 'Mallard', river: 'Delta', lon: -121.920237, lat: 38.042698, crs: 'EPSG:32610', r: 150},
  {id: '11313433', name: 'DutchSlough', river: 'Delta', lon: -121.667731, lat: 38.013533, crs: 'EPSG:32610', r: 150},
  {id: '11312676', name: 'MiddleRiver', river: 'Delta', lon: -121.533700, lat: 37.942269, crs: 'EPSG:32610', r: 150},
  {id: '11304810', name: 'SJ_Garwood', river: 'Delta', lon: -121.330224, lat: 37.935480, crs: 'EPSG:32610', r: 150},
  {id: '11313315', name: 'OldRiver', river: 'Delta', lon: -121.570228, lat: 37.891036, crs: 'EPSG:32610', r: 150},
  {id: '412126095565201', name: 'Omaha',         river: 'Missouri', lon: -95.947778, lat: 41.357472, crs: 'EPSG:32615', r: 300},
  {id: '06610505',        name: 'CouncilBluffs', river: 'Missouri', lon: -95.862500, lat: 41.189167, crs: 'EPSG:32615', r: 300},
  {id: '410333095530101', name: 'LaPlatte',      river: 'Missouri', lon: -95.883669, lat: 41.059353, crs: 'EPSG:32615', r: 300},
  {id: '06818000',        name: 'StJoseph',      river: 'Missouri', lon: -94.856833, lat: 39.753250, crs: 'EPSG:32615', r: 300},
  {id: '06893060',        name: 'Randolph',      river: 'Missouri', lon: -94.494056, lat: 39.151694, crs: 'EPSG:32615', r: 300},
  {id: '06894650',        name: 'Napoleon',      river: 'Missouri', lon: -94.063889, lat: 39.133611, crs: 'EPSG:32615', r: 300},
  {id: '06934500',        name: 'Hermann',       river: 'Missouri', lon: -91.438500, lat: 38.709806, crs: 'EPSG:32615', r: 300},
  {id: '06879150',        name: 'Ogden',         river: 'Kansas',   lon: -96.713339, lat: 39.090276, crs: 'EPSG:32614', r: 300},
  {id: '06887500',        name: 'Wamego',        river: 'Kansas',   lon: -96.305553, lat: 39.198330, crs: 'EPSG:32614', r: 300},
  {id: '06888990',        name: 'Topeka',        river: 'Kansas',   lon: -95.716372, lat: 39.071944, crs: 'EPSG:32615', r: 300},
  {id: '06892350',        name: 'DeSoto',        river: 'Kansas',   lon: -94.964689, lat: 38.983338, crs: 'EPSG:32615', r: 300},
  {id: '06892518',        name: 'LakeQuivira',   river: 'Kansas',   lon: -94.789444, lat: 39.046111, crs: 'EPSG:32615', r: 300}
];

var START = '2017-01-01';
var END   = '2026-12-27';

var csPlus = ee.ImageCollection('GOOGLE/CLOUD_SCORE_PLUS/V1/S2_HARMONIZED');
var s2all  = ee.ImageCollection('COPERNICUS/S2_SR_HARMONIZED');

// ---- 2. Part A: width and mid-channel point of one station ------------------
var stationWidth = function (s) {
  var p = ee.Geometry.Point([s.lon, s.lat]);
  var proj = ee.Projection(s.crs).atScale(10);

  var med = s2all.filterBounds(p)
    .filterDate('2019-01-01', '2026-01-01')
    .filter(ee.Filter.calendarRange(4, 10, 'month'))
    .linkCollection(csPlus, ['cs_cdf'])
    .map(function (img) {
      return img.updateMask(img.select('cs_cdf').gte(0.60))
                .select(['B3', 'B11']).divide(10000);
    })
    .median()
    .reproject(proj);

  var water = med.normalizedDifference(['B3', 'B11']).gt(0).unmask(0)
    .rename('water').reproject(proj);
  // Distance of each water pixel to the nearest non-water pixel (m); land = 0
  var dist = water.not().fastDistanceTransform(64, 'pixels', 'squared_euclidean')
    .sqrt().multiply(10).multiply(water).rename('dist')
    .reproject(proj);

  var best = dist.addBands(ee.Image.pixelLonLat().reproject(proj))
    .reduceRegion({
      reducer: ee.Reducer.max(3),
      geometry: p.buffer(s.r),
      crs: s.crs, scale: 10, maxPixels: 1e8
    });
  var dMax = ee.Number(best.get('max'));
  var mid = ee.Geometry.Point([best.get('max1'), best.get('max2')]);

  return ee.Feature(mid, {
    site_no: 'USGS_' + s.id, station: s.name, river: s.river,
    usgs_lon: s.lon, usgs_lat: s.lat,
    mid_lon: best.get('max1'), mid_lat: best.get('max2'),
    mid_to_usgs_m: mid.distance(p, 1),
    mid_dist_bank_m: dMax,
    width_approx_m: dMax.multiply(2)
  });
};

// ---- 3. Part B: clear water pixels per image for one station ----------------
var stationImages = function (s, midFeature) {
  var p = ee.Geometry.Point([s.lon, s.lat]);
  var xy = midFeature.geometry().transform(s.crs, 0.01).coordinates();
  var x = ee.Number(xy.get(0)).divide(10).floor().multiply(10).add(5);
  var y = ee.Number(xy.get(1)).divide(10).floor().multiply(10).add(5);
  var win = ee.Geometry.Rectangle([x.subtract(15), y.subtract(15),
                                   x.add(15), y.add(15)], s.crs, false);

  return s2all.filterBounds(p)
    .filterDate(START, END)
    .linkCollection(csPlus, ['cs_cdf'])
    .map(function (img) {
      var b = img.select(['B3', 'B4', 'B8', 'B11']).divide(10000);
      var scl = img.select('SCL');
      var badScl = scl.eq(0).or(scl.eq(1)).or(scl.eq(3)).or(scl.eq(8))
                      .or(scl.eq(9)).or(scl.eq(10)).or(scl.eq(11));
      var clear = img.select('cs_cdf').gte(0.60).and(badScl.not()).unmask(0);
      var waterSpec = b.normalizedDifference(['B3', 'B11']).gt(0)
        .and(b.normalizedDifference(['B8', 'B4']).lt(0.25))
        .and(b.select('B8').lt(0.20)).and(b.select('B11').lt(0.15));
      var water = scl.eq(6).or(waterSpec).unmask(0);
      var valid = b.select('B3').mask().gt(0);

      var counts = ee.Image.cat([
        valid.rename('n_valid'),
        clear.and(valid).rename('n_clear'),
        clear.and(water).and(valid).rename('n_clearwater')
      ]).unmask(0).reduceRegion({
        reducer: ee.Reducer.sum().unweighted(), geometry: win,
        crs: s.crs, scale: 10, maxPixels: 1e6
      });
      var t = ee.Date(img.get('system:time_start'));
      return ee.Feature(null, counts).set({
        site_no: 'USGS_' + s.id, station: s.name, river: s.river,
        date: t.format('YYYY-MM-dd'), time_utc: t.format('HH:mm'),
        tile: img.get('MGRS_TILE'), image_id: img.get('system:index')
      });
    });
};

// ---- 4. Run for all stations ------------------------------------------------
var widthList = STATIONS.map(stationWidth);
var widthTable = ee.FeatureCollection(widthList);
var imageTable = function (isDelta) {
  var parts = [];
  STATIONS.forEach(function (s, i) {
    if ((s.river === 'Delta') === isDelta) {
      parts.push(stationImages(s, widthList[i]));
    }
  });
  return ee.FeatureCollection(parts).flatten()
    .filter(ee.Filter.gt('n_valid', 0));
};

// ---- 5. Map: check by eye that each yellow point is in the river ------------
Map.setOptions('SATELLITE');
Map.addLayer(ee.FeatureCollection(STATIONS.map(function (s) {
  return ee.Feature(ee.Geometry.Point([s.lon, s.lat]), {station: s.name});
})), {color: 'FF0000'}, 'USGS stations (red)');
Map.addLayer(widthTable, {color: 'FFFF00'}, 'Mid-channel points (yellow)');
Map.setCenter(-121.60, 38.18, 11);   // Delta

// ---- 6. Export to Google Drive ----------------------------------------------
Export.table.toDrive({
  collection: widthTable,
  description: 'tr_station_width',
  folder: 'third_river',
  fileNamePrefix: 'tr_station_width',
  fileFormat: 'CSV',
  selectors: ['site_no', 'station', 'river', 'usgs_lon', 'usgs_lat', 'mid_lon',
              'mid_lat', 'mid_to_usgs_m', 'mid_dist_bank_m', 'width_approx_m']
});
var exportImages = function (isDelta, name) {
  Export.table.toDrive({
    collection: imageTable(isDelta),
    description: name,
    folder: 'third_river',
    fileNamePrefix: name,
    fileFormat: 'CSV',
    selectors: ['site_no', 'station', 'river', 'date', 'time_utc', 'tile',
                'image_id', 'n_valid', 'n_clear', 'n_clearwater']
  });
};
exportImages(true,  'tr_clear_images_delta');
exportImages(false, 'tr_clear_images_missouri_kansas');
print('Script is ready. Open the Tasks tab and run the three exports.');

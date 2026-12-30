// =============================================================================
// 02_extract_s2_fast_rivers.js
// Run in  : Google Earth Engine Code Editor
//
// Purpose : Extract the 20 Sentinel-2 predictors for every overpass 2017-2026
//           at 12 image windows (3x3 pixels): Upper Colorado (6 stations) and
//           Ohio basin (6 stations). No turbidity value is used here.
// Same as the Missouri + Kansas study (03_extract_s2_predictors.js, 04_extract_s2_new_points.js):
//   - collection, masks, water rule, 3x3 window, median, 20 predictors
// Different from 04_extract_s2_new_points.js:
//   - 12 new stations; image points come from 01_image_points_fast_rivers.py
//   - one export task per system, so that one system can be left out
//   - a column "system" is added
// Output  : Google Drive, folder "fast_rivers":
//           uc_s2_predictors.csv (Upper Colorado), oh_s2_predictors.csv (Ohio basin)
//           -> save them in <data root>\fast_rivers\data\raw\sentinel2\
// =============================================================================

// ---- 1. Image points (fr_image_points.csv from 01_image_points_fast_rivers.py, WGS84) ------------
var STATIONS = [
  {id: '09095500', name: 'Cameo', system: 'UpperColorado', river: 'Colorado', lon: -108.260478, lat: 39.253561, crs: 'EPSG:32612'},
  {id: '09163500', name: 'StateLine', system: 'UpperColorado', river: 'Colorado', lon: -109.026445, lat: 39.132506, crs: 'EPSG:32612'},
  {id: '09180500', name: 'Cisco', system: 'UpperColorado', river: 'Colorado', lon: -109.296252, lat: 38.811348, crs: 'EPSG:32612'},
  {id: '09152500', name: 'GunnisonGJ', system: 'UpperColorado', river: 'Gunnison', lon: -108.454307, lat: 38.976143, crs: 'EPSG:32612'},
  {id: '09261000', name: 'Jensen', system: 'UpperColorado', river: 'Green_UT', lon: -109.236748, lat: 40.41176, crs: 'EPSG:32612'},
  {id: '09315000', name: 'GreenRiverUT', system: 'UpperColorado', river: 'Green_UT', lon: -110.150435, lat: 38.987023, crs: 'EPSG:32612'},
  {id: '03216070', name: 'Ironton', system: 'OhioBasin', river: 'Ohio', lon: -82.686596, lat: 38.528036, crs: 'EPSG:32617'},
  {id: '03612600', name: 'Olmsted', system: 'OhioBasin', river: 'Ohio', lon: -89.05734, lat: 37.183608, crs: 'EPSG:32616'},
  {id: '03378500', name: 'NewHarmony', system: 'OhioBasin', river: 'Wabash', lon: -87.9444, lat: 38.127938, crs: 'EPSG:32616'},
  {id: '03374100', name: 'Hazleton', system: 'OhioBasin', river: 'White', lon: -87.55569, lat: 38.489883, crs: 'EPSG:32616'},
  {id: '03290500', name: 'Lockport', system: 'OhioBasin', river: 'Kentucky', lon: -84.960144, lat: 38.441906, crs: 'EPSG:32616'},
  {id: '03321500', name: 'Spottsville', system: 'OhioBasin', river: 'Green_KY', lon: -87.407268, lat: 37.855186, crs: 'EPSG:32616'}
];
var START = '2017-01-01';
var END   = '2027-01-01';

// ---- 2. Exact 3x3 window on the 10 m UTM grid -------------------------------
var makeWindow = function (s) {
  var xy = ee.Geometry.Point([s.lon, s.lat]).transform(s.crs, 0.01).coordinates();
  var x = ee.Number(xy.get(0)).divide(10).floor().multiply(10).add(5);
  var y = ee.Number(xy.get(1)).divide(10).floor().multiply(10).add(5);
  var sq = ee.Geometry.Rectangle([x.subtract(15), y.subtract(15),
                                  x.add(15), y.add(15)], s.crs, false);
  return ee.Feature(sq, {site_no: 'USGS_' + s.id, station: s.name,
                         river: s.river, system: s.system, x_utm: x, y_utm: y, crs: s.crs});
};

// ---- 3. Collections ---------------------------------------------------------
var csPlus = ee.ImageCollection('GOOGLE/CLOUD_SCORE_PLUS/V1/S2_HARMONIZED');
var s2all  = ee.ImageCollection('COPERNICUS/S2_SR_HARMONIZED');

var BANDS = ['B2', 'B3', 'B4', 'B5', 'B6', 'B7', 'B8', 'B8A', 'B11', 'B12'];
var EPS = 1e-6;

// ---- 4. Per-image processing ------------------------------------------------
var addPredictors = function (img, w, crs) {
  var b   = img.select(BANDS).divide(10000);
  var scl = img.select('SCL');
  var cs  = img.select('cs_cdf');

  var ndwi  = b.normalizedDifference(['B3', 'B8']).rename('NDWI');
  var mndwi = b.normalizedDifference(['B3', 'B11']).rename('MNDWI');
  var ndvi  = b.normalizedDifference(['B8', 'B4']).rename('NDVI');
  var ndci  = b.normalizedDifference(['B5', 'B4']).rename('NDCI');
  var ndti  = b.normalizedDifference(['B4', 'B3']).rename('NDTI');
  var ratio = function (num, den, name) {
    return b.select(num).divide(b.select(den).add(EPS)).rename(name);
  };
  var idx = ee.Image.cat([
    ndwi, mndwi, ndvi, ndci, ndti,
    ratio('B2', 'B3', 'Blue_Green'),
    ratio('B3', 'B4', 'Green_Red'),
    ratio('B4', 'B3', 'Red_Green'),
    ratio('B5', 'B4', 'RedEdge_Red'),
    ratio('B8', 'B4', 'NIR_Red')
  ]);

  var badScl = scl.eq(0).or(scl.eq(1)).or(scl.eq(3)).or(scl.eq(8))
                  .or(scl.eq(9)).or(scl.eq(10)).or(scl.eq(11));
  var clear = cs.gte(0.60).and(badScl.not());
  var waterSpec = mndwi.gt(0).and(ndvi.lt(0.25))
                    .and(b.select('B8').lt(0.20)).and(b.select('B11').lt(0.15));
  var water = scl.eq(6).or(waterSpec);
  var cw = clear.and(water);

  var pred = b.addBands(idx).addBands(cs.rename('cs_cdf'))
              .updateMask(cw);
  var valid = b.select('B2').mask().gt(0);
  var counts = ee.Image.cat([
    valid.rename('n_valid'),
    clear.and(valid).rename('n_clear'),
    water.and(valid).rename('n_water'),
    cw.and(valid).rename('n_clearwater')
  ]).updateMask(valid);

  var t = ee.Date(img.get('system:time_start'));
  var props = {
    image_id:     img.get('system:index'),
    date:         t.format('YYYY-MM-dd'),
    time_utc:     t.format('HH:mm'),
    tile:         img.get('MGRS_TILE'),
    spacecraft:   img.get('SPACECRAFT_NAME'),
    baseline:     img.get('PROCESSING_BASELINE'),
    sun_zenith:   img.get('MEAN_SOLAR_ZENITH_ANGLE'),
    cloud_pct_tile: img.get('CLOUDY_PIXEL_PERCENTAGE')
  };

  var med = pred.reduceRegion({
    reducer: ee.Reducer.median(), geometry: w.geometry(),
    crs: crs, scale: 10, maxPixels: 1e6
  });
  var cnt = counts.reduceRegion({
    reducer: ee.Reducer.sum().unweighted(), geometry: w.geometry(),
    crs: crs, scale: 10, maxPixels: 1e6
  });
  return ee.Feature(null, w.toDictionary()).set(props).set(med).set(cnt);
};

// ---- 5. One table per system -------------------------------------------------
var systemTable = function (system) {
  var parts = STATIONS.filter(function (s) { return s.system === system; })
    .map(function (s) {
      var w = makeWindow(s);
      return s2all.filterBounds(ee.Geometry.Point([s.lon, s.lat]))
        .filterDate(START, END)
        .linkCollection(csPlus, ['cs_cdf'])
        .map(function (img) { return addPredictors(img, w, s.crs); });
    });
  return ee.FeatureCollection(parts).flatten()
    .filter(ee.Filter.gt('n_valid', 0));
};

// ---- 6. Map: every yellow square must lie on water, away from the banks -----
var windows = ee.FeatureCollection(STATIONS.map(makeWindow));
Map.setOptions('SATELLITE');
Map.addLayer(windows, {color: 'FFFF00'}, '3x3 windows');
STATIONS.forEach(function (s) {
  var b = ui.Button({label: s.name, onClick: function () {
    Map.setCenter(s.lon, s.lat, 16);
  }});
  print(b);
});
Map.setCenter(STATIONS[0].lon, STATIONS[0].lat, 16);

// ---- 7. Export --------------------------------------------------------------
var SEL = ['site_no', 'station', 'system', 'river', 'date', 'time_utc', 'image_id', 'tile', 'spacecraft',
           'baseline', 'sun_zenith', 'cloud_pct_tile',
           'n_valid', 'n_clear', 'n_water', 'n_clearwater', 'cs_cdf',
           'B2', 'B3', 'B4', 'B5', 'B6', 'B7', 'B8', 'B8A', 'B11', 'B12',
           'NDWI', 'MNDWI', 'NDVI', 'NDCI', 'NDTI',
           'Blue_Green', 'Green_Red', 'Red_Green', 'RedEdge_Red', 'NIR_Red',
           'x_utm', 'y_utm', 'crs'];

var exportSystem = function (system, prefix) {
  Export.table.toDrive({
    collection: systemTable(system),
    description: prefix + '_s2_predictors',
    folder: 'fast_rivers',
    fileNamePrefix: prefix + '_s2_predictors',
    fileFormat: 'CSV',
    selectors: SEL
  });
};
exportSystem('UpperColorado', 'uc');
exportSystem('OhioBasin', 'oh');
print('Ready. Open the Tasks tab and run the export of each system you need.');

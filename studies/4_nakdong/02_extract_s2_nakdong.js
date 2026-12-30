// =============================================================================
// 02_extract_s2_nakdong.js
// Run in  : Google Earth Engine Code Editor
//
// Purpose : Extract the 20 Sentinel-2 predictors for every overpass 2017-2025
//           at the 14 image windows (3x3 pixels) in the Nakdong River.
//           No turbidity value is used here.
// Same as the tidal Elbe study (02_extract_s2_tidal_elbe.js):
//   - collection, masks, water rule, 3x3 window, median, 20 predictors, columns
// Different from 02_extract_s2_tidal_elbe.js:
//   - 14 stations in South Korea, UTM zone 52N; image points come from 01_image_points_nakdong.py
//   - Gumi is extracted too, but it is not used in the main analysis
// Output  : Google Drive, folder "nakdong": nk_s2_predictors.csv
//           -> save it in <data root>\nakdong\data\raw\sentinel2\
// =============================================================================

// ---- 1. Image points (nk_image_points.csv from 01_image_points_nakdong.py, WGS84) ------------
var STATIONS = [
  {id: 'S02022', name: 'Hoesang', river: 'Nakdong', part: 'Upper', lon: 128.259641, lat: 36.451428, crs: 'EPSG:32652'},
  {id: 'S02020', name: 'Sinam', river: 'Nakdong', part: 'Upper', lon: 128.307159, lat: 36.403392, crs: 'EPSG:32652'},
  {id: 'S02021', name: 'Dogae', river: 'Nakdong', part: 'Upper', lon: 128.342184, lat: 36.269984, crs: 'EPSG:32652'},
  {id: 'S02012', name: 'Haepyeong', river: 'Nakdong', part: 'Upper', lon: 128.366861, lat: 36.192044, crs: 'EPSG:32652'},
  {id: 'S02019', name: 'Gumi', river: 'Nakdong', part: 'Upper', lon: 128.392386, lat: 36.083989, crs: 'EPSG:32652'},
  {id: 'S02015', name: 'Chilgok', river: 'Nakdong', part: 'Upper', lon: 128.387406, lat: 36.067375, crs: 'EPSG:32652'},
  {id: 'S02003', name: 'Waegwan', river: 'Nakdong', part: 'Upper', lon: 128.391645, lat: 35.978141, crs: 'EPSG:32652'},
  {id: 'S02009', name: 'Dasan', river: 'Nakdong', part: 'Upper', lon: 128.409895, lat: 35.850927, crs: 'EPSG:32652'},
  {id: 'S02002', name: 'Goryeong', river: 'Nakdong', part: 'Lower', lon: 128.38515, lat: 35.756675, crs: 'EPSG:32652'},
  {id: 'S02005', name: 'Jeokpo', river: 'Nakdong', part: 'Lower', lon: 128.355134, lat: 35.610635, crs: 'EPSG:32652'},
  {id: 'S02007', name: 'Chilseo', river: 'Nakdong', part: 'Lower', lon: 128.447437, lat: 35.385319, crs: 'EPSG:32652'},
  {id: 'S02006', name: 'Cheongam', river: 'Nakdong', part: 'Lower', lon: 128.518289, lat: 35.394639, crs: 'EPSG:32652'},
  {id: 'S02008', name: 'Changam', river: 'Nakdong', part: 'Lower', lon: 128.831488, lat: 35.383039, crs: 'EPSG:32652'},
  {id: 'S02017', name: 'Sangdong', river: 'Nakdong', part: 'Lower', lon: 128.934352, lat: 35.347792, crs: 'EPSG:32652'}
];
var START = '2017-01-01';
var END   = '2026-01-01';

// ---- 2. Exact 3x3 window on the 10 m UTM grid -------------------------------
var makeWindow = function (s) {
  var xy = ee.Geometry.Point([s.lon, s.lat]).transform(s.crs, 0.01).coordinates();
  var x = ee.Number(xy.get(0)).divide(10).floor().multiply(10).add(5);
  var y = ee.Number(xy.get(1)).divide(10).floor().multiply(10).add(5);
  var sq = ee.Geometry.Rectangle([x.subtract(15), y.subtract(15),
                                  x.add(15), y.add(15)], s.crs, false);
  return ee.Feature(sq, {site_no: s.id, station: s.name,
                         river: s.river, part: s.part, x_utm: x, y_utm: y, crs: s.crs});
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

// ---- 5. One table for all stations ------------------------------------------
var table = ee.FeatureCollection(STATIONS.map(function (s) {
  var w = makeWindow(s);
  return s2all.filterBounds(ee.Geometry.Point([s.lon, s.lat]))
    .filterDate(START, END)
    .linkCollection(csPlus, ['cs_cdf'])
    .map(function (img) { return addPredictors(img, w, s.crs); });
})).flatten().filter(ee.Filter.gt('n_valid', 0));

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
var SEL = ['site_no', 'station', 'river', 'part', 'date', 'time_utc', 'image_id', 'tile', 'spacecraft',
           'baseline', 'sun_zenith', 'cloud_pct_tile',
           'n_valid', 'n_clear', 'n_water', 'n_clearwater', 'cs_cdf',
           'B2', 'B3', 'B4', 'B5', 'B6', 'B7', 'B8', 'B8A', 'B11', 'B12',
           'NDWI', 'MNDWI', 'NDVI', 'NDCI', 'NDTI',
           'Blue_Green', 'Green_Red', 'Red_Green', 'RedEdge_Red', 'NIR_Red',
           'x_utm', 'y_utm', 'crs'];

Export.table.toDrive({
  collection: table,
  description: 'nk_s2_predictors',
  folder: 'nakdong',
  fileNamePrefix: 'nk_s2_predictors',
  fileFormat: 'CSV',
  selectors: SEL
});
print('Ready. Open the Tasks tab and run the export nk_s2_predictors.');

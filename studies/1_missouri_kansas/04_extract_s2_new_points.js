// =============================================================================
// 04_extract_s2_new_points.js
// Run in  : Google Earth Engine Code Editor
//
// Purpose : Extract the 20 Sentinel-2 predictors again for four Kansas River
//           stations at better points. At the first points (03_extract_s2_predictors.js) moving
//           sand bars touched the 3x3 window on some dates.
// Same as 03_extract_s2_predictors.js: collection, masks, window, predictors and columns.
// Different from 03_extract_s2_predictors.js: only the four points. Each new point is the place
//   within 800 m of the first point that stayed under water on most dates
//   (64 to 70 clear images, March-November 2019-2026):
//   Ogden 81 -> 86 %, Wamego 61 -> 94 %, Topeka 52 -> 92 %, De Soto 50 -> 99 %.
//   Shift: 228, 540, 404 and 466 m. The other 8 stations are not extracted again.
// Output  : Google Drive, folder "third_river":
//           mk_s2_predictors_kansas_new_points.csv
//           -> save in <data root>\third_river\data\raw\sentinel2\
// =============================================================================

// ---- 1. New points (WGS84) ------------------------------------------
var STATIONS = [
  {id: '06879150', name: 'Ogden', river: 'Kansas', lon: -96.719258, lat: 39.091349, crs: 'EPSG:32614'},
  {id: '06887500', name: 'Wamego', river: 'Kansas', lon: -96.308986, lat: 39.196832, crs: 'EPSG:32614'},
  {id: '06888990', name: 'Topeka', river: 'Kansas', lon: -95.708548, lat: 39.073486, crs: 'EPSG:32615'},
  {id: '06892350', name: 'DeSoto', river: 'Kansas', lon: -94.962311, lat: 38.981995, crs: 'EPSG:32615'}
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
                         river: s.river, x_utm: x, y_utm: y, crs: s.crs});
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

// ---- 5. One table per river -------------------------------------------------
var riverTable = function (river) {
  var parts = STATIONS.filter(function (s) { return s.river === river; })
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
var SEL = ['site_no', 'station', 'river', 'date', 'time_utc', 'image_id', 'tile', 'spacecraft',
           'baseline', 'sun_zenith', 'cloud_pct_tile',
           'n_valid', 'n_clear', 'n_water', 'n_clearwater', 'cs_cdf',
           'B2', 'B3', 'B4', 'B5', 'B6', 'B7', 'B8', 'B8A', 'B11', 'B12',
           'NDWI', 'MNDWI', 'NDVI', 'NDCI', 'NDTI',
           'Blue_Green', 'Green_Red', 'Red_Green', 'RedEdge_Red', 'NIR_Red',
           'x_utm', 'y_utm', 'crs'];

Export.table.toDrive({
  collection: riverTable('Kansas'),
  description: 'mk_s2_predictors_kansas_new_points',
  folder: 'third_river',
  fileNamePrefix: 'mk_s2_predictors_kansas_new_points',
  fileFormat: 'CSV',
  selectors: SEL
});
print('Ready. Open the Tasks tab and run the export.');

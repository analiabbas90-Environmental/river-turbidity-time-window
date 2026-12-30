// =============================================================================
// 03_extract_s2_predictors.js
// Run in  : Google Earth Engine Code Editor
//
// Purpose : Extract the 20 Sentinel-2 predictors for every overpass 2017-2026
//           at the 12 Missouri + Kansas mid-channel windows (3x3 pixels).
//           Pairs with the USGS values for any time gap are built later in R.
// Same as the Elbe study (05_extract_s2_windows.js):
//   - S2_SR_HARMONIZED, reflectance 0-1, Cloud Score+ cs_cdf >= 0.60, same SCL
//     exclusions, same water rule, median over the clear water pixels
//   - all overpasses are kept with their pixel counts; the 9 of 9 rule is
//     applied in R
// Different from the Elbe study:
//   - 12 stations, mid-channel only (no bank window: the Elbe showed that the
//     river is well mixed, and the bank test is not a question here)
//   - UTM zone per station (14N for Ogden and Wamego, 15N for the others)
//   - one export per river, so a failed task does not stop the other one
// Output  : Google Drive, folder "third_river":
//           mk_s2_predictors_missouri.csv, mk_s2_predictors_kansas.csv
//           -> save both in <data root>\third_river\data\raw\sentinel2\
// =============================================================================

// ---- 1. Mid-channel points (tr_station_width.csv from 01_feasibility_width_clear_images.js, WGS84) ------
var STATIONS = [
  {id: '412126095565201', name: 'Omaha', river: 'Missouri', lon: -95.949054, lat: 41.355914, crs: 'EPSG:32615'},
  {id: '06610505', name: 'CouncilBluffs', river: 'Missouri', lon: -95.861728, lat: 41.187721, crs: 'EPSG:32615'},
  {id: '410333095530101', name: 'LaPlatte', river: 'Missouri', lon: -95.882439, lat: 41.061834, crs: 'EPSG:32615'},
  {id: '06818000', name: 'StJoseph', river: 'Missouri', lon: -94.858434, lat: 39.755435, crs: 'EPSG:32615'},
  {id: '06893060', name: 'Randolph', river: 'Missouri', lon: -94.494442, lat: 39.150353, crs: 'EPSG:32615'},
  {id: '06894650', name: 'Napoleon', river: 'Missouri', lon: -94.061177, lat: 39.135280, crs: 'EPSG:32615'},
  {id: '06934500', name: 'Hermann', river: 'Missouri', lon: -91.441416, lat: 38.709157, crs: 'EPSG:32615'},
  {id: '06879150', name: 'Ogden', river: 'Kansas', lon: -96.716678, lat: 39.090713, crs: 'EPSG:32614'},
  {id: '06887500', name: 'Wamego', river: 'Kansas', lon: -96.302796, lat: 39.196734, crs: 'EPSG:32614'},
  {id: '06888990', name: 'Topeka', river: 'Kansas', lon: -95.713293, lat: 39.073116, crs: 'EPSG:32615'},
  {id: '06892350', name: 'DeSoto', river: 'Kansas', lon: -94.967580, lat: 38.982582, crs: 'EPSG:32615'},
  {id: '06892518', name: 'LakeQuivira', river: 'Kansas', lon: -94.792409, lat: 39.044874, crs: 'EPSG:32615'}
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

['Missouri', 'Kansas'].forEach(function (river) {
  var name = 'mk_s2_predictors_' + river.toLowerCase();
  Export.table.toDrive({
    collection: riverTable(river),
    description: name,
    folder: 'third_river',
    fileNamePrefix: name,
    fileFormat: 'CSV',
    selectors: SEL
  });
});
print('Ready. Open the Tasks tab and run the two exports.');

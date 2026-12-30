// =============================================================================
// 12_extract_s2_delta.js
// Run in  : Google Earth Engine Code Editor
//
// Purpose : Extract the 20 Sentinel-2 predictors for every overpass 2017-2026
//           at the 21 mid-channel windows (3x3 pixels) in the California Delta.
//           Pairs with the USGS values (days and hours) are built later.
// Same as the Missouri + Kansas study (03_extract_s2_predictors.js):
//   - collection, masks, water rule, 3x3 window, median, 20 predictors, columns
// Different from 03_extract_s2_predictors.js:
//   - 21 stations in one UTM zone (10N)
//   - two exports (north and south), so a failed task does not stop the other
//   - Marker 5 and Marker 10 are left out: their only sensor is near the bed
// Output  : Google Drive, folder "third_river":
//           dl_s2_predictors_north.csv, dl_s2_predictors_south.csv
//           -> save both in <data root>\third_river\data\raw\sentinel2\
// =============================================================================

// ---- 1. Mid-channel points (tr_station_width.csv from 01_feasibility_width_clear_images.js, WGS84) ------
var STATIONS = [
  {id: '11455095', name: 'ShipCh_Freeport', river: 'Delta', part: 'Ship channel', lon: -121.584455, lat: 38.476771, crs: 'EPSG:32610'},
  {id: '11455136', name: 'ShipCh_Clarksburg', river: 'Delta', part: 'Ship channel', lon: -121.615165, lat: 38.405495, crs: 'EPSG:32610'},
  {id: '11455142', name: 'ShipCh_Courtland', river: 'Delta', part: 'Ship channel', lon: -121.644163, lat: 38.342933, crs: 'EPSG:32610'},
  {id: '11455335', name: 'ShipCh_RioVista', river: 'Delta', part: 'Ship channel', lon: -121.667620, lat: 38.255426, crs: 'EPSG:32610'},
  {id: '11455338', name: 'ShipCh_Marker51', river: 'Delta', part: 'Ship channel', lon: -121.672854, lat: 38.237822, crs: 'EPSG:32610'},
  {id: '11447650', name: 'Sac_Freeport', river: 'Delta', part: 'Upper Sacramento', lon: -121.501796, lat: 38.454926, crs: 'EPSG:32610'},
  {id: '11447890', name: 'Sac_AboveDCC', river: 'Delta', part: 'Upper Sacramento', lon: -121.518977, lat: 38.258780, crs: 'EPSG:32610'},
  {id: '11336600', name: 'DeltaCrossCh', river: 'Delta', part: 'Upper Sacramento', lon: -121.503720, lat: 38.244799, crs: 'EPSG:32610'},
  {id: '11447905', name: 'Sac_BelowGeorgiana', river: 'Delta', part: 'Upper Sacramento', lon: -121.524289, lat: 38.239112, crs: 'EPSG:32610'},
  {id: '11455280', name: 'CacheSl_Hastings', river: 'Delta', part: 'Cache Slough', lon: -121.707849, lat: 38.274801, crs: 'EPSG:32610'},
  {id: '11455315', name: 'CacheSl_Liberty', river: 'Delta', part: 'Cache Slough', lon: -121.683028, lat: 38.243884, crs: 'EPSG:32610'},
  {id: '11455385', name: 'CacheSl_Ryer', river: 'Delta', part: 'Cache Slough', lon: -121.657092, lat: 38.194024, crs: 'EPSG:32610'},
  {id: '11455420', name: 'Sac_RioVista', river: 'Delta', part: 'Lower Sacramento', lon: -121.685914, lat: 38.153346, crs: 'EPSG:32610'},
  {id: '11455478', name: 'Sac_Decker', river: 'Delta', part: 'Lower Sacramento', lon: -121.735928, lat: 38.092342, crs: 'EPSG:32610'},
  {id: '11455485', name: 'Sac_Toland', river: 'Delta', part: 'Lower Sacramento', lon: -121.766755, lat: 38.076537, crs: 'EPSG:32610'},
  {id: '11185185', name: 'Mallard', river: 'Delta', part: 'Lower Sacramento', lon: -121.919781, lat: 38.043977, crs: 'EPSG:32610'},
  {id: '11336790', name: 'LittlePotatoSl', river: 'Delta', part: 'Central and south', lon: -121.495667, lat: 38.097532, crs: 'EPSG:32610'},
  {id: '11313460', name: 'SJ_Prisoners', river: 'Delta', part: 'Central and south', lon: -121.557630, lat: 38.060728, crs: 'EPSG:32610'},
  {id: '11337190', name: 'SJ_Jersey', river: 'Delta', part: 'Central and south', lon: -121.690219, lat: 38.052908, crs: 'EPSG:32610'},
  {id: '11313433', name: 'DutchSlough', river: 'Delta', part: 'Central and south', lon: -121.669064, lat: 38.012746, crs: 'EPSG:32610'},
  {id: '11312676', name: 'MiddleRiver', river: 'Delta', part: 'Central and south', lon: -121.532747, lat: 37.942451, crs: 'EPSG:32610'}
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

// ---- 5. Two tables: north and south -----------------------------------------
var NORTH = ['Ship channel', 'Upper Sacramento'];
var areaTable = function (isNorth) {
  var parts = STATIONS.filter(function (s) {
    return (NORTH.indexOf(s.part) >= 0) === isNorth;
  })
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
var SEL = ['site_no', 'station', 'river', 'part', 'date', 'time_utc', 'image_id', 'tile', 'spacecraft',
           'baseline', 'sun_zenith', 'cloud_pct_tile',
           'n_valid', 'n_clear', 'n_water', 'n_clearwater', 'cs_cdf',
           'B2', 'B3', 'B4', 'B5', 'B6', 'B7', 'B8', 'B8A', 'B11', 'B12',
           'NDWI', 'MNDWI', 'NDVI', 'NDCI', 'NDTI',
           'Blue_Green', 'Green_Red', 'Red_Green', 'RedEdge_Red', 'NIR_Red',
           'x_utm', 'y_utm', 'crs'];

[true, false].forEach(function (isNorth) {
  var name = 'dl_s2_predictors_' + (isNorth ? 'north' : 'south');
  Export.table.toDrive({
    collection: areaTable(isNorth),
    description: name,
    folder: 'third_river',
    fileNamePrefix: name,
    fileFormat: 'CSV',
    selectors: SEL
  });
});
print('Ready. Open the Tasks tab and run the two exports.');

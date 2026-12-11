import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_map/flutter_map.dart';
import 'google_places_client.dart';
import 'google_tiles.dart';

class TMapConfig {
  /// Global Google Maps API Key fallback.
  static String? googleMapApiKey;

  /// Global defaults for Places autocomplete / details / geocoding (language, region, country filter, bias...).
  /// Per-widget `config` values override these. Example:
  /// `TMapConfig.placesConfig = TGooglePlacesConfig(languageCode: 'en', regionCode: 'lk', includedRegionCodes: ['lk']);`
  static TGooglePlacesConfig placesConfig = const TGooglePlacesConfig();

  /// Google Places API (New) base, e.g. point at a proxy to hide the key.
  static String placesApiBase = 'https://places.googleapis.com/v1';

  /// Google Maps web-service base (Geocoding / Directions).
  static String mapsApiBase = 'https://maps.googleapis.com/maps/api';

  /// Google Map Tiles API base (official 2D tiles, needs the Map Tiles API enabled on the key).
  static String tilesApiBase = 'https://tile.googleapis.com/v1';

  /// Tile url for [MapTileType.osm]. Defaults to the keyless OSM server (CARTO now requires an API key).
  /// Placeholders: {z} {x} {y}, plus {s} (see [osmSubdomains]), {style} (dark_all/light_all) and {scale} (@2x).
  /// Set this to a keyed provider (MapTiler, Stadia, CARTO...) if needed.
  static String osmTileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static List<String> osmSubdomains = const [];

  /// Tile type used when a map doesn't set `mapType`. Defaults to google when [googleMapApiKey] is set, else osm.
  static MapTileType? mapType;
  static MapTileType get defaultMapType => mapType ?? ((googleMapApiKey?.isNotEmpty ?? false) ? MapTileType.google : MapTileType.osm);

  static LatLng mapCenter = LatLng(9.663812, 80.006043);

  /// In dark mode, maps without a dark style of their own (Google tiles, an [osmTileUrl] without `{style}`) are drawn dark by inverting their
  /// colours. False shows them in their normal light style instead; a tile source with a real dark style still uses it.
  static bool tintTilesInDarkMode = true;

  /// A Google Map ID (cloud-based map style). When set, the location picker draws a Google map (google_maps_flutter) styled by it; otherwise
  /// it draws [mapType] tiles with flutter_map. On the web its dark variant is used in dark mode when the style has one.
  static String? googleMapId;

  /// Android / iOS: a Map ID for dark mode (these platforms cannot switch a Map ID's colour scheme). Null keeps [googleMapId].
  static String? googleMapIdDark;

  /// Makes the Google map usable before it is shown, e.g. on the web loads the Maps JavaScript API (with its `maps` and `marker` libraries).
  /// A failure falls back to flutter_map. Null = already available (a script tag in index.html, or a mobile build with the key in its manifest).
  static Future<void> Function()? googleMapsReady;

  /// Default for the location picker's local place history: its Saved and Recent lists, the Save button, and recording each picked place on
  /// the device. False suits apps whose places live on a server (the picker is then just search + map).
  static bool rememberPlaces = true;

  /// The location picker draws a Google map ([googleMapId] is set).
  static bool get usesGoogleMap => googleMapId?.isNotEmpty ?? false;
}

class TMapPin {
  final LatLng coordinates;
  final String? label;
  final Color? labelColor;
  final dynamic icon;
  final Color? iconColor;
  final String? assetPath;
  final Alignment? alignment;
  final Widget? Function(BuildContext)? customBuilder;
  final Widget? Function(BuildContext)? infoWindowBuilder;

  const TMapPin({
    required this.coordinates,
    this.label,
    this.labelColor,
    this.icon,
    this.iconColor,
    this.assetPath,
    this.alignment,
    this.customBuilder,
    this.infoWindowBuilder,
  });
}

class TMapPolyline {
  final List<LatLng> points;
  final Color color;
  final double strokeWidth;

  const TMapPolyline({required this.points, this.color = Colors.blue, this.strokeWidth = 3.0});
}

class TMapPolygon {
  final List<LatLng> points;
  final Color color;
  final Color? borderColor;
  final double borderWidth;

  const TMapPolygon({required this.points, this.color = const Color(0x332196F3), this.borderColor = Colors.blue, this.borderWidth = 1.0});
}

enum MapTileType { google, osm, satellite }

/// Inverts light map tiles for dark mode.
Widget tintForTheme(Widget tileLayer, bool darkMode) {
  if (!darkMode || !TMapConfig.tintTilesInDarkMode) return RepaintBoundary(child: tileLayer);
  return RepaintBoundary(
    child: ColorFiltered(
      colorFilter: const ColorFilter.matrix(<double>[
        -0.2,
        -0.5,
        -0.3,
        0,
        255,
        -0.3,
        -0.5,
        -0.2,
        0,
        255,
        -0.3,
        -0.2,
        -0.5,
        0,
        255,
        0,
        0,
        0,
        1,
        0,
      ]),
      child: tileLayer,
    ),
  );
}

Widget buildTileLayer({
  required MapTileType mapType,
  required bool darkMode,
  String lang = 'en',
  String country = 'Us',
  int keepBuffer = 5,
  String packageName = 'com.te_widgets.app',
}) {
  TileLayer tileLayer;

  switch (mapType) {
    case MapTileType.osm:
      tileLayer = TileLayer(
        urlTemplate: TMapConfig.osmTileUrl,
        subdomains: TMapConfig.osmSubdomains.isEmpty ? const ['a', 'b', 'c'] : TMapConfig.osmSubdomains,
        additionalOptions: {'style': darkMode ? 'dark_all' : 'light_all', 'scale': '@2x'},
        userAgentPackageName: packageName,
        keepBuffer: keepBuffer,
      );
      // a url with {style} already gets dark tiles above; with tinting off the rest stay light
      if (darkMode && TMapConfig.tintTilesInDarkMode) {
        return RepaintBoundary(
          child: ColorFiltered(
            colorFilter: const ColorFilter.matrix(<double>[
              // dart format:off
              -0.6, -0.3, -0.1, 0, 235,
              -0.2, -0.7, -0.1, 0, 235,
              -0.2, -0.3, -0.5, 0, 240,
              0, 0, 0, 1, 0,
            ]),
            child: tileLayer,
          ),
        );
      } else {
        return RepaintBoundary(
          child: ColorFiltered(
            colorFilter: const ColorFilter.matrix(<double>[
              // dart format:off
              1, 0, 0, 0, 0,
              0, 1, 0, 0, 0,
              0, 0, 1, 0, 0,
              0, 0, 0, 1, 0,
            ]),
            child: tileLayer,
          ),
        );
      }

    case MapTileType.google:
      final apiKey = TMapConfig.googleMapApiKey;
      if (apiKey == null || apiKey.isEmpty) {
        return buildTileLayer(mapType: MapTileType.osm, darkMode: darkMode, keepBuffer: keepBuffer, packageName: packageName);
      }
      return TGoogleTileLayer(
        apiKey: apiKey,
        language: lang,
        region: country.toUpperCase(),
        darkMode: darkMode,
        keepBuffer: keepBuffer,
        packageName: packageName,
      );

    case MapTileType.satellite:
      tileLayer = TileLayer(
        urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
        keepBuffer: keepBuffer,
      );
      break;
  }

  return RepaintBoundary(child: tileLayer);
}

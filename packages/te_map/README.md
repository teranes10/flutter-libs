# te_map

A powerful map and location widget library.

## Getting started

To use this package, add `te_map` as a dependency in your `pubspec.yaml` file.

## Google map in the location picker

`TMapPinning` draws its map with flutter_map (OpenStreetMap, or Google tiles via the Map Tiles API). Give it a Google Map ID and it draws a
real Google map in that cloud style instead (google_maps_flutter):

```dart
TMapConfig.googleMapId = 'your-map-id';
TMapConfig.googleMapIdDark = 'your-dark-map-id'; // optional, Android / iOS (the web uses the map id's own dark variant)
TMapConfig.googleMapsReady = loadMapsScript;     // web: resolve once the Maps JavaScript API (maps + marker libraries) is loaded
```

* **Web**: load the Maps JavaScript API yourself, either with a `<script>` tag in `index.html` or in `googleMapsReady`. If
  `googleMapsReady` fails, the picker falls back to flutter_map.
* **Android / iOS**: put the key in `AndroidManifest.xml` / `AppDelegate` as google_maps_flutter documents; `googleMapsReady` can stay null.
* Without `googleMapId` nothing changes: the picker uses flutter_map.

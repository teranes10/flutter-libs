import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' show LatLngBounds;
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:latlong2/latlong.dart';
import 'package:te_widgets/te_widgets.dart';

import 'map.dart';
import 'map_config.dart';

/// A Google map (google_maps_flutter) styled by [TMapConfig.googleMapId], with the same inputs the location picker gives [TMap]: a centre, optional
/// bounds, pins (draggable when [onCoordinatesChanged] is set) and polylines. Tapping the map or dragging a pin reports the point.
///
/// It waits for [TMapConfig.googleMapsReady] (on the web, the Maps JavaScript API must be loaded first); when that fails it shows [TMap]
/// (flutter_map) instead, so the picker always works.
class TGoogleMapView extends StatefulWidget {
  const TGoogleMapView({
    super.key,
    required this.center,
    this.bounds,
    this.boundsPadding = 52,
    this.zoom = 15,
    this.pins = const [],
    this.polylines = const [],
    this.onCoordinatesChanged,
    this.height = 200,
  });

  final LatLng center;
  final LatLngBounds? bounds;
  final double boundsPadding;
  final double zoom;
  final List<TMapPin> pins;
  final List<TMapPolyline> polylines;
  final ValueChanged<LatLng>? onCoordinatesChanged;
  final double height;

  @override
  State<TGoogleMapView> createState() => _TGoogleMapViewState();
}

class _TGoogleMapViewState extends State<TGoogleMapView> {
  /// One load per [TMapConfig.googleMapsReady] hook, shared by every map; a failed load is tried again by the next map.
  static (Object?, Future<void>)? _ready;

  late final Future<void> _loading = _load();

  static Future<void> _load() {
    final hook = TMapConfig.googleMapsReady;
    if (_ready case (final h, final f) when identical(h, hook)) return f;
    final f = (hook?.call() ?? Future<void>.value()).catchError((Object e) {
      _ready = null;
      debugPrint('te_map: Google map unavailable, using flutter_map: $e');
      throw e;
    });
    _ready = (hook, f);
    return f;
  }

  gm.GoogleMapController? _map;

  static gm.LatLng _g(LatLng p) => gm.LatLng(p.latitude, p.longitude);
  static LatLng _l(gm.LatLng p) => LatLng(p.latitude, p.longitude);

  @override
  void didUpdateWidget(TGoogleMapView old) {
    super.didUpdateWidget(old);
    // only a centre or bounds chosen outside the map moves the camera (a tap or drag on the map does not change them)
    final b = widget.bounds;
    if (b != null && (old.bounds == null || old.bounds!.southWest != b.southWest || old.bounds!.northEast != b.northEast)) {
      _map?.animateCamera(gm.CameraUpdate.newLatLngBounds(_bounds(b), widget.boundsPadding));
    } else if (widget.center != old.center) {
      _map?.animateCamera(gm.CameraUpdate.newLatLng(_g(widget.center)));
    }
  }

  @override
  void dispose() {
    _map?.dispose();
    super.dispose();
  }

  static gm.LatLngBounds _bounds(LatLngBounds b) => gm.LatLngBounds(southwest: _g(b.southWest), northeast: _g(b.northEast));

  Set<gm.Marker> _markers() => {
    for (final (i, p) in widget.pins.indexed)
      gm.Marker(
        markerId: gm.MarkerId('pin-$i'),
        position: _g(p.coordinates),
        icon: p.iconColor == null
            ? gm.BitmapDescriptor.defaultMarker
            : gm.BitmapDescriptor.defaultMarkerWithHue(HSVColor.fromColor(p.iconColor!).hue),
        infoWindow: p.label == null ? gm.InfoWindow.noText : gm.InfoWindow(title: p.label),
        draggable: widget.onCoordinatesChanged != null,
        onDragEnd: widget.onCoordinatesChanged == null ? null : (at) => widget.onCoordinatesChanged!(_l(at)),
      ),
  };

  Set<gm.Polyline> _polylines() => {
    for (final (i, l) in widget.polylines.indexed)
      gm.Polyline(
        polylineId: gm.PolylineId('line-$i'),
        points: [for (final p in l.points) _g(p)],
        color: l.color,
        width: l.strokeWidth.round(),
      ),
  };

  @override
  Widget build(BuildContext context) {
    final dark = context.colors.isDarkMode;
    return FutureBuilder<void>(
      future: _loading,
      builder: (context, snap) {
        if (snap.hasError) {
          return TMap(
            initialCoordinates: widget.center,
            bounds: widget.bounds,
            boundsPadding: EdgeInsets.all(widget.boundsPadding),
            zoom: widget.zoom,
            height: widget.height,
            pins: widget.pins,
            polylines: widget.polylines,
            onCoordinatesChanged: widget.onCoordinatesChanged,
          );
        }
        if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        final darkId = TMapConfig.googleMapIdDark;
        return SizedBox(
          height: widget.height,
          child: gm.GoogleMap(
            // the map id and colour scheme are read once: a theme change makes a new map
            key: ValueKey('te-google-map-$dark'),
            mapId: dark && darkId != null && darkId.isNotEmpty ? darkId : TMapConfig.googleMapId,
            // web: the map id's dark variant when it has one, else its light style
            colorScheme: dark ? gm.MapColorScheme.dark : gm.MapColorScheme.light,
            initialCameraPosition: gm.CameraPosition(target: _g(widget.center), zoom: widget.zoom),
            onMapCreated: (c) {
              _map = c;
              if (widget.bounds case final b?) c.moveCamera(gm.CameraUpdate.newLatLngBounds(_bounds(b), widget.boundsPadding));
            },
            onTap: widget.onCoordinatesChanged == null ? null : (at) => widget.onCoordinatesChanged!(_l(at)),
            markers: _markers(),
            polylines: _polylines(),
            mapToolbarEnabled: false,
            streetViewControlEnabled: false,
            myLocationButtonEnabled: false,
            webCameraControlEnabled: false,
          ),
        );
      },
    );
  }
}

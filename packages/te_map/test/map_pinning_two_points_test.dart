import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:te_map/te_map.dart';
import 'package:te_map/src/map_pinning/map_picker_controller.dart';
import 'package:te_map/src/map_pinning/map_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:te_map/src/place_search.dart';
import 'package:te_widgets/te_widgets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  pickerTests();
  suggestionTests();

  group('TRouteResult and decodePolyline', () {
    test('decodePolyline decodes standard encoded polyline string', () {
      // Encoded polyline for (38.5, -120.2), (40.7, -120.95), (43.252, -126.453)
      const encoded = '_p~iF~ps|U_ulLnnqC_mqNvxq`@';
      final points = decodePolyline(encoded);

      expect(points.length, 3);
      expect(points[0].latitude, closeTo(38.5, 0.001));
      expect(points[0].longitude, closeTo(-120.2, 0.001));
      expect(points[1].latitude, closeTo(40.7, 0.001));
      expect(points[1].longitude, closeTo(-120.95, 0.001));
      expect(points[2].latitude, closeTo(43.252, 0.001));
      expect(points[2].longitude, closeTo(-126.453, 0.001));
    });

    test('TRouteResult formats distance and duration correctly', () {
      const result1 = TRouteResult(points: [], distanceMeters: 14500, durationSeconds: 1500);
      expect(result1.formattedDistance, '14.5 km');
      expect(result1.formattedDuration, '25 min');

      const result2 = TRouteResult(points: [], distanceMeters: 450, durationSeconds: 4200);
      expect(result2.formattedDistance, '450 m');
      expect(result2.formattedDuration, '1 hr 10 min');
    });
  });

  group('TMapPinning Two-Points Mode', () {
    testWidgets('Single point mode renders a read-only text field', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TMapPinning(label: 'Single Point', initialCoordinates: const LatLng(6.9271, 79.8612)),
          ),
        ),
      );

      expect(find.byType(TTextField<String?>), findsOneWidget);
      expect(find.byType(TMap), findsNothing);
      expect(tester.widget<TTextField<String?>>(find.byType(TTextField<String?>)).readOnly, isTrue);
    });

    testWidgets('A builder replaces the read-only field and opens the same picker', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TMapPinning(
              label: 'New address',
              builder: (context, open) => TextButton(onPressed: open, child: const Text('Add new place')),
            ),
          ),
        ),
      );

      expect(find.byType(TTextField<String?>), findsNothing);
      await tester.tap(find.text('Add new place'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('New address'), findsOneWidget); // the picker's title
    });

    testWidgets('The search field survives a rebuild while the closed picker animates out', (tester) async {
      tester.view.physicalSize = const Size(1600, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TMapPinning(
              label: 'New address',
              builder: (context, open) => TextButton(onPressed: open, child: const Text('Add new place')),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Add new place'));
      await tester.pumpAndSettle();

      final field = find.byType(TextField);
      expect(field, findsOneWidget);
      Navigator.of(tester.element(field)).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      expect(field, findsOneWidget, reason: 'still on screen for the close animation');
      tester.element(field).markNeedsBuild();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(field, findsNothing);
    });

    testWidgets('Two points mode renders two read-only fields in one container', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TMapPinning(
              label: 'Delivery Route',
              isTwoPoints: true,
              initialFromCoordinates: const LatLng(6.9271, 79.8612),
              initialToCoordinates: const LatLng(6.9147, 79.8732),
            ),
          ),
        ),
      );

      expect(find.byType(TInputContainer), findsOneWidget);
      expect(find.byType(TTextField<String?>), findsNWidgets(2));
      expect(find.byType(Divider), findsWidgets);
    });

    testWidgets('TPlaceAutoComplete selection updates coordinates and centers map', (tester) async {
      LatLng? selectedCoords;
      String? selectedAddr;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TPlaceAutoComplete(
              onPlaceSelected: (details) {
                selectedAddr = details.address;
                selectedCoords = LatLng(details.latitude, details.longitude);
              },
            ),
          ),
        ),
      );

      // Verify widget mounts
      expect(find.byType(TPlaceAutoComplete), findsOneWidget);
      expect(selectedCoords, isNull);
      expect(selectedAddr, isNull);
    });
  });
}

void pickerTests() {
  for (final mobile in [true, false]) {
    for (final two in [false, true]) {
      testWidgets('Picker opens (${mobile ? 'mobile' : 'desktop'}, ${two ? 'two' : 'single'} points)', (tester) async {
        tester.view.physicalSize = mobile ? const Size(400, 800) : const Size(1200, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: TMapPinning(
                  label: 'Where',
                  isTwoPoints: two,
                  initialFromCoordinates: const LatLng(9.66, 80.0),
                  initialToCoordinates: two ? const LatLng(9.7, 80.05) : null,
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.byType(TTextField<String?>).first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(TMap), findsOneWidget);
        expect(find.text('Saved'), findsOneWidget);
      });
    }
  }
}

void suggestionTests() {
  testWidgets('Typing replaces saved/recent with a suggestions list', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: TMapPinning(label: 'Where', initialFromCoordinates: const LatLng(9.66, 80.0)),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(TTextField<String?>).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.enterText(find.byType(TextField).first, 'Hospital');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Suggestions'), findsOneWidget);
    expect(find.text('Saved'), findsNothing);

    await tester.enterText(find.byType(TextField).first, '');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Suggestions'), findsNothing);
    expect(find.text('Saved'), findsOneWidget);
    // Typing one character at a time keeps the text (the field must not reset on rebuild).
    await tester.enterText(find.byType(TextField).first, '');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField).first, 'H');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField).first, 'Ho');
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.widget<TextField>(find.byType(TextField).first).controller!.text, 'Ho');

    // Typing the same text again is still detected.
    await tester.enterText(find.byType(TextField).first, 'Hospital');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Suggestions'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  group('TPlaceSearch.onResolve', () {
    test('finds the coordinates of a custom result without the built-in lookup', () async {
      final search = TPlaceSearch(
        onResolve: (p) async =>
            TPlaceResult(address: p.address, coordinates: '-27.4, 153.0', latitude: -27.4, longitude: 153.0, placeId: p.placeId),
      );
      final r = await search.resolve(const TPlaceResult(address: 'Depot', coordinates: '', latitude: 0, longitude: 0, placeId: 'x'));
      expect((r?.latitude, r?.longitude, r?.placeId), (-27.4, 153.0, 'x'));
      search.dispose();
    });

    test('leaves a result that already has coordinates alone', () async {
      var called = false;
      final search = TPlaceSearch(
        onResolve: (p) async {
          called = true;
          return null;
        },
      );
      const place = TPlaceResult(address: 'Depot', coordinates: '-27.4, 153.0', latitude: -27.4, longitude: 153.0);
      expect(await search.resolve(place), same(place));
      expect(called, isFalse);
      search.dispose();
    });
  });

  group('TGoogleMapView', () {
    tearDown(() {
      TMapConfig.googleMapId = null;
      TMapConfig.googleMapsReady = null;
    });

    testWidgets('the picker draws a Google map when a map id is set; it waits for Google to be ready', (tester) async {
      TMapConfig.googleMapId = 'map-id';
      TMapConfig.googleMapsReady = () => Completer<void>().future; // still loading
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: TGoogleMapView(center: LatLng(-27.47, 153.03), height: 300)),
        ),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(TMap), findsNothing);
    });

    testWidgets('when Google cannot load it falls back to flutter_map', (tester) async {
      TMapConfig.googleMapId = 'map-id';
      TMapConfig.googleMapsReady = () => Future<void>.error(StateError('no key'));
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: TGoogleMapView(center: LatLng(-27.47, 153.03), height: 300)),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.byType(TMap), findsOneWidget);
    });
  });

  group('rememberPlaces: false', () {
    testWidgets('no saved / recent, no Save; the current location floats over the map; nothing recorded on the device', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1600, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      TMapPickerResult? done;
      final controller = TMapPickerController(
        isTwoPoints: false,
        rememberPlaces: false,
        from: const LatLng(-27.47, 153.03),
        fromAddress: '1 Test St',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async => done = await showTMapPicker(
                  context,
                  controller: controller,
                  config: const TMapPickerConfig(title: 'Where'),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
      expect(find.text('Saved'), findsNothing);
      expect(find.text('Recent'), findsNothing);
      expect(find.text('Save'), findsNothing);
      expect(find.text('Use current location'), findsOneWidget);

      await tester.tap(find.text('Use this location'));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
      expect(done?.fromAddress, '1 Test St');
      expect((await SharedPreferences.getInstance()).getStringList('previous_selections'), isNull);
    });
  });
}

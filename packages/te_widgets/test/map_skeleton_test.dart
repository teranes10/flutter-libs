import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:te_widgets/te_widgets.dart';

void main() {
  for (final size in const [Size(760, 520), Size(320, 240), Size(0, 0)]) {
    testWidgets('a map skeleton fills a ${size.width.round()}x${size.height.round()} pane and announces itself', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(MaterialApp(
        theme: TAppTheme.defaultTheme().darkTheme,
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox.fromSize(size: size, child: const TMapSkeleton(semanticLabel: 'Loading the board')),
          ),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 800)); // mid-pulse
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(TMapSkeleton)), size);
      if (!size.isEmpty) expect(find.bySemanticsLabel('Loading the board'), findsOneWidget);
      semantics.dispose();
    });
  }
}

// Renders the salon for each client and fails on any drawing/layout error.
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nancys_hair/models.dart';
import 'package:nancys_hair/screens/salon_screen.dart';

void main() {
  for (final c in Client.all) {
    testWidgets('salon draws ${c.name}', (tester) async {
      tester.view.physicalSize = const Size(1206, 2622);
      tester.view.devicePixelRatio = 3;
      final errors = <String>[];
      final old = FlutterError.onError;
      FlutterError.onError = (d) => errors.add(d.exceptionAsString().split('\n').first + ' <- ' + (d.context?.toString() ?? ''));
      final look = ClientLook(c);
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: SalonScreen(look: look, onBack: () {}))));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      FlutterError.onError = old;
      final stage = tester.getSize(find.byType(StageView));
      expect(stage.width, greaterThan(300), reason: 'stage must fill the screen width');
      expect(stage.height, greaterThan(300));
      expect(errors.toSet().toList(), isEmpty);
      await tester.pumpWidget(const SizedBox());
    });
  }
}

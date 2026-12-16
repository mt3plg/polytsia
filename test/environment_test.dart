import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:polytsia/app/environment.dart';

import 'helpers.dart';

void main() {
  group('середовища dev і prod', () {
    test('flavor з команди запуску вибирає середовище, без flavor — prod', () {
      expect(AppEnvironment.fromFlavor('dev'), AppEnvironment.dev);
      expect(AppEnvironment.fromFlavor('prod'), AppEnvironment.prod);
      expect(AppEnvironment.fromFlavor(null), AppEnvironment.prod);
    });

    test('кожне середовище має свій ios-застосунок firebase у спільному проєкті', () {
      final dev = AppEnvironment.dev.firebaseOptions;
      final prod = AppEnvironment.prod.firebaseOptions;
      expect(dev.iosBundleId, 'ua.lpnu.polytsia.polytsia.dev');
      expect(prod.iosBundleId, 'ua.lpnu.polytsia.polytsia');
      expect(dev.appId, isNot(prod.appId));
      expect(dev.projectId, prod.projectId);
      expect(dev.storageBucket, prod.storageBucket);
    });

    for (final env in AppEnvironment.values) {
      testWidgets('${env.name}: назва застосунку і розділ «Для розробника»', (tester) async {
        await pumpTestApp(tester, signedIn: testUser, environment: env);
        expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).title, env.title);
        await tester.tap(find.text('Профіль').last);
        await tester.pumpAndSettle();
        await tester.drag(find.byType(Scrollable).last, const Offset(0, -2000));
        await tester.pumpAndSettle();
        expect(find.text('Аварійне завершення'), env.developerTools ? findsOneWidget : findsNothing);
      });
    }
  });
}

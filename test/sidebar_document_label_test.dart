import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/main.dart';
import 'package:marker/src/widgets/markdown_extensions.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'document label has visible height beside its more button',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      mobileWindow = {
        TargetPlatform.iOS,
        TargetPlatform.android,
      }.contains(defaultTargetPlatform);
      addTearDown(() => mobileWindow = false);
      await tester.binding.setSurfaceSize(const Size(1000, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [mermaidPreviewEnabledProvider.overrideWithValue(false)],
          child: const MarkerApp(),
        ),
      );
      await tester.pumpAndSettle();
      final label = find.textContaining('Untitled.md');
      expect(label, findsOneWidget);
      final button = find
          .ancestor(of: label, matching: find.byType(CupertinoButton))
          .first;
      final labelRect = tester.getRect(label);
      final buttonRect = tester.getRect(button);
      expect(labelRect.height, greaterThanOrEqualTo(12));
      expect(labelRect.width, greaterThan(30));
      expect(labelRect.top, greaterThanOrEqualTo(buttonRect.top));
      expect(labelRect.bottom, lessThanOrEqualTo(buttonRect.bottom));
      final more = find.byWidgetPredicate(
        (widget) =>
            widget is CupertinoButton &&
            widget.key.toString().contains('document-more-'),
      );
      expect(more, findsOneWidget);
      expect(labelRect.right, lessThanOrEqualTo(tester.getRect(more).left));
      final editor = tester
          .widget<CupertinoTextField>(find.byKey(const Key('editor')))
          .controller!;
      editor.selection = const TextSelection.collapsed(offset: 3);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(editor.selection, const TextSelection.collapsed(offset: 3));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
    variant: TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );
}

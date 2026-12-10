import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/l10n/app_localizations.dart';
import 'package:marker/src/providers/editor_search_state_provider.dart';
import 'package:marker/src/theme/marker_app_theme.dart';
import 'package:marker/src/widgets/editor_search.dart';
import 'package:marker/src/widgets/quick_open_panel.dart';
import 'package:marker/src/widgets/marker_dialog.dart';

Widget app(Widget child, {bool dark = false, double keyboard = 0}) =>
    MaterialApp(
      theme: dark ? MarkerAppTheme().dark() : MarkerAppTheme().light(),
      locale: const Locale('de'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, body) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: const TextScaler.linear(1.3),
          viewInsets: EdgeInsets.only(bottom: keyboard),
        ),
        child: body!,
      ),
      home: Scaffold(body: child),
    );
void main() {
  for (final dark in [false, true]) {
    testWidgets('compact search fits large text (${dark ? 'dark' : 'light'})', (
      tester,
    ) async {
      final editor = TextEditingController(text: 'alpha beta alpha');
      final focus = FocusNode();
      final container = ProviderContainer();
      container
          .read(editorSearchStateProvider.notifier)
          .update(
            (s) => s.copyWith(
              searchVisible: true,
              replaceVisible: true,
              searchQuery: 'alpha',
            ),
          );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: app(
            Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 260,
                child: EditorSearchBar(
                  editor: editor,
                  queryFocus: focus,
                  onNext: () {},
                  onPrevious: () {},
                  onQuery: () {},
                  onReplace: () {},
                  onReplaceAll: () {},
                  onClose: () {},
                ),
              ),
            ),
            dark: dark,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      editor.dispose();
      focus.dispose();
      container.dispose();
    });
    testWidgets(
      'quick open avoids the mobile keyboard (${dark ? 'dark' : 'light'})',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(600, 400));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          ProviderScope(
            child: app(
              Builder(
                builder: (context) => CupertinoButton(
                  child: const Text('Open'),
                  onPressed: () => showMarkerDialog(
                    context: context,
                    builder: (_) => const QuickOpenPanel(
                      documents: [
                        (name: 'Long document name.md', path: null, id: 'a'),
                      ],
                      root: null,
                    ),
                  ),
                ),
              ),
              dark: dark,
              keyboard: 150,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final rect = tester.getRect(find.byKey(const Key('quick-open-query')));
        expect(rect.bottom, lessThanOrEqualTo(250));
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}

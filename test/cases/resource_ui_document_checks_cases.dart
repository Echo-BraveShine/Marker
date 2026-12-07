part of '../resource_ui_test.dart';

void _registerDocumentChecksCases() {
  for (final referenceForm in [false, true]) {
    testWidgets(
      'missing image repair keeps a portable workspace (reference: $referenceForm)',
      (tester) async {
        final root = await launch(tester, workspace: referenceForm);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(MarkerApp)),
          listen: false,
        );
        await tester.enterText(
          find.byKey(const Key('editor')),
          referenceForm
              ? '![lost][ref]\n\n[ref]: missing.png'
              : '![lost](missing.png)',
        );
        final replacement = p.join(root.path, 'replacement.png');
        await tester.runAsync(
          () => File(replacement).writeAsBytes(base64Decode(imageData)),
        );
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          picker,
          (call) async => call.method == 'openFile' ? [replacement] : null,
        );
        await tester.tap(
          find.byKey(
            ValueKey(
              'document-more-${container.read(workspaceProvider).activeId}',
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('context-menu-entry-checkDocument')),
        );
        await ioFrames(
          tester,
          () => find
              .byKey(const ValueKey('document-check-repair-0'))
              .evaluate()
              .isNotEmpty,
        );
        await tester.tap(find.byKey(const ValueKey('document-check-repair-0')));
        await ioFrames(
          tester,
          () => find
              .byKey(const Key('workspace-review-panel'))
              .evaluate()
              .isNotEmpty,
        );
        await tester.tap(
          find
              .descendant(
                of: find.byKey(const Key('workspace-review-panel')),
                matching: find.byType(CupertinoButton),
              )
              .last,
        );
        await ioFrames(tester, () => find.text('未发现问题').evaluate().isNotEmpty);
        expect(
          container.read(workspaceProvider.notifier).active!.path,
          referenceForm
              ? p.join(root.path, '文档.md')
              : p.join(root.path, '文档', '文档.md'),
        );
        expect(editor(tester).controller!.text, contains('assets/'));
        expect(await tester.runAsync(() => File(replacement).exists()), isTrue);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets(
    'document check opens from More, locates source and repairs images',
    (tester) async {
      final root = await launch(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(MarkerApp)),
        listen: false,
      );
      Future<void> openCheck() async {
        final id = container.read(workspaceProvider).activeId!;
        await tester.tap(find.byKey(ValueKey('document-more-$id')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('context-menu-entry-checkDocument')),
        );
        await ioFrames(
          tester,
          () => find
              .byKey(const ValueKey('document-check-issue-0'))
              .evaluate()
              .isNotEmpty,
        );
      }

      await tester.enterText(
        find.byKey(const Key('editor')),
        '# Note\n\n[text][absent]',
      );
      await openCheck();
      await tester.tap(find.byKey(const ValueKey('document-check-issue-0')));
      await tester.pumpAndSettle();
      final selection = editor(tester).controller!.selection;
      expect(
        selection.textInside(editor(tester).controller!.text),
        '[text][absent]',
      );
      await tester.enterText(
        find.byKey(const Key('editor')),
        '![lost](missing.png)',
      );
      final replacement = p.join(root.path, 'replacement.png');
      await tester.runAsync(
        () => File(replacement).writeAsBytes(base64Decode(imageData)),
      );
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        picker,
        (call) async => call.method == 'openFile' ? [replacement] : null,
      );
      await openCheck();
      await tester.tap(find.byKey(const ValueKey('document-check-repair-0')));
      await ioFrames(tester, () => find.text('未发现问题').evaluate().isNotEmpty);
      expect(editor(tester).controller!.text, contains('assets/'));
      expect(await tester.runAsync(() => File(replacement).exists()), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('document-check-panel')), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
    variant: TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
    }),
  );
}

import 'dart:async';
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/main.dart';
import 'package:marker/src/providers/sidebar_provider.dart';
import 'package:marker/src/folders/folder_provider.dart';
import 'package:marker/src/folders/folder_sidebar.dart';
import 'package:marker/src/outline/document_outline.dart';
import 'package:marker/src/outline/outline_sidebar.dart';
import 'package:marker/src/resources/resource_provider.dart';
import 'package:marker/src/resources/resource_sidebar.dart';
import 'package:marker/src/resources/resource_service.dart';
import 'package:marker/src/widgets/markdown_extensions.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'legacy panel controls share one selection and preserve resource operations',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final resource = container.read(resourceUiProvider.notifier);
      final done = Completer<void>();
      final task = resource.run('working', (_, _) => done.future);
      expect(container.read(resourceUiProvider).busy, isTrue);
      container.read(outlineVisibleProvider.notifier).set(true);
      expect(container.read(sidebarSectionProvider), SidebarSection.outline);
      expect(container.read(resourceUiProvider).showResources, isFalse);
      resource.toggle();
      expect(container.read(sidebarSectionProvider), SidebarSection.resources);
      expect(container.read(outlineVisibleProvider), isFalse);
      expect(container.read(resourceUiProvider).busy, isTrue);
      container.read(outlineVisibleProvider.notifier).set(false);
      expect(container.read(sidebarSectionProvider), SidebarSection.resources);
      container
          .read(sidebarSectionProvider.notifier)
          .select(SidebarSection.files);
      expect(container.read(resourceUiProvider).showResources, isFalse);
      expect(container.read(resourceUiProvider).busy, isTrue);
      done.complete();
      await task;
      expect(container.read(resourceUiProvider).busy, isFalse);
    },
  );

  for (final withFolder in [false, true]) {
    testWidgets(
      'sidebar switches directly between all panels (workspace: $withFolder)',
      (tester) async {
        Directory? root;
        if (withFolder) {
          root = await tester.runAsync(
            () => Directory.systemTemp.createTemp('marker-sidebar-switch-'),
          );
          addTearDown(() => root!.delete(recursive: true));
        }
        SharedPreferences.setMockInitialValues({
          if (root != null) 'folderWorkspaceRoot': root.path,
        });
        mobileWindow = {
          TargetPlatform.iOS,
          TargetPlatform.android,
        }.contains(defaultTargetPlatform);
        addTearDown(() => mobileWindow = false);
        await tester.binding.setSurfaceSize(const Size(844, 390));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final container = ProviderContainer(
          overrides: [
            mermaidPreviewEnabledProvider.overrideWithValue(false),
            resourceInventoryProvider.overrideWith(
              (ref, input) async => const ResourceInventory([], []),
            ),
            folderEntriesProvider.overrideWith(
              (ref, path) async => Directory(path).listSync(),
            ),
          ],
        );
        addTearDown(container.dispose);
        await tester.runAsync(() => container.read(folderRootProvider.future));
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MarkerApp(),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('editor')),
          '# Heading\n\nBody',
        );
        await tester.pumpAndSettle();
        Future<void> select(SidebarSection section) async {
          final finder = find.byKey(
            ValueKey('sidebar-section-${section.name}'),
          );
          await tester.tap(finder);
          await tester.pumpAndSettle();
          expect(container.read(sidebarSectionProvider), section);
          expect(
            container.read(outlineVisibleProvider),
            section == SidebarSection.outline,
          );
          expect(
            container.read(resourceUiProvider).showResources,
            section == SidebarSection.resources,
          );
          expect(
            find.byType(OutlineSidebar),
            section == SidebarSection.outline ? findsOneWidget : findsNothing,
          );
          expect(
            find.byType(ResourceSidebar),
            section == SidebarSection.resources ? findsOneWidget : findsNothing,
          );
          expect(
            find.byKey(const Key('sidebar-files-panel')),
            section == SidebarSection.files ? findsOneWidget : findsNothing,
          );
          expect(tester.takeException(), isNull);
        }

        for (final section in [
          SidebarSection.resources,
          SidebarSection.files,
          SidebarSection.outline,
          SidebarSection.files,
          SidebarSection.resources,
          SidebarSection.outline,
          SidebarSection.resources,
          SidebarSection.files,
        ]) {
          await select(section);
          await select(section); // Repeated clicks must not change the panel.
        }
        if (withFolder) {
          expect(find.byType(FolderSidebar), findsOneWidget);
          await tester.tap(find.byKey(const Key('sidebar-open-documents-tab')));
          await tester.pumpAndSettle();
          expect(find.byType(FolderSidebar), findsNothing);
          await select(SidebarSection.outline);
          await select(SidebarSection.files);
          expect(find.byType(FolderSidebar), findsNothing);
          expect(find.byKey(const Key('sidebar-workspace-tab')), findsNothing);
          container.read(folderTreeVisibleProvider.notifier).show();
          await tester.pumpAndSettle();
          expect(find.byType(FolderSidebar), findsOneWidget);
        }
        await select(SidebarSection.outline);
        await tester.tap(find.byKey(const Key('sidebar-files-toggle')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('sidebar-files-toggle')));
        await tester.pumpAndSettle();
        expect(find.byType(OutlineSidebar), findsOneWidget);
        expect(
          tester
              .widget<CupertinoTextField>(find.byKey(const Key('editor')))
              .controller!
              .text,
          '# Heading\n\nBody',
        );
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
}

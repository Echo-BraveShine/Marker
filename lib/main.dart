import 'src/widgets/marker_text_context_menu.dart';
import 'src/widgets/editor_undo_controller.dart';
import 'src/documents/document_lifecycle.dart';
import 'src/providers/preview_render_provider.dart';
import 'src/widgets/stable_preview_image.dart';
import 'src/checks/document_check.dart';
import 'src/folders/folder_links.dart' show folderLocalTarget;
import 'src/checks/check_panel.dart';
import 'src/outline/heading_anchors.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'src/folders/document_workspace.dart';
import 'src/folders/workspace_plan.dart';
import 'src/folders/workspace_review_panel.dart';
import 'src/folders/new_document_service.dart';
import 'src/folders/new_document_panel.dart';
import 'src/widgets/linux_window_frame.dart';
import 'src/widgets/marker_context_menu.dart';
import 'src/providers/sidebar_provider.dart';
import 'src/folders/folder_preferences.dart';
import 'src/folders/folder_transaction.dart';
import 'src/folders/folder_destination_panel.dart';
import 'src/folders/folder_operations.dart';
import 'src/folders/folder_provider.dart';
import 'src/widgets/settings_option_row.dart';
import 'src/mobile/mobile_workbench_surface.dart';
import 'dart:convert' show utf8, jsonEncode, jsonDecode;
import 'package:desktop_drop/desktop_drop.dart';
import 'src/widgets/resource_network_image.dart';
import 'package:pasteboard/pasteboard.dart';
import 'package:path/path.dart' as p;
import 'src/resources/resource_service.dart';
import 'src/resources/resource_references.dart';
import 'src/resources/resource_provider.dart';
import 'src/resources/resource_sidebar.dart';
import 'src/widgets/shortcut_settings.dart';
import 'src/widgets/settings_scroll_frame.dart';
import 'src/widgets/language_settings_panel.dart';
import 'package:share_plus/share_plus.dart';
import 'src/export/document_exporter.dart';
import 'src/export/document_export_workflow.dart';
import 'src/documents/document_save_service.dart';
import 'src/export/export_share.dart';
import 'src/export/export_options_panel.dart';
import 'package:flutter/rendering.dart' show RenderEditable;
import 'src/widgets/about_settings.dart';
import 'src/widgets/desktop_icon_sync.dart';
import 'src/widgets/marker_logo.dart';
import 'src/widgets/mermaid_preload.dart';
import 'src/widgets/highlight_style_picker.dart';
import 'src/theme/highlight_style.dart';
import 'src/widgets/markdown_highlighter.dart';
import 'src/theme/marker_style.dart';
import 'src/theme/marker_fonts.dart';
import 'package:flutter/cupertino.dart';
import 'src/widgets/desktop_startup.dart';
import 'src/providers/external_files.dart';
import 'src/widgets/editor_search.dart';
import 'src/widgets/app_shortcuts.dart';
import 'src/widgets/markdown_syntax_panel.dart';
import 'src/widgets/markdown_templates.dart';
import 'src/widgets/marker_dialog.dart';
import 'src/widgets/text_color_picker.dart';
import 'src/providers/workspace_provider.dart';
import 'src/providers/sample_document_store.dart';
import 'src/widgets/linked_scroll.dart';
import 'src/widgets/markdown_scroll_anchors.dart';
import 'src/widgets/markdown_scroll_map.dart';
import 'src/widgets/marker_document_panes.dart';
import 'src/widgets/markdown_commands.dart';
import 'src/widgets/markdown_indentation.dart';
import 'src/mobile/mobile_open_files.dart';
import 'src/widgets/markdown_editing_controller.dart';
import 'dart:io';
import 'package:url_launcher/url_launcher.dart';
import 'src/widgets/markdown_extensions.dart';
import 'package:markdown/markdown.dart' as md;
import 'src/widgets/line_number_gutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:window_manager/window_manager.dart';
import 'src/providers/draft_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:file_selector/file_selector.dart';
import 'src/mobile/mobile_document_store.dart';
import 'src/mobile/mobile_path_restore.dart';
import 'src/mobile/mobile_cutout_area.dart';
import 'package:image_picker/image_picker.dart' show ImagePicker, ImageSource;
import 'src/mobile/landscape_desktop_viewport.dart';
import 'package:file_picker/file_picker.dart' show FilePicker;
import 'package:path_provider/path_provider.dart';
import 'src/theme/marker_app_theme.dart';
import 'src/theme/marker_colors.dart';
import 'src/providers/theme_provider.dart';
import 'src/providers/editor_provider.dart';
import 'src/providers/editor_layout_provider.dart';
import 'src/providers/editor_search_state_provider.dart';
import 'src/providers/settings_navigation_provider.dart';
import 'src/providers/workbench_editor_provider.dart';
import 'src/widgets/workbench_status_bar.dart';
import 'src/widgets/workbench_toolbar.dart';
import 'src/widgets/workbench_sidebar.dart';
import 'src/widgets/sidebar_files_panel.dart';
import 'src/widgets/sidebar_document_panels.dart';
import 'src/providers/sidebar_layout_provider.dart';
import 'src/providers/document_session_provider.dart';
import 'src/providers/editor_search_provider.dart';
import 'src/folders/quick_open_provider.dart';
import 'src/widgets/quick_open_panel.dart';
import 'src/widgets/markdown_typing_formatter.dart';
import 'src/providers/autosave_provider.dart';
import 'src/providers/workflow_preferences.dart';
import 'src/resources/image_presentation.dart';
import 'src/resources/image_optimizer.dart';
import 'src/resources/image_settings_panel.dart';
import 'src/outline/document_outline.dart';
import 'src/l10n/app_localizations.dart';
import 'src/widgets/marker_markdown_style.dart';

part 'src/resources/resource_actions.dart';
part 'src/resources/resource_management_actions.dart';
part 'src/resources/resource_relocate_actions.dart';
part 'src/resources/resource_import_actions.dart';
part 'src/resources/resource_import_batch.dart';
part 'src/resources/resource_image_actions.dart';
part 'src/home/home_sidebar.dart';
part 'src/home/home_sidebar_navigation.dart';
part 'src/home/home_folders.dart';
part 'src/home/home_folder_images.dart';
part 'src/home/home_folder_transactions.dart';
part 'src/home/home_preview.dart';
part 'src/home/home_state.dart';
part 'src/home/home_editing.dart';
part 'src/home/home_document_sessions.dart';
part 'src/home/home_restore.dart';
part 'src/home/home_document_actions.dart';
part 'src/home/home_document_checks.dart';
part 'src/home/home_file_actions.dart';
part 'src/home/home_save.dart';
part 'src/home/home_export.dart';
part 'src/home/home_new_document.dart';
part 'src/home/home_workspace_creation.dart';
part 'src/home/home_external_files.dart';
part 'src/home/home_disk_sync.dart';
part 'src/home/home_autosave.dart';
part 'src/home/home_outline.dart';
part 'src/home/home_writing.dart';
part 'src/resources/resource_image_settings.dart';
part 'src/home/home_conflict.dart';
part 'src/home/home_editor_actions.dart';
part 'src/home/home_settings.dart';
part 'src/home/home_view.dart';
part 'src/home/home_mobile_actions.dart';

bool desktopWindow = false;
bool mobileWindow = false;

Future<void> main(List<String> arguments) async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer(
    overrides: [
      initialFilesProvider.overrideWithValue(markdownOpenPaths(arguments)),
      sampleDocumentStoreProvider.overrideWithValue(SampleDocumentStore()),
    ],
  );
  try {
    await container.read(themeProvider.notifier).init();
  } catch (error) {
    debugPrint('Theme initialization failed: $error');
  }
  desktopWindow =
      !kIsWeb &&
      [
        TargetPlatform.macOS,
        TargetPlatform.windows,
        TargetPlatform.linux,
      ].contains(defaultTargetPlatform);

  mobileWindow =
      !kIsWeb &&
      [
        TargetPlatform.android,
        TargetPlatform.iOS,
      ].contains(defaultTargetPlatform);
  if (mobileWindow) {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    if (defaultTargetPlatform == TargetPlatform.android) {
      // Native insets APIs also support immersive mode on recent target SDKs.
      await const MethodChannel(
        'marker/display',
      ).invokeMethod<void>('enableImmersive');
    }
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }
  if (desktopWindow) {
    await windowManager.ensureInitialized();
    final mode = container.read(themeProvider).mode;
    final dark =
        mode == ThemeMode.dark ||
        (mode == ThemeMode.system &&
            binding.platformDispatcher.platformBrightness == Brightness.dark);
    await windowManager.waitUntilReadyToShow(
      WindowOptions(
        title: 'Marker',
        size: const Size(1200, 800),
        minimumSize: const Size(900, 600),
        center: true,
        backgroundColor: defaultTargetPlatform == TargetPlatform.linux
            ? Colors.transparent
            : dark
            ? MarkerColors.dark.bgWindow
            : MarkerColors.light.bgWindow,
        titleBarStyle: defaultTargetPlatform == TargetPlatform.macOS
            ? TitleBarStyle.hidden
            : TitleBarStyle.normal,
      ),
    );
    await windowManager.setPreventClose(true);
    await container.read(desktopIconProvider).setDark(dark);
  }
  runApp(
    UncontrolledProviderScope(container: container, child: const MarkerApp()),
  );
  if (desktopWindow) {
    await revealDesktopWindow(
      firstFrame: binding.endOfFrame,
      show: windowManager.show,
      focus: windowManager.focus,
    );
  }
}

class MarkerApp extends ConsumerWidget {
  const MarkerApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = ref.watch(
      themeProvider.select(
        (s) => (
          mode: s.mode,
          followSystemLanguage: s.followSystemLanguage,
          locale: s.locale,
        ),
      ),
    );

    return MaterialApp(
      title: 'Marker',
      debugShowCheckedModeBanner: false,
      theme: MarkerAppTheme().light(),
      darkTheme: MarkerAppTheme().dark(),
      themeMode: vm.mode,
      locale: vm.followSystemLanguage ? null : vm.locale,
      localeListResolutionCallback: (locales, _) =>
          AppLocalizations.resolveLocales(locales),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => CupertinoTheme(
        // 确保 Cupertino 组件在所有平台上使用正确的字体，尤其是中文
        data: CupertinoThemeData(
          brightness: Theme.of(context).brightness,
          primaryColor: Theme.of(context).extension<MarkerColors>()!.textAccent,
          textTheme: MarkerFonts.cupertino,
        ),
        child: DesktopIconSync(
          enabled: desktopWindow,
          child: mobileWindow
              ? LandscapeDesktopViewport(
                  child: child ?? const SizedBox.shrink(),
                )
              : LinuxWindowFrame(
                  enabled:
                      desktopWindow &&
                      defaultTargetPlatform == TargetPlatform.linux,
                  child: child ?? const SizedBox.shrink(),
                ),
        ),
      ),

      home: const MarkerHome(),
    );
  }
}

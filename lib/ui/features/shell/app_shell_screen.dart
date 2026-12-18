import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:pdf_creator/ui/core/app_theme.dart';
import 'package:pdf_creator/ui/core/widgets/page_controls_sheet.dart';
import 'package:pdf_creator/ui/features/home/home_screen.dart';
import 'package:pdf_creator/ui/features/library/library_screen.dart';
import 'package:pdf_creator/ui/features/studio/document_studio_screen.dart';
import 'package:pdf_creator/ui/features/templates/templates_screen.dart';
import 'package:pdf_creator/ui/features/tools/pdf_tools_screen.dart';
import 'package:pdf_creator/ui/view_models/app_settings_view_model.dart';
import 'package:pdf_creator/ui/view_models/studio_view_model.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class AppShellScreen extends StatefulWidget {
  const AppShellScreen({super.key});

  @override
  State<AppShellScreen> createState() => _AppShellScreenState();
}

class _AppShellScreenState extends State<AppShellScreen> {
  int _selectedIndex = 0;

  IconData _themeIcon(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.system => Icons.brightness_auto_rounded,
      ThemeMode.light => Icons.light_mode_rounded,
      ThemeMode.dark => Icons.dark_mode_rounded,
    };
  }

  Future<void> _openPlayStore() async {
    final uri = Uri.parse(AppConstants.playStoreUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _checkPlayStoreUpdate() async {
    if (!Platform.isAndroid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('In-app Play Store updates apply to Android devices.'),
        ),
      );
      return;
    }
    try {
      final info = await InAppUpdate.checkForUpdate();
      if (!mounted) return;
      if (info.updateAvailability == UpdateAvailability.updateAvailable) {
        await InAppUpdate.performImmediateUpdate();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You are on the latest version!')),
        );
      }
    } on PlatformException catch (e) {
      if (!mounted) return;
      final details = '${e.code} ${e.message ?? ''}';
      final isNotOwned =
          details.contains('ERROR_APP_NOT_OWNED') || details.contains('-10');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isNotOwned
                ? 'In-app updates only work for apps installed from Google Play.'
                : 'Unable to check for updates right now.',
          ),
          action: SnackBarAction(
            label: 'Play Store',
            onPressed: _openPlayStore,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Unable to check for updates right now.'),
          action: SnackBarAction(
            label: 'Play Store',
            onPressed: _openPlayStore,
          ),
        ),
      );
    }
  }

  void _showSettingsSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        return Consumer<AppSettingsViewModel>(
          builder: (ctx, settingsVm, _) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'App Settings & Preferences',
                      style: TextStyle(
                        fontFamily: 'Arvo',
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          icon: Icon(Icons.brightness_auto_rounded),
                          label: Text('System'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          icon: Icon(Icons.light_mode_rounded),
                          label: Text('Light'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          icon: Icon(Icons.dark_mode_rounded),
                          label: Text('Dark'),
                        ),
                      ],
                      selected: {settingsVm.themeMode},
                      onSelectionChanged: (s) {
                        settingsVm.setThemeMode(s.first);
                      },
                    ),
                    const SizedBox(height: 14),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      secondary: Icon(
                        Icons.ac_unit_rounded,
                        color:
                            settingsVm.xmasSnowEnabled
                                ? Theme.of(ctx).colorScheme.primary
                                : null,
                      ),
                      title: const Text('Xmas Snow Falling Theme'),
                      subtitle: const Text(
                        'Festive holiday palette with falling snow',
                      ),
                      value: settingsVm.xmasSnowEnabled,
                      onChanged: settingsVm.setXmasSnowEnabled,
                    ),
                    const SizedBox(height: 8),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.tune_rounded),
                      title: const Text('Default Page & Export Preset'),
                      subtitle: Text(settingsVm.defaultPageConfig.summaryLabel),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () async {
                        Navigator.of(ctx).pop();
                        final updated = await showPageControlsSheet(
                          context,
                          initialConfig: settingsVm.defaultPageConfig,
                        );
                        if (updated != null) {
                          await settingsVm.updateDefaultPageConfig(updated);
                        }
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.share_outlined),
                      title: const Text('Share PDF Studio App'),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        SharePlus.instance.share(
                          ShareParams(text: AppConstants.playStoreUrl),
                        );
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.feedback_outlined),
                      title: const Text('Send Feedback'),
                      subtitle: const Text('Send suggestions or bug reports'),
                      onTap: () async {
                        Navigator.of(ctx).pop();
                        final uri = Uri.parse(AppConstants.feedbackMailUrl);
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(uri);
                        }
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.system_update_outlined),
                      title: const Text('Check for Updates'),
                      subtitle: Text('Version v${settingsVm.appVersion}'),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _checkPlayStoreUpdate();
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final settingsVm = context.watch<AppSettingsViewModel>();
    final isWide = MediaQuery.of(context).size.width >= 720;

    final pages = [
      HomeScreen(
        onNavigateToTab: (idx) => setState(() => _selectedIndex = idx),
      ),
      const TemplatesScreen(),
      const PdfToolsScreen(),
      const LibraryScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: const Color(0xFFDC2626).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.picture_as_pdf_rounded,
                color: Color(0xFFDC2626),
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Text(AppConstants.appName),
          ],
        ),
        actions: [
          IconButton(
            tooltip:
                settingsVm.xmasSnowEnabled
                    ? 'Disable Xmas Snow Theme'
                    : 'Enable Xmas Snow Theme',
            onPressed: settingsVm.toggleXmasSnow,
            icon: Icon(
              Icons.ac_unit_rounded,
              color:
                  settingsVm.xmasSnowEnabled
                      ? Theme.of(context).colorScheme.primary
                      : null,
            ),
          ),
          IconButton(
            tooltip: 'Switch theme (${settingsVm.themeMode.name})',
            onPressed: settingsVm.cycleThemeMode,
            icon: Icon(_themeIcon(settingsVm.themeMode)),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: _showSettingsSheet,
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Row(
        children: [
          if (isWide)
            NavigationRail(
              selectedIndex: _selectedIndex,
              onDestinationSelected:
                  (idx) => setState(() => _selectedIndex = idx),
              labelType: NavigationRailLabelType.all,
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: Text('Create'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.dashboard_customize_outlined),
                  selectedIcon: Icon(Icons.dashboard_customize_rounded),
                  label: Text('Templates'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.handyman_outlined),
                  selectedIcon: Icon(Icons.handyman_rounded),
                  label: Text('PDF Tools'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.folder_copy_outlined),
                  selectedIcon: Icon(Icons.folder_copy_rounded),
                  label: Text('Library'),
                ),
              ],
            ),
          Expanded(child: IndexedStack(index: _selectedIndex, children: pages)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.read<StudioViewModel>().resetToStarterDocument(
            baseConfig: settingsVm.defaultPageConfig,
          );
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const DocumentStudioScreen(),
            ),
          );
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('New PDF'),
      ),
      bottomNavigationBar:
          isWide
              ? null
              : NavigationBar(
                selectedIndex: _selectedIndex,
                onDestinationSelected:
                    (idx) => setState(() => _selectedIndex = idx),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home_rounded),
                    label: 'Create',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.dashboard_customize_outlined),
                    selectedIcon: Icon(Icons.dashboard_customize_rounded),
                    label: 'Templates',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.handyman_outlined),
                    selectedIcon: Icon(Icons.handyman_rounded),
                    label: 'PDF Tools',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.folder_copy_outlined),
                    selectedIcon: Icon(Icons.folder_copy_rounded),
                    label: 'Library',
                  ),
                ],
              ),
    );
  }
}

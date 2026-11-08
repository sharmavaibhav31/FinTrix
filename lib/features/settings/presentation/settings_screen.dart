import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/settings/settings_store.dart';
import '../../../core/state/fintrix_state.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/design_gallery_screen.dart';
import '../../../core/widgets/fintrix_components.dart';
import '../../capture/presentation/capture_inbox_screen.dart';

/// Settings screen (FR-SEC-02, FR-SEC-05, FR-SEC-06, FR-SEC-08).
class SettingsScreen extends StatelessWidget {
  final SettingsStore settingsStore;
  final FintrixState? state;

  const SettingsScreen({
    super.key,
    required this.settingsStore,
    this.state,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: settingsStore,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text(AppStrings.settings),
            backgroundColor: tokens.background,
            foregroundColor: tokens.text,
            elevation: 0,
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Text(
                AppStrings.appearanceSection,
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              FintrixCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.themeLabel,
                      style: textTheme.bodyLarge,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<AppThemePreference>(
                        segments: const [
                          ButtonSegment<AppThemePreference>(
                            value: AppThemePreference.system,
                            label: Text(AppStrings.themeSystem),
                          ),
                          ButtonSegment<AppThemePreference>(
                            value: AppThemePreference.light,
                            label: Text(AppStrings.themeLight),
                          ),
                          ButtonSegment<AppThemePreference>(
                            value: AppThemePreference.dark,
                            label: Text(AppStrings.themeDark),
                          ),
                        ],
                        selected: {settingsStore.themePreference},
                        onSelectionChanged: (selection) {
                          if (selection.isNotEmpty) {
                            settingsStore.setThemePreference(selection.first);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                AppStrings.privacySection,
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              FintrixCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text(AppStrings.hideAmounts),
                      subtitle: const Text(AppStrings.hideAmountsSubtitle),
                      value: settingsStore.hideAmounts,
                      onChanged: settingsStore.setHideAmounts,
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: const Text('Keep raw captured text'),
                      subtitle: const Text(
                        'Off by default. OTPs and rejected messages are never stored.',
                      ),
                      value: settingsStore.keepRawCaptureText,
                      onChanged: settingsStore.setKeepRawCaptureText,
                    ),
                  ],
                ),
              ),
              if (state != null) ...[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  AppStrings.captureInbox,
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                FintrixCard(
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    leading: const Icon(Icons.inbox_outlined),
                    title: const Text(AppStrings.pasteMessage),
                    subtitle: Text(
                      '${state!.pendingCaptureEvents.length} item(s) waiting for review',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => CaptureInboxScreen(state: state!),
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              Text(
                AppStrings.budgetCycleSection,
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              FintrixCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  title: const Text(AppStrings.cycleStartDay),
                  subtitle: const Text(AppStrings.cycleStartDaySubtitle),
                  trailing: DropdownButton<int>(
                    value: settingsStore.cycleStartDay,
                    underline: const SizedBox.shrink(),
                    items: List.generate(
                      31,
                      (index) => DropdownMenuItem<int>(
                        value: index + 1,
                        child: Text('${AppStrings.dayPrefix} ${index + 1}'),
                      ),
                    ),
                    onChanged: (day) {
                      if (day != null) {
                        settingsStore.setCycleStartDay(day);
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                AppStrings.aboutSection,
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              FintrixCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppStrings.appVersionLabel,
                          style: textTheme.bodyLarge,
                        ),
                        Text(
                          AppStrings.appVersionValue,
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      AppStrings.noNetworkCallsLine,
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              if (kDebugMode) ...[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  AppStrings.developerSection,
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                FintrixCard(
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    leading: const Icon(Icons.palette_outlined),
                    title: const Text(AppStrings.designGallery),
                    subtitle: const Text(AppStrings.designGallerySubtitle),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const DesignGalleryScreen(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

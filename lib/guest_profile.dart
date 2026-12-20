import 'package:material_ui/material_ui.dart';

import 'design_system/lumora_components.dart';
import 'design_system/lumora_theme.dart';
import 'l10n/generated/app_localizations.dart';
import 'onboarding/entry_screens.dart';
import 'onboarding/onboarding_screen.dart';

class GuestProfile extends StatelessWidget {
  const GuestProfile({
    super.key,
    required this.themeMode,
    required this.saving,
    required this.saveFailed,
    required this.sessionOnly,
    required this.onThemeChanged,
    required this.onLanguageChanged,
  });

  final ThemeMode themeMode;
  final bool saving;
  final bool saveFailed;
  final bool sessionOnly;
  final ValueChanged<ThemeMode> onThemeChanged;
  final ValueChanged<String> onLanguageChanged;

  void _replay(BuildContext context) {
    final navigator = Navigator.of(context);
    final duration = LumoraMotion.resolve(context, LumoraMotion.normal);
    navigator.push<void>(
      PageRouteBuilder(
        transitionDuration: duration,
        reverseTransitionDuration: duration,
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
        pageBuilder: (_, _, _) => OnboardingScreen(
          replaying: true,
          onFinish: navigator.pop,
          onBack: navigator.pop,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final headingStyle = theme.textTheme.titleLarge;
    final supportingStyle = theme.textTheme.bodyMedium?.copyWith(
      color: tokens.secondaryText,
    );
    final preferences = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.appearance, style: headingStyle),
        ),
        const SizedBox(height: LumoraSpacing.xs),
        RadioGroup<ThemeMode>(
          groupValue: themeMode,
          onChanged: (value) {
            if (!saving && value != null && value != themeMode) {
              onThemeChanged(value);
            }
          },
          child: Column(
            children: [
              for (final (value, label) in [
                (ThemeMode.system, l10n.matchDevice),
                (ThemeMode.light, l10n.lightMode),
                (ThemeMode.dark, l10n.darkMode),
              ])
                RadioListTile<ThemeMode>(
                  value: value,
                  enabled: !saving,
                  activeColor: tokens.activeIcon,
                  title: Text(label),
                  contentPadding: EdgeInsets.zero,
                ),
            ],
          ),
        ),
        const SizedBox(height: LumoraSpacing.xl),
        Semantics(
          header: true,
          child: Text(l10n.languageSetting, style: headingStyle),
        ),
        const SizedBox(height: LumoraSpacing.md),
        LanguageChoices(
          selected: Localizations.localeOf(context).languageCode,
          enabled: !saving,
          onChanged: onLanguageChanged,
        ),
      ],
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.privacySection, style: headingStyle),
        ),
        const SizedBox(height: LumoraSpacing.xs),
        Text(l10n.profilePrivacy, style: supportingStyle),
        const SizedBox(height: LumoraSpacing.sm),
        Text(l10n.permissionBody, style: supportingStyle),
        const SizedBox(height: LumoraSpacing.xl),
        LumoraButton(
          label: l10n.replayOnboarding,
          icon: Icons.play_arrow_outlined,
          outlined: true,
          onPressed: saving ? null : () => _replay(context),
        ),
        const SizedBox(height: LumoraSpacing.xl),
        Semantics(
          header: true,
          child: Text(l10n.applicationInfo, style: headingStyle),
        ),
        const SizedBox(height: LumoraSpacing.xs),
        Text(l10n.applicationDescription, style: supportingStyle),
        const SizedBox(height: LumoraSpacing.md),
        LumoraButton(
          label: l10n.openSourceLicenses,
          outlined: true,
          onPressed: () =>
              showLicensePage(context: context, applicationName: l10n.appName),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.settingsNav, style: theme.textTheme.headlineLarge),
        ),
        const SizedBox(height: LumoraSpacing.xl),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: LumoraSpacing.xl,
              backgroundColor: theme.colorScheme.primaryContainer,
              foregroundColor: theme.colorScheme.onPrimaryContainer,
              child: const Icon(Icons.person_outline),
            ),
            const SizedBox(width: LumoraSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(l10n.guestProfile, style: headingStyle),
                  ),
                  const SizedBox(height: LumoraSpacing.xxs),
                  Text(l10n.guestProfileInfo, style: supportingStyle),
                ],
              ),
            ),
          ],
        ),
        if (saveFailed || sessionOnly) ...[
          const SizedBox(height: LumoraSpacing.md),
          if (saveFailed) const PreferenceSaveError(),
          if (sessionOnly) Text(l10n.recoverySession, style: supportingStyle),
        ],
        const SizedBox(height: LumoraSpacing.xl),
        const Divider(height: 1),
        const SizedBox(height: LumoraSpacing.xl),
        LayoutBuilder(
          builder: (context, size) =>
              size.maxWidth >= 640 &&
                  MediaQuery.textScalerOf(context).scale(16) <= 24
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: preferences),
                    const SizedBox(width: LumoraSpacing.xxl),
                    Expanded(child: details),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    preferences,
                    const SizedBox(height: LumoraSpacing.xxl),
                    details,
                  ],
                ),
        ),
      ],
    );
  }
}

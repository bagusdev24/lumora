import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_components.dart';
import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';

class EntryLayout extends StatelessWidget {
  const EntryLayout({super.key, required this.child, this.maxWidth = 560});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        LumoraSpacing.md,
        LumoraSpacing.xl,
        LumoraSpacing.md,
        LumoraSpacing.xxl,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    ),
  );
}

class StartupLoadingScreen extends StatelessWidget {
  const StartupLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final label = AppLocalizations.of(context)!.loadingPreferences;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: LumoraTheme.systemOverlay(
        brightness: Brightness.dark,
        background: LumoraColors.deepGlacier,
      ),
      child: Scaffold(
        backgroundColor: LumoraColors.deepGlacier,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(LumoraSpacing.xl),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: LumoraColors.frostWhite),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class StartupRecoveryScreen extends StatelessWidget {
  const StartupRecoveryScreen({
    super.key,
    required this.onRetry,
    required this.onContinue,
  });

  final VoidCallback onRetry;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: const LumoraAppBar(title: LumoraWordmark()),
      body: EntryLayout(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LumoraEmptyState(
              icon: Icons.error_outline,
              title: l10n.startupErrorTitle,
              message: l10n.startupErrorBody,
              action: LumoraButton(label: l10n.retryAction, onPressed: onRetry),
            ),
            LumoraButton(
              label: l10n.recoveryAction,
              outlined: true,
              onPressed: onContinue,
            ),
          ],
        ),
      ),
    );
  }
}

class LanguageScreen extends StatelessWidget {
  const LanguageScreen({
    super.key,
    required this.selected,
    required this.saving,
    required this.saveFailed,
    required this.onSelected,
    required this.onContinue,
    required this.onRecover,
    this.onBack,
  });

  final String selected;
  final bool saving;
  final bool saveFailed;
  final ValueChanged<String> onSelected;
  final VoidCallback onContinue;
  final VoidCallback onRecover;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    return Scaffold(
      appBar: const LumoraAppBar(title: LumoraWordmark()),
      body: EntryLayout(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.languageTitle,
                style: theme.textTheme.displayMedium,
              ),
            ),
            const SizedBox(height: LumoraSpacing.sm),
            Text(
              l10n.languageIntro,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: tokens.secondaryText,
              ),
            ),
            const SizedBox(height: LumoraSpacing.xl),
            LanguageChoices(
              selected: selected,
              enabled: !saving,
              onChanged: onSelected,
            ),
            if (saveFailed) ...[
              const SizedBox(height: LumoraSpacing.md),
              const PreferenceSaveError(),
              LumoraButton(
                label: l10n.recoveryAction,
                outlined: true,
                onPressed: onRecover,
              ),
            ],
            const SizedBox(height: LumoraSpacing.xl),
            LumoraButton(
              label: l10n.nextAction,
              icon: Icons.arrow_forward,
              onPressed: saving ? null : onContinue,
            ),
            if (onBack != null) ...[
              const SizedBox(height: LumoraSpacing.xs),
              LumoraButton(
                label: l10n.backAction,
                outlined: true,
                onPressed: saving ? null : onBack,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class LanguageChoices extends StatelessWidget {
  const LanguageChoices({
    super.key,
    required this.selected,
    required this.enabled,
    required this.onChanged,
  });

  final String selected;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return RadioGroup<String>(
      groupValue: selected,
      onChanged: (code) {
        if (enabled && code != null && code != selected) onChanged(code);
      },
      child: Column(
        children: [
          for (final (code, name) in [
            ('id', l10n.indonesian),
            ('en', l10n.english),
          ])
            Column(
              children: [
                const Divider(height: 1),
                RadioListTile<String>(
                  value: code,
                  enabled: enabled,
                  activeColor: LumoraThemeTokens.of(context).activeIcon,
                  title: Text(name),
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          const Divider(height: 1),
        ],
      ),
    );
  }
}

class PreferenceSaveError extends StatelessWidget {
  const PreferenceSaveError({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      AppLocalizations.of(context)!.saveError,
      style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
    ),
  );
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({
    super.key,
    required this.onStart,
    required this.onLanguage,
  });

  final VoidCallback onStart;
  final VoidCallback onLanguage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    const art = EntryPhoto(
      asset: 'assets/images/glacier.webp',
      aspectRatio: 1.40,
    );
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.welcomeTitle, style: theme.textTheme.displayLarge),
        ),
        const SizedBox(height: LumoraSpacing.sm),
        Text(l10n.welcomeIntro, style: theme.textTheme.bodyLarge),
        const SizedBox(height: LumoraSpacing.sm),
        Text(
          l10n.welcomePrivacy,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: tokens.secondaryText,
          ),
        ),
        const SizedBox(height: LumoraSpacing.xl),
        Wrap(
          spacing: LumoraSpacing.sm,
          runSpacing: LumoraSpacing.xs,
          children: [
            LumoraButton(
              label: l10n.startCreating,
              icon: Icons.arrow_forward,
              onPressed: onStart,
            ),
            LumoraButton(
              label: l10n.languageSetting,
              outlined: true,
              onPressed: onLanguage,
            ),
          ],
        ),
      ],
    );
    return Scaffold(
      appBar: const LumoraAppBar(title: LumoraWordmark()),
      body: EntryLayout(
        maxWidth: 1040,
        child: LayoutBuilder(
          builder: (context, size) {
            if (size.maxWidth >= 620 &&
                MediaQuery.textScalerOf(context).scale(16) <= 24) {
              return Row(
                children: [
                  Expanded(child: text),
                  const SizedBox(width: LumoraSpacing.xxl),
                  Expanded(child: art),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                art,
                const SizedBox(height: LumoraSpacing.xl),
                text,
              ],
            );
          },
        ),
      ),
    );
  }
}

class EntryPhoto extends StatelessWidget {
  const EntryPhoto({super.key, required this.asset, required this.aspectRatio});

  final String asset;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(LumoraRadius.large),
    child: AspectRatio(
      aspectRatio: aspectRatio,
      child: Image.asset(asset, fit: BoxFit.cover, excludeFromSemantics: true),
    ),
  );
}

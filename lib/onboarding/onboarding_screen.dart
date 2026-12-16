import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_components.dart';
import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import 'entry_screens.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onFinish,
    required this.onBack,
    this.onRecover,
    this.saving = false,
    this.saveFailed = false,
    this.replaying = false,
  });

  final VoidCallback onFinish;
  final VoidCallback onBack;
  final VoidCallback? onRecover;
  final bool saving;
  final bool saveFailed;
  final bool replaying;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _pageCount = 3;
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    final duration = LumoraMotion.resolve(context, LumoraMotion.normal);
    if (duration == Duration.zero) {
      _controller.jumpToPage(page);
    } else {
      _controller.animateToPage(
        page,
        duration: duration,
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _back() {
    if (_page == 0) {
      widget.onBack();
    } else {
      _goTo(_page - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return PopScope(
      canPop: widget.replaying && _page == 0 && !widget.saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !widget.saving) _back();
      },
      child: Scaffold(
        appBar: LumoraAppBar(
          title: const LumoraWordmark(),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: LumoraSpacing.xs),
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(
                    LumoraSpacing.touchTarget,
                    LumoraSpacing.touchTarget,
                  ),
                  foregroundColor: Theme.of(context).colorScheme.onSurface,
                ),
                onPressed: widget.saving ? null : widget.onFinish,
                child: Text(l10n.skipAction),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            SafeArea(
              top: false,
              bottom: false,
              child: _TourProgress(page: _page, count: _pageCount),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                physics: widget.saving
                    ? const NeverScrollableScrollPhysics()
                    : null,
                itemCount: _pageCount,
                onPageChanged: (index) => setState(() => _page = index),
                itemBuilder: (context, index) => EntryLayout(
                  key: PageStorageKey(index),
                  maxWidth: 920,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      switch (index) {
                        0 => const _CreativePage(),
                        1 => const _WorkflowPage(),
                        _ => const _PrivacyPage(),
                      },
                      const SizedBox(height: LumoraSpacing.xl),
                      if (widget.saveFailed) ...[
                        const PreferenceSaveError(),
                        if (widget.onRecover != null)
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: LumoraButton(
                              label: l10n.recoveryAction,
                              outlined: true,
                              onPressed: widget.onRecover,
                            ),
                          ),
                        const SizedBox(height: LumoraSpacing.sm),
                      ],
                      Wrap(
                        spacing: LumoraSpacing.sm,
                        runSpacing: LumoraSpacing.xs,
                        children: [
                          LumoraButton(
                            label: index == _pageCount - 1
                                ? (widget.replaying
                                      ? l10n.closeAction
                                      : l10n.startCreating)
                                : l10n.nextAction,
                            icon: Icons.arrow_forward,
                            onPressed: widget.saving
                                ? null
                                : (index == _pageCount - 1
                                      ? widget.onFinish
                                      : () => _goTo(index + 1)),
                          ),
                          LumoraButton(
                            label: l10n.backAction,
                            outlined: true,
                            onPressed: widget.saving ? null : _back,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TourProgress extends StatelessWidget {
  const _TourProgress({required this.page, required this.count});

  final int page;
  final int count;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: LumoraSpacing.md),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 920),
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: Semantics(
                liveRegion: true,
                child: Text(
                  l10n.onboardingStep(page + 1, count),
                  style: theme.textTheme.labelMedium,
                ),
              ),
            ),
            const SizedBox(width: LumoraSpacing.sm),
            for (var index = 0; index < count; index++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LumoraSpacing.xxs,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: index <= page
                          ? tokens.activeIcon
                          : theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(LumoraRadius.pill),
                    ),
                    child: const SizedBox(height: 4),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PageLead extends StatelessWidget {
  const _PageLead({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: theme.textTheme.displayMedium),
        ),
        const SizedBox(height: LumoraSpacing.sm),
        Text(
          body,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: LumoraThemeTokens.of(context).secondaryText,
          ),
        ),
      ],
    );
  }
}

class _CreativePage extends StatelessWidget {
  const _CreativePage();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    const photo = EntryPhoto(
      asset: 'assets/images/studio_table.webp',
      aspectRatio: 1.55,
    );
    final lead = _PageLead(
      title: l10n.onboardingPresetTitle,
      body: l10n.onboardingPresetBody,
    );
    return LayoutBuilder(
      builder: (context, size) =>
          size.maxWidth >= 620 &&
              MediaQuery.textScalerOf(context).scale(16) <= 24
          ? Row(
              children: [
                Expanded(flex: 3, child: photo),
                const SizedBox(width: LumoraSpacing.xxl),
                Expanded(flex: 2, child: lead),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                photo,
                const SizedBox(height: LumoraSpacing.xl),
                lead,
              ],
            ),
    );
  }
}

class _WorkflowPage extends StatelessWidget {
  const _WorkflowPage();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final steps = [
      (Icons.add_photo_alternate_outlined, l10n.workflowImport),
      (Icons.auto_awesome_outlined, l10n.workflowPreset),
      (Icons.tune, l10n.workflowAdjust),
      (Icons.ios_share, l10n.workflowExport),
    ];
    return _TourColumns(
      lead: _PageLead(
        title: l10n.onboardingWorkflowTitle,
        body: l10n.onboardingWorkflowBody,
      ),
      detail: Column(
        children: [
          for (final (index, step) in steps.indexed) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: LumoraSpacing.sm),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: Text(
                      (index + 1).toString().padLeft(2, '0'),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: tokens.secondaryText,
                      ),
                    ),
                  ),
                  const SizedBox(width: LumoraSpacing.lg),
                  Icon(step.$1, color: tokens.activeIcon),
                  const SizedBox(width: LumoraSpacing.sm),
                  Expanded(
                    child: Text(step.$2, style: theme.textTheme.titleMedium),
                  ),
                ],
              ),
            ),
          ],
          const Divider(height: 1),
        ],
      ),
    );
  }
}

class _PrivacyPage extends StatelessWidget {
  const _PrivacyPage();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return _TourColumns(
      lead: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.shield_outlined,
            size: LumoraSpacing.touchTarget,
            color: LumoraThemeTokens.of(context).activeIcon,
          ),
          const SizedBox(height: LumoraSpacing.md),
          _PageLead(
            title: l10n.onboardingPrivacyTitle,
            body: l10n.onboardingPrivacyBody,
          ),
        ],
      ),
      detail: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(LumoraRadius.medium),
        ),
        child: Padding(
          padding: const EdgeInsets.all(LumoraSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.permissionTitle, style: theme.textTheme.titleLarge),
              const SizedBox(height: LumoraSpacing.xs),
              Text(l10n.permissionBody, style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
      ),
    );
  }
}

class _TourColumns extends StatelessWidget {
  const _TourColumns({required this.lead, required this.detail});

  final Widget lead;
  final Widget detail;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) =>
        size.maxWidth >= 620 && MediaQuery.textScalerOf(context).scale(16) <= 24
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: lead),
              const SizedBox(width: LumoraSpacing.xxl),
              Expanded(child: detail),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              lead,
              const SizedBox(height: LumoraSpacing.xl),
              detail,
            ],
          ),
  );
}

import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_components.dart';
import '../design_system/lumora_media.dart';
import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import 'artwork.dart';
import 'discovery_copy.dart';

void openDiscovery(BuildContext context, WidgetBuilder builder) {
  final duration = LumoraMotion.resolve(context, LumoraMotion.normal);
  Navigator.of(context).push<void>(
    PageRouteBuilder(
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      pageBuilder: (context, _, _) => builder(context),
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}

class DiscoveryScreen extends StatelessWidget {
  const DiscoveryScreen({
    super.key,
    required this.title,
    required this.child,
    this.actions,
  });

  final String title;
  final Widget child;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: LumoraAppBar(title: Text(title, maxLines: 2), actions: actions),
    body: SafeArea(top: false, child: child),
  );
}

class DiscoveryScroll extends StatelessWidget {
  const DiscoveryScroll({super.key, required this.slivers});
  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final gutter = size.maxWidth >= 480 ? LumoraSpacing.xl : LumoraSpacing.md;
      final centerMargin = (size.maxWidth - 1080) / 2;
      final padding = centerMargin > gutter ? centerMargin : gutter;
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: padding),
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            const SliverToBoxAdapter(child: SizedBox(height: LumoraSpacing.md)),
            ...slivers,
            const SliverToBoxAdapter(
              child: SizedBox(height: LumoraSpacing.xxl),
            ),
          ],
        ),
      );
    },
  );
}

/// Each row sizes to its content, including localized text at larger scales.
class DiscoveryGrid<T> extends StatelessWidget {
  const DiscoveryGrid({
    super.key,
    required this.items,
    required this.itemBuilder,
    this.minimumWidth = 144,
    this.maxColumns = 3,
  });

  final List<T> items;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final double minimumWidth;
  final int maxColumns;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
      const gap = LumoraSpacing.sm;
      final width = largeText ? 250.0 : minimumWidth;
      final columns = ((constraints.crossAxisExtent + gap) / (width + gap))
          .floor()
          .clamp(1, maxColumns);
      return SliverList.builder(
        itemCount: (items.length / columns).ceil(),
        itemBuilder: (context, row) => Padding(
          padding: const EdgeInsets.only(bottom: LumoraSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var column = 0; column < columns; column++) ...[
                if (column > 0) const SizedBox(width: gap),
                Expanded(
                  child: row * columns + column < items.length
                      ? itemBuilder(context, items[row * columns + column])
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class DiscoveryArtworkView extends StatelessWidget {
  const DiscoveryArtworkView({
    super.key,
    required this.artwork,
    this.aspectRatio = 1.5,
    this.thumbnail = false,
    this.describe = false,
  });

  final DiscoveryArtwork artwork;
  final double aspectRatio;
  final bool thumbnail;
  final bool describe;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    return LumoraMediaPreview(
      aspectRatio: aspectRatio,
      child: Image.asset(
        artwork.asset,
        fit: BoxFit.cover,
        cacheWidth: thumbnail ? 320 : null,
        semanticLabel: describe ? artworkLabel(artwork, copy) : null,
        excludeFromSemantics: !describe,
        errorBuilder: (_, _, _) => const Center(
          child: Icon(
            Icons.image_not_supported_outlined,
            color: LumoraColors.frostWhite,
          ),
        ),
      ),
    );
  }
}

class DiscoveryDetailLead extends StatelessWidget {
  const DiscoveryDetailLead({
    super.key,
    required this.artwork,
    required this.caption,
    required this.details,
    this.aspectRatio = 1.66,
  });

  final DiscoveryArtwork artwork;
  final String caption;
  final Widget details;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    final preview = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DiscoveryArtworkView(
          artwork: artwork,
          aspectRatio: aspectRatio,
          describe: true,
        ),
        const SizedBox(height: LumoraSpacing.xs),
        DiscoveryText(caption),
      ],
    );
    return LayoutBuilder(
      builder: (context, size) =>
          size.maxWidth >= 620 &&
              MediaQuery.textScalerOf(context).scale(16) <= 24
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: preview),
                const SizedBox(width: LumoraSpacing.xl),
                Expanded(child: details),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                preview,
                const SizedBox(height: LumoraSpacing.lg),
                details,
              ],
            ),
    );
  }
}

class DiscoveryHeading extends StatelessWidget {
  const DiscoveryHeading(this.title, {super.key, this.large = false});
  final String title;
  final bool large;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      title,
      style: large
          ? Theme.of(context).textTheme.headlineLarge
          : Theme.of(context).textTheme.titleLarge,
    ),
  );
}

/// A section title with its action beside it, or below when text is large.
class HomeHeading extends StatelessWidget {
  const HomeHeading(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: LumoraSpacing.xs),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        DiscoveryHeading(title),
        if (action case final action?)
          TextButton(
            onPressed: onAction,
            // The primary role is too faint for text on this background.
            style: TextButton.styleFrom(
              foregroundColor: LumoraThemeTokens.of(context).activeIcon,
            ),
            child: Text(action),
          ),
      ],
    ),
  );
}

class DiscoveryText extends StatelessWidget {
  const DiscoveryText(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: LumoraThemeTokens.of(context).secondaryText),
  );
}

class DiscoveryFilters<T> extends StatelessWidget {
  const DiscoveryFilters({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final String label;
  final Map<T?, String> options;
  final T? selected;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    container: true,
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final option in options.entries)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: LumoraSpacing.xs),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 224),
                child: LumoraCategoryChip(
                  label: option.value,
                  selected: selected == option.key,
                  onSelected: (selected) =>
                      onChanged(selected ? option.key : null),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class DiscoveryLink extends StatelessWidget {
  const DiscoveryLink({
    super.key,
    required this.title,
    required this.onTap,
    this.leading,
    this.subtitle,
  });

  final String title;
  final Widget? leading;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    minTileHeight: LumoraSpacing.touchTarget,
    contentPadding: EdgeInsets.zero,
    title: Text(title, style: Theme.of(context).textTheme.titleMedium),
    subtitle: subtitle == null ? null : DiscoveryText(subtitle!),
    leading: leading,
    trailing: Icon(
      Icons.chevron_right,
      color: LumoraThemeTokens.of(context).activeIcon,
    ),
    onTap: onTap,
  );
}

bool discoveryMatches(String query, Iterable<String> fields) {
  final terms = _normalize(query).split(' ').where((term) => term.isNotEmpty);
  final text = _normalize(fields.join(' '));
  return terms.every(text.contains);
}

String _normalize(String text) =>
    text.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

import 'package:material_ui/material_ui.dart';

import 'package:intl/intl.dart';

import '../l10n/generated/app_localizations.dart';
import 'lumora_components.dart';
import 'lumora_theme.dart';

abstract final class LumoraBottomSheet {
  static Future<T?> show<T>(
    BuildContext context, {
    required WidgetBuilder builder,
  }) => showModalBottomSheet<T>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : null,
    builder: (context) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          LumoraSpacing.xl,
          LumoraSpacing.xs,
          LumoraSpacing.xl,
          MediaQuery.viewInsetsOf(context).bottom + LumoraSpacing.xl,
        ),
        child: builder(context),
      ),
    ),
  );
}

abstract final class LumoraDialog {
  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    required Widget content,
    required List<Widget> actions,
  }) => showDialog<T>(
    context: context,
    animationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : null,
    builder: (_) => AlertDialog(
      title: Text(title),
      content: content,
      actions: actions,
      scrollable: true,
    ),
  );
}

abstract final class LumoraSnackbar {
  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason> show(
    BuildContext context, {
    required String message,
    SnackBarAction? action,
  }) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), action: action),
    snackBarAnimationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : null,
  );
}

class LumoraLoadingSkeleton extends StatelessWidget {
  const LumoraLoadingSkeleton({
    super.key,
    required this.label,
    this.height = LumoraSpacing.touchTarget,
  });

  final String label;
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    liveRegion: true,
    child: Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(LumoraRadius.medium),
      ),
    ),
  );
}

class LumoraErrorState extends StatelessWidget {
  const LumoraErrorState({
    super.key,
    required this.title,
    required this.message,
    this.onRetry,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => LumoraEmptyState(
    title: title,
    message: message,
    icon: Icons.error_outline,
    action: onRetry == null
        ? null
        : LumoraButton(
            label: AppLocalizations.of(context)!.retryAction,
            onPressed: onRetry,
          ),
  );
}

class LumoraProgressIndicator extends StatelessWidget {
  const LumoraProgressIndicator({super.key, required this.label, this.value})
    : assert(value == null || (value >= 0 && value <= 1));

  final String label;
  final double? value;

  @override
  Widget build(BuildContext context) {
    if (value == null && MediaQuery.disableAnimationsOf(context)) {
      return Text(label, semanticsLabel: label);
    }
    return LinearProgressIndicator(
      value: value,
      semanticsLabel: label,
      semanticsValue: value == null
          ? null
          : NumberFormat.percentPattern(
              Localizations.localeOf(context).toLanguageTag(),
            ).format(value),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import 'lumora_theme.dart';

class LumoraButton extends StatelessWidget {
  const LumoraButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.outlined = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(LumoraRadius.medium),
    );
    final focusBorder = WidgetStateProperty.resolveWith<BorderSide?>(
      (states) => states.contains(WidgetState.focused)
          ? BorderSide(color: LumoraThemeTokens.of(context).focus, width: 2)
          : null,
    );
    final style = ButtonStyle(
      shape: WidgetStatePropertyAll(shape),
      side: focusBorder,
    );
    final content = icon == null
        ? Text(label)
        : Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: LumoraSpacing.xs,
            children: [Text(label), Icon(icon, size: 20)],
          );
    return outlined
        ? OutlinedButton(onPressed: onPressed, style: style, child: content)
        : FilledButton(onPressed: onPressed, style: style, child: content);
  }
}

class LumoraIconButton extends StatelessWidget {
  const LumoraIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    constraints: const BoxConstraints.tightFor(
      width: LumoraSpacing.touchTarget,
      height: LumoraSpacing.touchTarget,
    ),
    tooltip: label,
    onPressed: onPressed,
    icon: Icon(icon),
  );
}

class LumoraSearchBar extends StatelessWidget {
  const LumoraSearchBar({
    super.key,
    required this.label,
    required this.controller,
    required this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: controller,
    builder: (context, value, child) => LumoraTextField(
      label: label,
      controller: controller,
      onChanged: onChanged,
      keyboardType: TextInputType.text,
      leading: const Icon(Icons.search),
      trailing: value.text.isEmpty
          ? null
          : LumoraIconButton(
              icon: Icons.close,
              label: AppLocalizations.of(context)!.clearSearch,
              onPressed: () {
                controller.clear();
                onChanged('');
              },
            ),
    ),
  );
}

class LumoraTextField extends StatelessWidget {
  const LumoraTextField({
    super.key,
    required this.label,
    this.controller,
    this.onChanged,
    this.error,
    this.keyboardType,
    this.leading,
    this.trailing,
    this.enabled = true,
  });

  final String label;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final String? error;
  final TextInputType? keyboardType;
  final Widget? leading;
  final Widget? trailing;
  final bool enabled;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    onChanged: onChanged,
    keyboardType: keyboardType,
    enabled: enabled,
    decoration: InputDecoration(
      labelText: label,
      errorText: error,
      prefixIcon: leading,
      suffixIcon: trailing,
    ),
  );
}

class LumoraAppBar extends StatelessWidget implements PreferredSizeWidget {
  const LumoraAppBar({super.key, required this.title, this.actions});

  final Widget title;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppBar(
      toolbarHeight: preferredSize.height,
      title: title,
      actions: actions,
      systemOverlayStyle: LumoraTheme.systemOverlay(
        brightness: theme.brightness,
        background: theme.scaffoldBackgroundColor,
      ),
    );
  }
}

class LumoraNavItem {
  const LumoraNavItem(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class LumoraBottomNavigation extends StatelessWidget {
  const LumoraBottomNavigation({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<LumoraNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final labelSize = MediaQuery.textScalerOf(context).scale(12);
    return NavigationBar(
      height: 64 + (labelSize - 12).clamp(0, double.infinity),
      animationDuration: LumoraMotion.resolve(context, LumoraMotion.fast),
      selectedIndex: selectedIndex,
      onDestinationSelected: onSelected,
      destinations: [
        for (final item in items)
          NavigationDestination(
            icon: Icon(item.icon),
            selectedIcon: Icon(item.selectedIcon),
            label: item.label,
          ),
      ],
    );
  }
}

class LumoraEmptyState extends StatelessWidget {
  const LumoraEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.action,
  });

  final String title;
  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: LumoraSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: tokens.activeIcon),
          const SizedBox(height: LumoraSpacing.sm),
          Text(title, style: theme.textTheme.titleLarge),
          const SizedBox(height: LumoraSpacing.xxs),
          Text(
            message,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: tokens.secondaryText,
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: LumoraSpacing.md),
            action!,
          ],
        ],
      ),
    );
  }
}

class LumoraWordmark extends StatelessWidget {
  const LumoraWordmark({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    return Row(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: tokens.action,
            borderRadius: BorderRadius.circular(LumoraRadius.small),
          ),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(
              Icons.landscape_outlined,
              color: tokens.onAction,
              size: 20,
            ),
          ),
        ),
        const SizedBox(width: LumoraSpacing.sm),
        Flexible(
          child: Text(
            AppLocalizations.of(context)!.appName,
            maxLines: 2,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

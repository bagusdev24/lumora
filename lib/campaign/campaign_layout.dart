/// Layout helpers shared by Campaign Studio screens.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_theme.dart';

/// Padding for a bottom action button: full width on phones, at most
/// [maxWidth] and centred on wide screens, in line with the content above.
EdgeInsets actionBarPadding(BuildContext context, {double maxWidth = 640}) {
  final width = MediaQuery.sizeOf(context).width;
  return EdgeInsets.symmetric(
    horizontal: math.max(LumoraSpacing.md, (width - maxWidth) / 2),
    vertical: LumoraSpacing.md,
  );
}

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/discovery/discovery_widgets.dart';
import 'package:material_ui/material_ui.dart';

Finder discoveryViewport() => find
    .descendant(
      of: find.byType(DiscoveryScroll).first,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      ),
    )
    .first;

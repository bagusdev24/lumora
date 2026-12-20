import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/design_system/lumora_media.dart';
import 'package:lumora/design_system/lumora_theme.dart';
import 'package:lumora/l10n/generated/app_localizations.dart';
import 'package:lumora/studios/studio_registry.dart';
import 'package:material_ui/material_ui.dart';

double contrast(Color first, Color second) {
  final a = first.computeLuminance();
  final b = second.computeLuminance();
  return (math.max(a, b) + .05) / (math.min(a, b) + .05);
}

void main() {
  test('Glacier Blue brand colors match the specified palette', () {
    expect(
      [
        LumoraColors.deepGlacier,
        LumoraColors.oceanBlue,
        LumoraColors.glacierPrimary,
        LumoraColors.skyBlue,
        LumoraColors.iceBlue,
        LumoraColors.frostWhite,
      ].map((color) => color.toARGB32()),
      [0xff0a1f44, 0xff0d3e7c, 0xff1579e6, 0xff5baff9, 0xffb9deff, 0xffeaf6ff],
    );
  });

  for (final theme in [LumoraTheme.light, LumoraTheme.dark]) {
    test('${theme.brightness.name} theme meets role-specific contrast', () {
      final colors = theme.colorScheme;
      final tokens = theme.extension<LumoraThemeTokens>()!;
      final background = theme.scaffoldBackgroundColor;

      expect(colors.primary, LumoraColors.glacierPrimary);
      for (final (foreground, background) in [
        (colors.onSurface, colors.surface),
        (colors.onSurface, background),
        (colors.onPrimary, colors.primary),
        (colors.onSecondary, colors.secondary),
        (tokens.secondaryText, background),
        (tokens.secondaryText, colors.surface),
        (tokens.onAction, tokens.action),
        (colors.onPrimaryContainer, colors.primaryContainer),
        (colors.onError, colors.error),
        (colors.onErrorContainer, colors.errorContainer),
        (colors.onErrorContainer, colors.surface),
      ]) {
        expect(
          contrast(foreground, background),
          greaterThanOrEqualTo(4.5),
          reason: '$foreground on $background',
        );
      }
      for (final (foreground, background) in [
        (tokens.activeIcon, colors.primaryContainer),
        (colors.outline, colors.surface),
        (tokens.focus, colors.surface),
        (tokens.focus, background),
        (
          (theme.navigationBarTheme.indicatorShape! as StadiumBorder)
              .side
              .color,
          tokens.navigationBackground,
        ),
      ]) {
        expect(
          contrast(foreground, background),
          greaterThanOrEqualTo(3),
          reason: '$foreground on $background',
        );
      }
    });
  }

  test('All studio IDs are registered with engine and format metadata', () {
    expect(
      studioRegistry.map((studio) => studio.id),
      unorderedEquals(StudioId.values),
    );
    for (final studio in studioRegistry) {
      expect(studio.plannedInputs, isNotEmpty);
      expect(studio.plannedOutputs, isNotEmpty);
      expect(studio.requiredEngines, isNotEmpty);
      expect(studio.presetCategories, isNotEmpty);
      if (studio.id == StudioId.photo) {
        // Phase 06 adds projects, export, and the share sheet. The studio
        // stays early access until Android runtime checks are complete.
        expect(studio.availability, StudioAvailability.earlyAccess);
        expect(studio.capabilities, {
          StudioCapability.mediaImport,
          StudioCapability.mediaPreview,
          StudioCapability.geometryEditing,
          StudioCapability.presetProcessing,
          StudioCapability.projectPersistence,
          StudioCapability.export,
          StudioCapability.socialSharing,
        });
        expect(studio.supports(StudioCapability.detailProcessing), isFalse);
      } else if (studio.id == StudioId.social) {
        expect(studio.availability, StudioAvailability.earlyAccess);
        expect(studio.capabilities, {
          StudioCapability.mediaImport,
          StudioCapability.mediaPreview,
          StudioCapability.layeredDesign,
          StudioCapability.projectPersistence,
          StudioCapability.export,
        });
      } else if (studio.id == StudioId.product) {
        // Phase 07: the manual workflow only. Automatic segmentation is not
        // a capability, and Android runtime checks are still pending.
        expect(studio.availability, StudioAvailability.earlyAccess);
        expect(studio.capabilities, {
          StudioCapability.mediaImport,
          StudioCapability.mediaPreview,
          StudioCapability.productComposition,
          StudioCapability.projectPersistence,
          StudioCapability.export,
          StudioCapability.socialSharing,
        });
      } else if (studio.id == StudioId.video) {
        // Phase 10B: local clips only. No codec has run on a device yet.
        expect(studio.availability, StudioAvailability.earlyAccess);
        expect(studio.capabilities, {
          StudioCapability.mediaImport,
          StudioCapability.mediaPreview,
          StudioCapability.timelineEditing,
          StudioCapability.projectPersistence,
          StudioCapability.export,
          StudioCapability.socialSharing,
        });
      } else if (studio.id == StudioId.campaign) {
        // Phase 09: batch generation from layouts, never generative AI.
        // Android runtime checks are still pending.
        expect(studio.availability, StudioAvailability.earlyAccess);
        expect(studio.capabilities, {
          StudioCapability.batchDesign,
          StudioCapability.projectPersistence,
          StudioCapability.export,
        });
      } else {
        expect(studio.availability, StudioAvailability.inDevelopment);
        expect(studio.capabilities, isEmpty);
      }
      expect(studio.supportsOffline, isTrue);
    }
  });

  testWidgets(
    'Comparison slider changes the reveal through the public control',
    (tester) async {
      var value = 0.0;
      await tester.pumpWidget(
        MaterialApp(
          theme: LumoraTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                child: LumoraBeforeAfter(
                  before: const ColoredBox(color: LumoraColors.deepGlacier),
                  after: const ColoredBox(color: LumoraColors.frostWhite),
                  aspectRatio: 1.5,
                  reveal: value,
                  onRevealChanged: (newValue) => value = newValue,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(Slider));
      expect(value, closeTo(.5, .05));
    },
  );
}

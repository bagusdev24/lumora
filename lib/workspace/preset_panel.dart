import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_feedback.dart';
import '../design_system/lumora_theme.dart';
import '../discovery/discovery_copy.dart';
import '../l10n/generated/app_localizations.dart';
import '../presets/custom_presets.dart';
import '../presets/favorites.dart';
import '../presets/preset_catalog.dart';
import '../presets/preset_services.dart';
import '../processing/adjustments.dart';
import '../processing/preset_definitions.dart';
import 'adjustment_controls.dart';
import 'edit_state.dart';
import 'editor_session.dart';
import 'media_canvas.dart';
import 'preview_controller.dart';

/// One applicable look: a bundled preset or a custom preset.
class _Look {
  const _Look({
    required this.id,
    required this.name,
    required this.adjustments,
    required this.intensity,
    this.preset,
    this.minIntensity = 0,
    this.maxIntensity = 1,
  });

  factory _Look.bundled(PresetDefinition d, AppLocalizations copy) => _Look(
    id: 'preset:${d.id.name}',
    name: presetCopy(d.id, copy).$1,
    adjustments: d.adjustments,
    intensity: d.defaultIntensity,
    minIntensity: d.minIntensity,
    maxIntensity: d.maxIntensity,
    preset: d.id,
  );

  factory _Look.custom(CustomPreset p) => _Look(
    id: 'custom:${p.id}',
    name: p.name,
    adjustments: p.adjustments,
    intensity: 1,
  );

  final String id;
  final String name;
  final Adjustments adjustments;
  final double intensity;
  final double minIntensity;
  final double maxIntensity;
  final PresetId? preset;

  AppliedLook apply() =>
      AppliedLook(id: id, adjustments: adjustments, intensity: intensity);
}

sealed class _Filter {
  const _Filter();
}

class _All extends _Filter {
  const _All();
}

class _Favorites extends _Filter {
  const _Favorites();
}

class _Custom extends _Filter {
  const _Custom();
}

class _Collection extends _Filter {
  const _Collection(this.id);
  final CollectionId id;

  @override
  bool operator ==(Object other) => other is _Collection && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class PresetPanel extends StatefulWidget {
  const PresetPanel({
    super.key,
    required this.session,
    required this.preview,
    this.grid = false,
  });

  final EditorSession session;
  final PreviewController preview;

  /// Side panels show a grid; phones show a horizontal strip.
  final bool grid;

  @override
  State<PresetPanel> createState() => _PresetPanelState();
}

class _PresetPanelState extends State<PresetPanel> {
  _Filter _filter = const _All();

  @override
  Widget build(BuildContext context) {
    final services = PresetServices.of(context);
    return FutureBuilder<PresetLibrary>(
      future: services.definitions,
      builder: (context, snapshot) => ListenableBuilder(
        listenable: Listenable.merge([services.custom, widget.preview]),
        builder: (context, _) => _build(context, snapshot, services.custom),
      ),
    );
  }

  Widget _build(
    BuildContext context,
    AsyncSnapshot<PresetLibrary> snapshot,
    CustomPresetLibrary custom,
  ) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final session = widget.session;
    final favorites = PresetFavorites.of(context).ids;
    if (snapshot.hasError) {
      return Text(copy.presetsLoadFailed, style: theme.textTheme.bodyMedium);
    }
    final library = snapshot.data;
    final bundled = [
      if (library != null)
        for (final d in library.definitions.values) _Look.bundled(d, copy),
    ];
    final yours = [for (final p in custom.presets) _Look.custom(p)];
    final collections = [
      for (final c in presetCollections)
        if (bundled.any(
          (l) => presetCatalog.any(
            (p) => p.id == l.preset && p.collectionId == c.id,
          ),
        ))
          c.id,
    ];
    final looks = switch (_filter) {
      _All() => [...bundled, ...yours],
      _Favorites() => bundled.where((l) => favorites.contains(l.preset)),
      _Custom() => yours,
      _Collection(:final id) => bundled.where(
        (l) =>
            presetCatalog.any((p) => p.id == l.preset && p.collectionId == id),
      ),
    }.toList();
    final applied = session.state.look;
    final current = [...bundled, ...yours].where((l) => l.id == applied?.id);
    final selectedLook = current.isEmpty ? null : current.first;

    Widget chip(_Filter filter, String label) => Padding(
      padding: const EdgeInsetsDirectional.only(end: LumoraSpacing.xs),
      child: ChoiceChip(
        selected: _filter == filter,
        showCheckmark: false,
        selectedColor: tokens.action,
        materialTapTargetSize: MaterialTapTargetSize.padded,
        label: Text(label),
        labelStyle: TextStyle(
          color: _filter == filter
              ? tokens.onAction
              : theme.colorScheme.onSurface,
        ),
        onSelected: (_) => setState(() => _filter = filter),
      ),
    );

    final chips = [
      chip(const _All(), copy.presetCategoryAll),
      chip(const _Favorites(), copy.favorites),
      chip(const _Custom(), copy.presetCategoryCustom),
      for (final id in collections)
        chip(_Collection(id), collectionCopy(id, copy).$1),
    ];

    final tiles = [
      _LookTile(
        key: const ValueKey('original'),
        name: copy.presetOriginal,
        lookKey: 'original',
        look: null,
        selected: applied == null,
        favorite: false,
        preview: widget.preview,
        session: session,
        onTap: () => session.applyLook(null),
      ),
      for (final look in looks)
        _LookTile(
          key: ValueKey(look.id),
          name: look.name,
          lookKey: look.id,
          look: look,
          selected: look.id == applied?.id,
          favorite: look.preset != null && favorites.contains(look.preset),
          preview: widget.preview,
          session: session,
          onTap: () {
            if (look.id != applied?.id) session.applyLook(look.apply());
          },
        ),
    ];
    final enabled = widget.preview.ready;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          label: copy.presetCategories,
          child: widget.grid
              ? Wrap(children: chips)
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: chips),
                ),
        ),
        const SizedBox(height: LumoraSpacing.xs),
        if (library == null)
          const LinearProgressIndicator()
        else if (looks.isEmpty && _filter is _Custom)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: LumoraSpacing.xs),
            child: Text(
              copy.customPresetsEmpty,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tokens.secondaryText,
              ),
            ),
          ),
        if (widget.grid)
          Wrap(
            spacing: LumoraSpacing.sm,
            runSpacing: LumoraSpacing.sm,
            children: tiles,
          )
        else
          SizedBox(
            height:
                108 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.6),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: tiles.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: LumoraSpacing.sm),
              itemBuilder: (_, index) => tiles[index],
            ),
          ),
        const SizedBox(height: LumoraSpacing.xxs),
        Text(
          copy.presetPreviewNote,
          style: theme.textTheme.labelSmall?.copyWith(
            color: tokens.secondaryText,
          ),
        ),
        if (applied != null) ...[
          const SizedBox(height: LumoraSpacing.xs),
          Row(
            children: [
              Expanded(
                child: Text(
                  selectedLook?.name ?? copy.toolPresets,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              if (selectedLook?.preset case final id?)
                PresetFavoriteButton(id: id),
            ],
          ),
          AdjustmentSlider(
            label: copy.presetIntensity,
            value: applied.intensity * 100,
            spec: SliderSpec(
              min: (selectedLook?.minIntensity ?? 0) * 100,
              max: (selectedLook?.maxIntensity ?? 1) * 100,
              unit: '%',
              signed: false,
            ),
            enabled: enabled,
            onChanged: (v) => session.setLookIntensity(v / 100, commit: false),
            onChangeEnd: (v) => session.setLookIntensity(v / 100),
          ),
        ],
        const SizedBox(height: LumoraSpacing.xs),
        Wrap(
          spacing: LumoraSpacing.xs,
          children: [
            Tooltip(
              message: session.state.hasAdjustments ? '' : copy.savePresetHint,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.colorScheme.onSurface,
                  minimumSize: const Size(0, LumoraSpacing.touchTarget),
                ),
                onPressed: session.state.hasAdjustments && custom.canWrite
                    ? () => showSavePresetSheet(context, session)
                    : null,
                icon: const Icon(Icons.bookmark_add_outlined, size: 20),
                label: Text(copy.savePreset),
              ),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.onSurface,
                minimumSize: const Size(0, LumoraSpacing.touchTarget),
              ),
              onPressed: session.canResetAdjustments
                  ? session.resetAdjustments
                  : null,
              icon: const Icon(Icons.restart_alt, size: 20),
              label: Text(copy.resetAdjustments),
            ),
            if (custom.presets.isNotEmpty)
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.onSurface,
                  minimumSize: const Size(0, LumoraSpacing.touchTarget),
                ),
                onPressed: () => showManagePresetsSheet(context),
                icon: const Icon(Icons.tune, size: 20),
                label: Text(copy.manageCustomPresets),
              ),
          ],
        ),
        if (custom.skipped > 0 || custom.corrupted)
          Text(
            copy.customPresetsSkipped,
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.secondaryText,
            ),
          ),
        if (custom.unavailable)
          Text(
            copy.customPresetsUnavailable,
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.secondaryText,
            ),
          ),
        if (custom.readOnly)
          Text(
            copy.customPresetsReadOnly,
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.secondaryText,
            ),
          ),
      ],
    );
  }
}

/// A look rendered on the user's photo, or the original photo.
class _LookTile extends StatelessWidget {
  const _LookTile({
    super.key,
    required this.name,
    required this.lookKey,
    required this.look,
    required this.selected,
    required this.favorite,
    required this.preview,
    required this.session,
    required this.onTap,
  });

  final String name;
  final String lookKey;
  final _Look? look;
  final bool selected;
  final bool favorite;
  final PreviewController preview;
  final EditorSession session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final copy = AppLocalizations.of(context)!;
    return Semantics(
      button: true,
      selected: selected,
      label: favorite ? '$name, ${copy.favorites}' : name,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(LumoraRadius.small),
        child: SizedBox(
          width: 76,
          child: Column(
            children: [
              Stack(
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(LumoraRadius.small),
                      border: Border.all(
                        color: selected ? tokens.action : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(
                        LumoraRadius.small - 2,
                      ),
                      child: _Thumbnail(
                        lookKey: lookKey,
                        look: look,
                        preview: preview,
                        session: session,
                      ),
                    ),
                  ),
                  if (selected)
                    PositionedDirectional(
                      top: 4,
                      end: 4,
                      child: CircleAvatar(
                        radius: 10,
                        backgroundColor: tokens.action,
                        child: Icon(
                          Icons.check,
                          size: 14,
                          color: tokens.onAction,
                        ),
                      ),
                    ),
                  if (favorite)
                    const PositionedDirectional(
                      bottom: 6,
                      start: 6,
                      child: Icon(
                        Icons.favorite,
                        size: 14,
                        color: LumoraColors.frostWhite,
                        shadows: [Shadow(blurRadius: 3)],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: LumoraSpacing.xxs),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: selected ? FontWeight.w700 : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Requests a small render lazily and cancels it when scrolled away.
class _Thumbnail extends StatefulWidget {
  const _Thumbnail({
    required this.lookKey,
    required this.look,
    required this.preview,
    required this.session,
  });

  final String lookKey;
  final _Look? look;
  final PreviewController preview;
  final EditorSession session;

  @override
  State<_Thumbnail> createState() => _ThumbnailState();
}

class _ThumbnailState extends State<_Thumbnail> {
  ui.Image? _image;
  Object? _request;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_Thumbnail old) {
    super.didUpdateWidget(old);
    _load();
  }

  void _load() {
    final engine = widget.preview.engine;
    if (engine == null) return;
    final look = widget.look;
    final recipe = RenderRecipe(
      look: look?.adjustments,
      intensity: look?.intensity ?? 1,
    );
    final frame = widget.preview.frameFor(widget.session.geometry);
    final request = (widget.lookKey, recipe, frame);
    if (request == _request) return;
    _request = request;
    engine.thumbnail(widget.lookKey, recipe, frame).then((image) {
      if (!mounted || _request != request || image == null) return;
      // The engine's cache may evict its handle; this tile keeps its own.
      final previous = _image;
      setState(() => _image = image.clone());
      previous?.dispose();
    });
  }

  @override
  void dispose() {
    final image = _image;
    if (image == null) {
      widget.preview.engine?.cancelThumbnail(widget.lookKey);
    } else {
      image.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    final brightness = Theme.of(context).brightness;
    return ColoredBox(
      color: LumoraEditorColors.canvas(brightness),
      child: image == null
          ? const Center(
              child: SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : CustomPaint(
              size: Size.infinite,
              painter: GeometryPainter(
                image: image,
                geometry: widget.session.geometry,
                fullFrame: false,
                cover: true,
              ),
            ),
    );
  }
}

Future<void> showSavePresetSheet(
  BuildContext context,
  EditorSession session,
) async {
  final copy = AppLocalizations.of(context)!;
  final custom = PresetServices.of(context).custom;
  final messenger = ScaffoldMessenger.of(context);
  final flattened = session.recipe.flatten();
  final saved = await LumoraBottomSheet.show<CustomPreset>(
    context,
    builder: (context) =>
        _SavePresetForm(adjustments: flattened, library: custom),
  );
  if (saved != null) {
    messenger.showSnackBar(
      SnackBar(content: Text(copy.presetSaved(saved.name))),
    );
  }
}

class _SavePresetForm extends StatefulWidget {
  const _SavePresetForm({required this.adjustments, required this.library});

  final Adjustments adjustments;
  final CustomPresetLibrary library;

  @override
  State<_SavePresetForm> createState() => _SavePresetFormState();
}

class _SavePresetFormState extends State<_SavePresetForm> {
  late final _name = TextEditingController();
  bool _named = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_named) return;
    _named = true;
    // Start from an editable default, fully selected so typing replaces it.
    final name = AppLocalizations.of(context)!.presetNameDefault;
    _name.value = TextEditingValue(
      text: name,
      selection: TextSelection(baseOffset: 0, extentOffset: name.length),
    );
  }

  late final Set<AdjustmentGroup> _groups = widget.adjustments.activeGroups;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final copy = AppLocalizations.of(context)!;
    final name = cleanPresetName(
      _name.text.trim().isEmpty ? copy.presetNameDefault : _name.text,
    );
    if (name.isEmpty) {
      setState(() => _error = copy.presetNameRequired);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final preset = await widget.library.create(
      name,
      widget.adjustments.only(_groups),
    );
    if (!mounted) return;
    if (preset == null) {
      setState(() {
        _saving = false;
        _error = copy.presetSaveFailed;
      });
      return;
    }
    Navigator.of(context).pop(preset);
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = LumoraThemeTokens.of(context);
    final available = widget.adjustments.activeGroups;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(copy.savePreset, style: theme.textTheme.titleLarge),
        const SizedBox(height: LumoraSpacing.md),
        TextField(
          controller: _name,
          autofocus: true,
          maxLength: CustomPresetLibrary.maxNameLength,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: copy.presetName,
            hintText: copy.presetNameDefault,
            errorText: _error,
          ),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: LumoraSpacing.xs),
        Text(copy.presetIncludes, style: theme.textTheme.titleSmall),
        for (final group in AdjustmentGroup.values)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _groups.contains(group),
            onChanged: available.contains(group)
                ? (checked) => setState(
                    () => checked == true
                        ? _groups.add(group)
                        : _groups.remove(group),
                  )
                : null,
            title: Text(groupName(group, copy)),
          ),
        Text(
          copy.presetPrivacyNote,
          style: theme.textTheme.bodySmall?.copyWith(
            color: tokens.secondaryText,
          ),
        ),
        const SizedBox(height: LumoraSpacing.md),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, LumoraSpacing.touchTarget),
          ),
          onPressed: _saving || _groups.isEmpty ? null : _save,
          child: Text(copy.presetSaveAction),
        ),
      ],
    );
  }
}

Future<void> showManagePresetsSheet(BuildContext context) =>
    LumoraBottomSheet.show<void>(
      context,
      builder: (_) => const _ManagePresets(),
    );

class _ManagePresets extends StatelessWidget {
  const _ManagePresets();

  Future<void> _rename(BuildContext context, CustomPreset preset) async {
    final copy = AppLocalizations.of(context)!;
    final library = PresetServices.of(context).custom;
    final controller = TextEditingController(text: preset.name);
    final name = await LumoraDialog.show<String>(
      context,
      title: copy.renamePresetTitle,
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLength: CustomPresetLibrary.maxNameLength,
        decoration: InputDecoration(labelText: copy.presetName),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.onSurface,
          ),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(copy.cancelAction),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(controller.text),
          child: Text(copy.renameAction),
        ),
      ],
    );
    controller.dispose();
    if (name == null || !context.mounted) return;
    if (!await library.rename(preset.id, name) && context.mounted) {
      LumoraSnackbar.show(context, message: copy.customPresetsActionFailed);
    }
  }

  Future<void> _delete(BuildContext context, CustomPreset preset) async {
    final copy = AppLocalizations.of(context)!;
    final library = PresetServices.of(context).custom;
    final confirmed = await LumoraDialog.show<bool>(
      context,
      title: copy.deletePresetTitle(preset.name),
      content: Text(copy.deletePresetBody),
      actions: [
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.onSurface,
          ),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(copy.cancelAction),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(copy.deleteAction),
        ),
      ],
    );
    if (confirmed != true || !context.mounted) return;
    if (!await library.delete(preset.id) && context.mounted) {
      LumoraSnackbar.show(context, message: copy.customPresetsActionFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final library = PresetServices.of(context).custom;
    return ListenableBuilder(
      listenable: library,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(copy.manageCustomPresets, style: theme.textTheme.titleLarge),
          const SizedBox(height: LumoraSpacing.xs),
          if (library.presets.isEmpty)
            Text(copy.customPresetsEmpty, style: theme.textTheme.bodyMedium),
          for (final preset in library.presets)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(preset.name),
              subtitle: Text(
                preset.adjustments.activeGroups
                    .map((g) => groupName(g, copy))
                    .join(', '),
              ),
              trailing: PopupMenuButton<String>(
                tooltip: copy.presetActions(preset.name),
                enabled: library.canWrite,
                onSelected: (action) => switch (action) {
                  'rename' => _rename(context, preset),
                  'duplicate' => library.duplicate(preset.id).then((copied) {
                    if (copied == null && context.mounted) {
                      LumoraSnackbar.show(
                        context,
                        message: copy.customPresetsActionFailed,
                      );
                    }
                  }),
                  _ => _delete(context, preset),
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'rename',
                    child: Text(copy.renameAction),
                  ),
                  PopupMenuItem(
                    value: 'duplicate',
                    child: Text(copy.duplicateAction),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(copy.deleteAction),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

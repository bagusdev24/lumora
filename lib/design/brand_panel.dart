import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../media/media_import.dart';
import '../media/media_model.dart';
import '../media/media_services.dart';
import 'brand_kit.dart';
import 'design_asset.dart';
import 'design_assets.dart';
import 'design_document.dart';
import 'design_tools.dart';

/// A brand image (embedded, small) or, with [vault], a layer image stored as
/// the original file.
Future<String?> pickDesignAsset(
  BuildContext context, {
  AssetVault? vault,
}) async {
  final layer = vault != null;
  final c = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  ImportedMedia? media;
  try {
    media = await MediaServices.of(context)
        .importImage(MediaSource.photoPicker);
    if (vault == null) return await DesignAsset.snapshot(media.preview);
    // The original bytes are kept; anything the importer accepts fits.
    return await vault.adoptFile(
      File(media.source.internalPath),
      preview: media.preview,
    );
  } on MediaImportException catch (e) {
    if (e.error != MediaImportError.cancelled) {
      messenger.showSnackBar(SnackBar(content: Text(c.designFailure)));
    }
  } on Object {
    messenger.showSnackBar(
      SnackBar(content: Text(layer ? c.designFailure : c.designLimit)),
    );
  } finally {
    await media?.release();
  }
  return null;
}

/// Like [pickDesignAsset], sized for a layer or background instead of a logo.
Future<String?> pickLayerImage(BuildContext context, AssetVault vault) =>
    pickDesignAsset(context, vault: vault);

Future<void> showBrands(
  BuildContext context,
  Directory directory,
  ValueChanged<BrandKit> apply,
  Future<void> Function(String) insert,
) async {
  final value = await showModalBottomSheet<Object>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _BrandLibrary(store: BrandStore(directory)),
  );
  if (!context.mounted) return;
  if (value is BrandKit) apply(value);
  if (value is String) await insert(value);
}

class _BrandLibrary extends StatefulWidget {
  const _BrandLibrary({required this.store});
  final BrandStore store;
  @override
  State<_BrandLibrary> createState() => _BrandLibraryState();
}

class _BrandLibraryState extends State<_BrandLibrary> {
  late Future<List<BrandKit>> data = widget.store.load();
  String query = '';
  AppLocalizations get c => AppLocalizations.of(context)!;
  Future<void> change(Future<void> Function() action) async {
    try {
      await action();
      if (mounted) {
        setState(() {
          data = widget.store.load();
        });
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(c.designFailure)));
      }
    }
  }

  Future<void> edit([BrandKit? old]) async {
    final kit = await showDialog<BrandKit>(
      context: context,
      builder: (_) => _BrandForm(kit: old),
    );
    if (kit != null && mounted) await change(() => widget.store.save(kit));
  }

  Future<void> remove(BrandKit kit) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(kit.name),
        content: Text(c.designRemove),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(c.cancelAction),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(c.deleteAction),
          ),
        ],
      ),
    );
    if (ok == true && mounted) await change(() => widget.store.delete(kit.id));
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: FutureBuilder<List<BrandKit>>(
      future: data,
      builder: (ctx, result) {
        if (result.hasError) return ListTile(title: Text(c.designFailure));
        if (!result.hasData) return const LinearProgressIndicator();
        final needle = query.trim().toLowerCase();
        return ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          children: [
            Text(c.designBrand, style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => edit(),
              icon: const Icon(Icons.add),
              label: Text(c.designCreate),
            ),
            if (result.data!.length > 3)
              TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  labelText: c.designSearchBrands,
                ),
                onChanged: (v) => setState(() => query = v),
              ),
            for (final kit in result.data!.where(
              (k) => k.name.toLowerCase().contains(needle),
            )) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  kit.name,
                  style: TextStyle(
                    fontWeight: kit.bold ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                subtitle: Wrap(
                  spacing: 4,
                  children: [
                    if (kit.description.isNotEmpty)
                      SizedBox(
                        width: double.infinity,
                        child: Text(kit.description),
                      ),
                    for (final color in kit.palette)
                      Chip(
                        label: Text(hex(color)),
                        avatar: CircleAvatar(backgroundColor: Color(color)),
                      ),
                  ],
                ),
              ),
              if (kit.images.isNotEmpty)
                Wrap(
                  children: [
                    for (final (i, image) in kit.images.indexed)
                      IconButton(
                        tooltip: '${c.designImage} ${i + 1}',
                        onPressed: () => Navigator.pop(ctx, image),
                        icon: Image.memory(
                          DesignAsset.bytes(image),
                          width: 48,
                          height: 48,
                          cacheWidth: 96,
                        ),
                      ),
                  ],
                ),
              Wrap(
                children: [
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx, kit),
                    child: Text(c.designApply),
                  ),
                  IconButton(
                    tooltip: c.designEditBrand,
                    onPressed: () => edit(kit),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    tooltip: c.duplicateAction,
                    onPressed: () => change(() => widget.store.duplicate(kit)),
                    icon: const Icon(Icons.copy),
                  ),
                  IconButton(
                    tooltip: c.deleteAction,
                    onPressed: () => remove(kit),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
              const Divider(),
            ],
          ],
        );
      },
    ),
  );
}

class _BrandForm extends StatefulWidget {
  const _BrandForm({this.kit});
  final BrandKit? kit;
  @override
  State<_BrandForm> createState() => _BrandFormState();
}

class _BrandFormState extends State<_BrandForm> {
  late String name = widget.kit?.name ?? '';
  late String colors =
      widget.kit?.palette.map(hex).join(' ') ?? '0A1F44 EAF6FF 5BAFF9';
  late bool bold = widget.kit?.bold ?? true;
  late String? primary = widget.kit?.primary, secondary = widget.kit?.secondary;
  late final assets = [...?widget.kit?.assets];
  late String description = widget.kit?.description ?? '';
  late String? mark = widget.kit?.mark;
  late final roles = <DesignRole, int>{...?widget.kit?.roles};
  bool error = false;
  void save() {
    try {
      final palette = colors
          .trim()
          .split(RegExp(r'\s+'))
          .map((s) => parseColor(s) ?? (throw const FormatException()))
          .toList();
      final kit = BrandKit(
        id: widget.kit?.id,
        name: name,
        palette: palette,
        bold: bold,
        primary: primary,
        secondary: secondary,
        assets: assets,
        description: description,
        mark: mark,
        roles: roles,
      );
      Navigator.pop(context, kit);
    } on FormatException {
      setState(() => error = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    Widget imageField(
      String title,
      String? image,
      ValueChanged<String?> update,
    ) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      leading: image == null
          ? const Icon(Icons.add_photo_alternate_outlined)
          : Image.memory(DesignAsset.bytes(image), width: 32, cacheWidth: 64),
      onTap: () async {
        final data = await pickDesignAsset(context);
        if (mounted && data != null) setState(() => update(data));
      },
      trailing: image == null
          ? null
          : IconButton(
              tooltip: c.deleteAction,
              onPressed: () => setState(() => update(null)),
              icon: const Icon(Icons.close),
            ),
    );
    return AlertDialog(
      scrollable: true,
      title: Text(c.designBrand),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              initialValue: name,
              maxLength: 60,
              onChanged: (s) => name = s,
              decoration: InputDecoration(labelText: c.designName),
            ),
            TextFormField(
              initialValue: description,
              maxLength: 200,
              maxLines: 2,
              onChanged: (s) => description = s,
              decoration: InputDecoration(labelText: c.designDescription),
            ),
            Text(c.designColors),
            TextFormField(
              initialValue: colors,
              onChanged: (s) => colors = s,
              maxLines: 2,
            ),
            Text(
              c.designPaletteHint,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(c.designRoles),
              children: [
                for (final (role, label) in [
                  (DesignRole.background, c.productToolBackground),
                  (DesignRole.text, c.designCaption),
                  (DesignRole.primary, c.designRolePrimary),
                  (DesignRole.secondary, c.designRoleSecondary),
                  (DesignRole.accent, c.designRoleAccent),
                  (DesignRole.neutral, c.designRoleNeutral),
                ])
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(label),
                    subtitle: Text(
                      roles[role] == null
                          ? c.designFromPalette
                          : '#${hex(roles[role]!)}',
                    ),
                    onTap: () async {
                      final color = await chooseColor(
                        context,
                        roles[role] ?? 0xff1579e6,
                      );
                      if (mounted && color != null) {
                        setState(() => roles[role] = color);
                      }
                    },
                    trailing: roles[role] == null
                        ? null
                        : IconButton(
                            tooltip: c.designReset,
                            onPressed: () => setState(() => roles.remove(role)),
                            icon: const Icon(Icons.close),
                          ),
                  ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Plus Jakarta Sans'),
              subtitle: Text(c.designBold),
              value: bold,
              onChanged: (v) => setState(() => bold = v),
            ),
            Text(c.designLimit),
            imageField(c.designPrimary, primary, (v) => primary = v),
            imageField(c.designSecondary, secondary, (v) => secondary = v),
            imageField(c.designMark, mark, (v) => mark = v),
            for (final (i, image) in assets.indexed)
              imageField('${c.designAssets} ${i + 1}', image, (v) {
                if (v == null) {
                  assets.removeAt(i);
                } else {
                  assets[i] = v;
                }
              }),
            if (assets.length < 4)
              imageField(c.designAddAsset, null, (v) => assets.add(v!)),
            if (error)
              Text(
                c.designInvalid,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(c.cancelAction),
        ),
        FilledButton(onPressed: save, child: Text(c.presetSaveAction)),
      ],
    );
  }
}

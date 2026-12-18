import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../projects/project_services.dart';
import 'design_document.dart';
import 'design_renderer.dart';
import 'design_templates.dart';
import 'design_tools.dart' show formatName;
import 'template_store.dart';

String categoryName(TemplateCategory category, AppLocalizations c) =>
    switch (category) {
      TemplateCategory.business => c.designCatBusiness,
      TemplateCategory.food => c.designCatFood,
      TemplateCategory.creator => c.designCatCreator,
      TemplateCategory.lifestyle => c.designCatLifestyle,
      TemplateCategory.branding => c.designCatBranding,
    };

/// Returns the chosen template, or null.
Future<DesignTemplate?> chooseTemplate(BuildContext context) =>
    Navigator.of(context).push(
      MaterialPageRoute<DesignTemplate>(builder: (_) => const TemplateScreen()),
    );

/// A live render of the executable definition, never a stored picture.
class TemplatePreview extends StatelessWidget {
  const TemplatePreview({super.key, required this.template});
  final DesignTemplate template;
  @override
  Widget build(BuildContext context) {
    final page = template.build(Localizations.localeOf(context).languageCode);
    return AspectRatio(
      aspectRatio: page.size.aspectRatio,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: DesignRenderer(page, null, const {}, placeholders: true),
        ),
      ),
    );
  }
}

class TemplateScreen extends StatefulWidget {
  const TemplateScreen({super.key});
  @override
  State<TemplateScreen> createState() => _TemplateScreenState();
}

enum _Shelf { all, favorites, recent }

class _TemplateScreenState extends State<TemplateScreen> {
  TemplateStore? store;
  String query = '';
  TemplateCategory? category;
  DesignFormat? format;
  _Shelf shelf = _Shelf.all;

  @override
  void initState() {
    super.initState();
    final root = ProjectServices.read(context)?.notifier?.environment;
    if (root == null) return;
    final loaded = TemplateStore(
      File('${root.projectsRoot.parent.path}/templates.json'),
    );
    loaded.load().then((_) {
      if (mounted) setState(() => store = loaded);
    });
  }

  List<DesignTemplate> _matches(String language) {
    final needle = query.trim().toLowerCase();
    final list = [
      for (final t in designTemplates)
        if ((category == null || t.category == category) &&
            (format == null || t.format == format) &&
            (needle.isEmpty || t.name(language).toLowerCase().contains(needle)))
          t,
    ];
    return switch (shelf) {
      _Shelf.all => list,
      _Shelf.favorites =>
        list.where((t) => store?.favorites.contains(t.id) ?? false).toList(),
      _Shelf.recent => [
        for (final id in store?.recents ?? const <String>[])
          ...list.where((t) => t.id == id),
      ],
    };
  }

  Future<void> _change(Future<void> Function(TemplateStore) action) async {
    final current = store;
    if (current == null) return;
    try {
      await action(current);
    } on Object catch (error) {
      debugPrint('Lumora: template preference: ${error.runtimeType}');
    }
    if (mounted) setState(() {});
  }

  Future<void> _detail(DesignTemplate template) async {
    final c = AppLocalizations.of(context)!;
    final language = Localizations.localeOf(context).languageCode;
    final size = template.format.size;
    final use = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(ctx).height * .45,
                ),
                child: TemplatePreview(template: template),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              template.name(language),
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
            Text(
              '${categoryName(template.category, c)} · '
              '${size.width.toInt()} × ${size.height.toInt()}',
            ),
            Text(c.designTemplateBrand),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(c.designUseTemplate),
            ),
            if (store != null)
              TextButton.icon(
                onPressed: () async {
                  await _change((s) => s.toggle(template.id));
                  refresh(() {});
                },
                icon: Icon(
                  store!.favorites.contains(template.id)
                      ? Icons.favorite
                      : Icons.favorite_border,
                ),
                label: Text(
                  store!.favorites.contains(template.id)
                      ? c.removeFavorite
                      : c.addFavorite,
                ),
              ),
          ],
        ),
      ),
    );
    if (use != true || !mounted) return;
    await _change((s) => s.used(template.id));
    if (mounted) Navigator.pop(context, template);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppLocalizations.of(context)!;
    final language = Localizations.localeOf(context).languageCode;
    final matches = _matches(language);
    Widget chips(List<Widget> children) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(spacing: 8, children: children),
    );
    return Scaffold(
      appBar: AppBar(title: Text(c.designTemplates)),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: TextField(
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        labelText: c.designSearchTemplates,
                      ),
                      onChanged: (v) => setState(() => query = v),
                    ),
                  ),
                  chips([
                    for (final (value, label) in [
                      (_Shelf.all, c.designAll),
                      (_Shelf.favorites, c.designFavorites),
                      (_Shelf.recent, c.designRecent),
                    ])
                      ChoiceChip(
                        label: Text(label),
                        selected: shelf == value,
                        onSelected: (_) => setState(() => shelf = value),
                      ),
                  ]),
                  chips([
                    for (final value in TemplateCategory.values)
                      FilterChip(
                        label: Text(categoryName(value, c)),
                        selected: category == value,
                        onSelected: (on) =>
                            setState(() => category = on ? value : null),
                      ),
                  ]),
                  chips([
                    for (final value in {
                      for (final t in designTemplates) t.format,
                    })
                      FilterChip(
                        label: Text(formatName(value, c)),
                        selected: format == value,
                        onSelected: (on) =>
                            setState(() => format = on ? value : null),
                      ),
                  ]),
                  if (matches.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(c.designNoTemplates),
                    ),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(12),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 220,
                  mainAxisExtent: 260,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: matches.length,
                itemBuilder: (context, i) {
                  final template = matches[i];
                  return Semantics(
                    button: true,
                    label: template.name(language),
                    excludeSemantics: true,
                    onTap: () => _detail(template),
                    child: InkWell(
                      onTap: () => _detail(template),
                      child: Column(
                        children: [
                          Expanded(
                            child: ColoredBox(
                              color: LumoraEditorColors.canvas(
                                Theme.of(context).brightness,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Center(
                                  child: TemplatePreview(template: template),
                                ),
                              ),
                            ),
                          ),
                          Text(
                            template.name(language),
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

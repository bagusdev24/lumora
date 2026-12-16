import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/media/media_model.dart';
import 'package:lumora/processing/adjustments.dart';
import 'package:lumora/product/product_edit.dart';
import 'package:lumora/product/product_mask.dart';
import 'package:lumora/product/product_mask_store.dart';
import 'package:lumora/product/product_segmentation.dart';
import 'package:lumora/product/product_templates.dart';
import 'package:lumora/projects/project_model.dart';
import 'package:lumora/projects/project_store.dart';
import 'package:lumora/workspace/edit_state.dart';

const _info = ProjectSource(
  format: ImageFormat.png,
  byteSize: 5,
  width: 64,
  height: 48,
);

MaskDocument _mask() => MaskDocument(initialCoverage()).apply(
  MaskStroke(
    mode: MaskBrushMode.erase,
    points: const [MaskPoint(0.1, 0.1), MaskPoint(0.3, 0.2)],
    radius: 0.1,
    hardness: 0.5,
  ),
);

void main() {
  late Directory root;
  late ProjectStore store;
  late ProductMaskStore masks;

  setUp(() {
    root = Directory.systemTemp.createTempSync('lumora_product_projects');
    store = ProjectStore(Directory('${root.path}/projects'));
    masks = ProductMaskStore(store.root);
  });
  tearDown(() => root.deleteSync(recursive: true));

  File sessionCopy([String name = 'session.media']) =>
      File('${root.path}/$name')..writeAsStringSync('image');

  final edit = ProductEdit.initial
      .applyTemplate(productTemplates[2])
      .copyWith(
        adjustments: Adjustments.neutral.withValue(Adjustment.contrast, 12),
      );

  Future<Project> create() => store.createProduct(
    sourceFile: sessionCopy(),
    source: _info,
    title: 'Perfume',
    edit: edit,
    mask: _mask(),
    initialization: MaskInitialization.sourceAlpha,
  );

  test('a product project restores its studio, edit, and mask', () async {
    final project = await create();
    expect(project.studio, ProjectStudio.product);
    final restored = (await ProjectStore(store.root).loadAll()).projects.single;
    expect(restored.studio, ProjectStudio.product);
    final product = restored.product!;
    expect(product.edit, edit);
    expect(product.initialization, MaskInitialization.sourceAlpha);
    final mask = await masks.readDocument(project.id, product.maskFile);
    expect(mask.render(20, 15), _mask().render(20, 15));
    final json =
        jsonDecode(store.manifestFile(project.id).readAsStringSync()) as Map;
    expect(json['schemaVersion'], 2);
    expect(json['studio'], 'product');
  });

  test('photo manifests keep schema 1 and the previous layout', () async {
    final photo = await store.create(
      sourceFile: sessionCopy('photo.media'),
      source: _info,
      title: 'Glacier',
      edit: const EditState(),
    );
    final json =
        jsonDecode(store.manifestFile(photo.id).readAsStringSync()) as Map;
    expect(json['schemaVersion'], 1);
    expect(json['studio'], 'photo');
    expect(json.containsKey('product'), isFalse);
    final scan = await store.loadAll();
    expect(scan.projects.single.studio, ProjectStudio.photo);
  });

  test('a schema 1 manifest cannot claim the product studio', () async {
    final project = await create();
    final file = store.manifestFile(project.id);
    final data = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    data['schemaVersion'] = 1;
    final damaged = jsonEncode(data);
    file.writeAsStringSync(damaged);
    final scan = await store.loadAll();
    expect(scan.damaged.single.reason, ProjectDamage.invalid);
    expect(file.readAsStringSync(), damaged);
  });

  test('a corrupt product section is reported and never rewritten', () async {
    final project = await create();
    final file = store.manifestFile(project.id);
    final data = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    (data['product'] as Map)['mask'] = {'file': '../escape.lmsk', 'format': 2};
    final damaged = jsonEncode(data);
    file.writeAsStringSync(damaged);
    final scan = await store.loadAll();
    expect(scan.damaged.single.reason, ProjectDamage.invalid);
    expect(file.readAsStringSync(), damaged);
  });

  test('a duplicate owns independent mask and background files', () async {
    var project = await create();
    final background = 'background-${ProjectStore.newId()}.media';
    File('${store.projectDir(project.id).path}/$background')
        .writeAsBytesSync(Uint8List.fromList([1, 2, 3]));
    project = project.withProduct(
      project.product!.copyWith(
        edit: edit.copyWith(
          background: ProductBackgroundSpec.image(background),
        ),
      ),
    );
    await store.save(project);

    final copy = await store.duplicate(project, 'Copy');
    expect(copy.product, project.product);
    final copyDir = store.projectDir(copy.id).path;
    final maskCopy = File('$copyDir/${copy.product!.maskFile}');
    final backgroundCopy = File('$copyDir/$background');
    expect(maskCopy.existsSync(), isTrue);
    expect(backgroundCopy.readAsBytesSync(), [1, 2, 3]);

    final next = await masks.writeDocument(
      copy.id,
      MaskDocument(initialCoverage()),
    );
    await masks.removeUnreferenced(copy.id, keep: {next});
    backgroundCopy.deleteSync();
    final original = await masks.readDocument(
      project.id,
      project.product!.maskFile,
    );
    expect(original.render(20, 15), _mask().render(20, 15));
    expect(
      File('${store.projectDir(project.id).path}/$background').existsSync(),
      isTrue,
    );
  });

  test('an interrupted creation leaves no product project behind', () async {
    final source = sessionCopy();
    await expectLater(
      store.createProduct(
        sourceFile: File('${root.path}/missing.media'),
        source: _info,
        title: 'Broken',
        edit: edit,
        mask: _mask(),
        initialization: MaskInitialization.fullCoverage,
      ),
      throwsA(isA<FileSystemException>()),
    );
    expect(source.existsSync(), isTrue);
    final scan = await store.loadAll();
    expect(scan.projects, isEmpty);
    expect(store.root.listSync(), isEmpty);
  });
}

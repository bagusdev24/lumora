// Host-only Campaign Studio profile: generation, thumbnails, disk use,
// sequential export, ZIP, cancellation, recovery, and repeated cycles.
//   flutter test tool/profile_campaign.dart
// JPEG inputs are made with macOS `sips`; without it those rows are skipped.
// Timings and RSS are of the desktop test engine. They say nothing about
// Android devices.
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/campaign/campaign_export.dart';
import 'package:lumora/campaign/campaign_generator.dart';
import 'package:lumora/campaign/campaign_model.dart';
import 'package:lumora/campaign/campaign_plan.dart';
import 'package:lumora/campaign/campaign_queue.dart';
import 'package:lumora/campaign/campaign_store.dart';
import 'package:lumora/design/design_document.dart';
import 'package:lumora/export/export_platform.dart';
import 'package:lumora/projects/project_library.dart';
import 'package:lumora/projects/project_store.dart';

String _mb(num bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);
String _ms(Duration d) => '${d.inMilliseconds} ms';

/// A busy picture: stripes, circles and, when [alpha], a transparent field.
Future<Uint8List> _png(int w, int h, int seed, {bool alpha = false}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final random = math.Random(seed);
  if (!alpha) {
    canvas.drawColor(const ui.Color(0xfff4f1ec), ui.BlendMode.src);
  }
  for (var i = 0; i < 400; i++) {
    canvas.drawCircle(
      ui.Offset(random.nextDouble() * w, random.nextDouble() * h),
      8 + random.nextDouble() * w / 12,
      ui.Paint()
        ..color = ui.Color(
          (alpha ? 0x80000000 : 0xff000000) | random.nextInt(0xffffff),
        ),
    );
  }
  final image = await recorder.endRecording().toImage(w, h);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

/// JPEG bytes via macOS `sips`, or null when unavailable.
Future<Uint8List?> _jpeg(Directory temp, int w, int h, int seed) async {
  final png = File('${temp.path}/in-$seed.png');
  final jpg = File('${temp.path}/out-$seed.jpg');
  await png.writeAsBytes(await _png(w, h, seed));
  try {
    final r = await Process.run('sips', [
      '-s',
      'format',
      'jpeg',
      '-s',
      'formatOptions',
      '85',
      png.path,
      '--out',
      jpg.path,
    ]);
    if (r.exitCode != 0 || !jpg.existsSync()) return null;
  } on ProcessException {
    return null;
  }
  final bytes = await jpg.readAsBytes();
  await png.delete();
  await jpg.delete();
  return bytes;
}

/// Samples process RSS while [body] runs.
Future<(T, int)> _peak<T>(Future<T> Function() body) async {
  var peak = ProcessInfo.currentRss;
  final timer = Timer.periodic(const Duration(milliseconds: 5), (_) {
    peak = math.max(peak, ProcessInfo.currentRss);
  });
  try {
    final result = await body();
    return (result, math.max(peak, ProcessInfo.currentRss));
  } finally {
    timer.cancel();
  }
}

int _size(Directory dir) => dir.existsSync()
    ? dir
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()
          .fold(0, (sum, f) => sum + f.lengthSync())
    : 0;

const _formats = [
  CampaignFormat(DesignFormat.post),
  CampaignFormat(DesignFormat.story),
  CampaignFormat(DesignFormat.landscape),
  CampaignFormat(DesignFormat.portrait),
  CampaignFormat(DesignFormat.marketplace),
];

class _Env {
  _Env(this.root)
    : library = ProjectLibrary.withStore(
        ProjectStore(Directory('${root.path}/projects')),
        exportsDir: Directory('${root.path}/exports'),
      ),
      store = CampaignStore(Directory('${root.path}/campaigns'));
  final Directory root;
  final ProjectLibrary library;
  final CampaignStore store;
  Directory get exports => Directory('${root.path}/exports');
  Directory get projects => Directory('${root.path}/projects');
}

void main() {
  test('campaign profile', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final temp = Directory.systemTemp.createTempSync('lumora_campaign_bench');
    addTearDown(() => temp.deleteSync(recursive: true));
    final env = _Env(temp);
    await env.library.load();

    // Inputs, made once. Product photos are 2400 × 3000 like a phone crop;
    // the large transparent PNG is 4000 × 5000 (20 MP, under the 24 MP cap).
    final watch = Stopwatch()..start();
    final jpeg = await _jpeg(temp, 2400, 3000, 1);
    final png = await _png(2400, 3000, 2);
    final bigPng = await _png(4000, 5000, 3, alpha: true);
    // ignore: avoid_print
    print(
      'inputs made in ${_ms(watch.elapsed)}: '
      'JPEG ${jpeg == null ? 'unavailable' : '${_mb(jpeg.length)} MB'}, '
      'PNG ${_mb(png.length)} MB, transparent PNG ${_mb(bigPng.length)} MB',
    );
    // ignore: avoid_print
    print('baseline RSS ${_mb(ProcessInfo.currentRss)} MB');

    Future<void> workload(
      String name,
      int products,
      int formats,
      List<Uint8List?> images, {
      bool export = true,
      bool zip = true,
    }) async {
      final inputs = images.whereType<Uint8List>().toList();
      if (inputs.isEmpty) {
        // ignore: avoid_print
        print('$name: skipped (no input)');
        return;
      }
      final rssBefore = ProcessInfo.currentRss;
      final setup = Stopwatch()..start();
      var setupPeak = ProcessInfo.currentRss;
      final sampler = Timer.periodic(const Duration(milliseconds: 5), (_) {
        setupPeak = math.max(setupPeak, ProcessInfo.currentRss);
      });
      var c = await env.store.create(CampaignBrief(name: name));
      final vault = env.store.vault(c.id);
      final list = <CampaignProduct>[];
      for (var i = 0; i < products; i++) {
        final ref = await vault.adoptBytes(inputs[i % inputs.length]);
        // The photo picker hands over a preview with the file.
        (await vault.preview(ref)).dispose();
        list.add(
          CampaignProduct(
            id: ProjectStore.newId(),
            name: 'Product $i with a longer name',
            price: 125000 + i * 1000,
            salePrice: 99000 + i * 1000,
            image: ref,
          ),
        );
      }
      c = await env.store.save(
        c.copyWith(
          products: list,
          packs: ['launch'],
          formats: _formats.take(formats).toList(),
        ),
      );
      // Original plus preview, as the session counts them.
      final sizes = {
        for (final r in c.assetRefs)
          r:
              await vault.file(r).length() +
              (vault.previewFile(r).existsSync()
                  ? await vault.previewFile(r).length()
                  : 0),
      };
      final plan = planCampaign(c, assetBytes: sizes);
      c = await env.store.save(plan.apply(c));
      setup.stop();
      sampler.cancel();

      final generator = CampaignGenerator(
        library: env.library,
        campaigns: env.store,
        exportsDir: env.exports,
        language: 'id',
      );
      final runner = CampaignRunner(
        c,
        save: env.store.save,
        worker: generator.call,
      );
      final projectsBefore = _size(env.projects);
      final gen = Stopwatch()..start();
      final (_, genPeak) = await _peak(runner.start);
      gen.stop();
      c = runner.campaign;
      final done = c.count(ItemState.done);
      final projectBytes = _size(env.projects) - projectsBefore;
      final imageBytes = c.items
          .where((i) => i.state == ItemState.done)
          .map((i) => sizes[c.product(i.product)!.image]!)
          .fold(0, (a, b) => a + b);
      final overhead = done == 0 ? 0 : (projectBytes - imageBytes) ~/ done;
      // ignore: avoid_print
      print(
        '$name: ${c.items.length} designs, $done done, '
        '${c.count(ItemState.failed)} failed. setup with previews '
        '${_ms(setup.elapsed)} (RSS peak ${_mb(setupPeak)} MB), '
        'generate ${_ms(gen.elapsed)} '
        '(${done == 0 ? '-' : gen.elapsedMilliseconds ~/ done} ms/design), '
        'RSS peak ${_mb(genPeak)} MB (start ${_mb(rssBefore)}). '
        'Disk ${_mb(projectBytes)} MB = images+previews ${_mb(imageBytes)} MB + '
        '${(overhead / 1024).toStringAsFixed(0)} KiB/design overhead '
        '(plan estimate ${_mb(plan.estimatedBytes)} MB, '
        'reserve ${designOverheadBytes ~/ 1024} KiB/design)',
      );
      expect(overhead, lessThanOrEqualTo(designOverheadBytes));
      expect(plan.estimatedBytes, greaterThanOrEqualTo(projectBytes));

      if (export) {
        final ex = Stopwatch()..start();
        final (run, exPeak) = await _peak(
          () => exportCampaignDesigns(
            campaign: c,
            items: c.items,
            library: env.library,
            platform: const HostExportPlatform(),
            exportsDir: env.exports,
          ),
        );
        ex.stop();
        var zipText = '';
        if (zip) {
          final z = Stopwatch()..start();
          final (archive, zipPeak) = await _peak(
            () => zipCampaignExport(run, platform: const HostExportPlatform()),
          );
          z.stop();
          zipText =
              ', ZIP ${_mb(await archive.length())} MB in ${_ms(z.elapsed)} '
              '(RSS peak ${_mb(zipPeak)} MB)';
        }
        // ignore: avoid_print
        print(
          '$name export: ${run.outputs.length} PNG, '
          '${run.failures.length} failed, ${_mb(run.bytes)} MB in '
          '${_ms(ex.elapsed)} (${run.outputs.isEmpty ? '-' : ex.elapsedMilliseconds ~/ run.outputs.length} ms/file), '
          'RSS peak ${_mb(exPeak)} MB$zipText',
        );
      }
      // ignore: avoid_print
      print('$name: RSS after ${_mb(ProcessInfo.currentRss)} MB');
    }

    await workload('1x3 JPEG', 1, 3, [jpeg]);
    await workload('5x3 PNG', 5, 3, [png]);
    await workload('10x5 JPEG+PNG', 10, 5, [jpeg, png]);
    await workload('20x3 mixed', 20, 3, [jpeg, png, bigPng], zip: false);
    await workload('3x3 transparent 20 MP PNG', 3, 3, [bigPng]);

    // Cancellation: time from cancel() until the queue stops.
    {
      var c = await env.store.create(CampaignBrief(name: 'cancel'));
      final ref = await env.store.vault(c.id).adoptBytes(png);
      c = await env.store.save(
        c.copyWith(
          products: [
            for (var i = 0; i < 6; i++)
              CampaignProduct(
                id: ProjectStore.newId(),
                name: 'P$i',
                price: 1000,
                image: ref,
              ),
          ],
          packs: ['launch'],
          formats: _formats.take(3).toList(),
        ),
      );
      c = await env.store.save(planCampaign(c, assetBytes: const {}).apply(c));
      late CampaignRunner runner;
      var asked = false;
      runner = CampaignRunner(
        c,
        save: (x) async {
          final saved = await env.store.save(x);
          if (saved.count(ItemState.done) == 2 && !asked) {
            asked = true;
            runner.cancel();
            cancelAt = DateTime.now();
          }
          return saved;
        },
        worker: CampaignGenerator(
          library: env.library,
          campaigns: env.store,
          exportsDir: env.exports,
          language: 'id',
        ).call,
      );
      await runner.start();
      final latency = DateTime.now().difference(cancelAt!);
      // ignore: avoid_print
      print(
        'cancel: stopped ${_ms(latency)} after cancel with '
        '${runner.campaign.count(ItemState.done)} of '
        '${runner.campaign.items.length} done, job ${runner.campaign.job.name}',
      );
    }

    // Recovery: reading every campaign, reconciling interrupted work.
    {
      final r = Stopwatch()..start();
      final scan = await CampaignStore(env.store.root).loadAll();
      r.stop();
      // ignore: avoid_print
      print(
        'load: ${scan.campaigns.length} campaigns in ${_ms(r.elapsed)}, '
        '${scan.damaged.length} damaged',
      );
    }

    // Repeated cycles: generate, export, delete campaign and projects.
    for (var cycle = 1; cycle <= 3; cycle++) {
      final ids = env.library.projects.map((p) => p.id).toSet();
      await workload('cycle $cycle 5x3 PNG', 5, 3, [png], zip: false);
      for (final p in [...env.library.projects]) {
        if (!ids.contains(p.id)) await env.library.delete(p.id);
      }
      final scan = await env.store.loadAll();
      for (final c in scan.campaigns) {
        if (c.name.startsWith('cycle')) await env.store.delete(c.id);
      }
      if (env.exports.existsSync()) env.exports.deleteSync(recursive: true);
      // ignore: avoid_print
      print('cycle $cycle cleaned: RSS ${_mb(ProcessInfo.currentRss)} MB');
    }
    // ignore: avoid_print
    print('max RSS of the run ${_mb(ProcessInfo.maxRss)} MB');
  }, timeout: const Timeout(Duration(minutes: 30)));
}

DateTime? cancelAt;

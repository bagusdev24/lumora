/// Versioned, local project manifests.
///
/// A project stores compact edit parameters and an immutable snapshot of the
/// applied look's executable values, never only a preset ID, so a project
/// renders the same after presets are renamed, edited, or deleted. Parsing
/// treats manifests as untrusted input: every value is type- and range-checked.
library;

import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../design/design_asset.dart' show isAssetRef;
import '../design/design_document.dart';
import '../export/export_format.dart';
import '../media/media_model.dart';
import '../processing/adjustments.dart';
import '../processing/preset_definitions.dart';
import '../product/product_edit.dart';
import '../product/product_mask_store.dart';
import '../product/product_segmentation.dart';
import '../video/video_project.dart';
import '../workspace/edit_state.dart';
import '../workspace/image_geometry.dart';

/// Newest manifest schema this version reads. Photo projects are still written
/// as schema 1, so earlier app versions keep opening them; schema 2 adds the
/// product studio. Schema 3 stores layered social designs.
/// Schema 5 keeps Social images as files next to the manifest.
/// Schema 6 adds video projects, which have no source image.
const projectSchemaVersion = videoSchemaVersion;
const videoSchemaVersion = 6;
const designFileSchemaVersion = 5;
const designSchemaVersion = 3;

/// Social pages using anything the first release would drop or reject.
const designExtendedSchemaVersion = 4;
const photoSchemaVersion = 1;
const productSchemaVersion = 2;

enum ProjectStudio { photo, product, social, video }

/// Fixed name of the project-owned source copy inside a project directory.
const projectSourceFile = 'source.media';

final _idPattern = RegExp(r'^[0-9a-f]{32}$');

bool isProjectId(String value) => _idPattern.hasMatch(value);

/// Metadata of the project-owned source copy.
@immutable
class ProjectSource {
  const ProjectSource({
    required this.format,
    required this.byteSize,
    required this.width,
    required this.height,
    this.exifOrientation,
  });

  factory ProjectSource.of(SourceMedia media) => ProjectSource(
    format: media.format,
    byteSize: media.byteSize,
    width: media.pixelWidth,
    height: media.pixelHeight,
    exifOrientation: media.exifOrientation,
  );

  final ImageFormat format;
  final int byteSize;

  /// Oriented (display) dimensions.
  final int width;
  final int height;
  final int? exifOrientation;

  Size get size => Size(width.toDouble(), height.toDouble());

  Map<String, Object?> toJson() => {
    'file': projectSourceFile,
    'format': format.name,
    'byteSize': byteSize,
    'width': width,
    'height': height,
    'exifOrientation': ?exifOrientation,
  };

  static ProjectSource fromJson(Object? data) {
    final map = _map(data, 'source');
    if (map['file'] != projectSourceFile) {
      throw const FormatException('Unexpected source file');
    }
    final orientation = map['exifOrientation'];
    return ProjectSource(
      format: _enum(ImageFormat.values, map['format']),
      byteSize: _int(map['byteSize'], 1, 1 << 40),
      width: _int(map['width'], 1, 1 << 20),
      height: _int(map['height'], 1, 1 << 20),
      exifOrientation: orientation == null ? null : _int(orientation, 1, 8),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ProjectSource &&
      other.format == format &&
      other.byteSize == byteSize &&
      other.width == width &&
      other.height == height &&
      other.exifOrientation == exifOrientation;

  @override
  int get hashCode =>
      Object.hash(format, byteSize, width, height, exifOrientation);
}

/// One completed export. Records describe what was produced; the output itself
/// may have moved or been deleted outside the app.
@immutable
class ExportRecord {
  const ExportRecord({
    required this.at,
    required this.format,
    required this.width,
    required this.height,
    required this.byteSize,
    this.savedToGallery = false,
  });

  final DateTime at;
  final ExportFormat format;
  final int width;
  final int height;
  final int byteSize;
  final bool savedToGallery;

  ExportRecord markSaved() => ExportRecord(
    at: at,
    format: format,
    width: width,
    height: height,
    byteSize: byteSize,
    savedToGallery: true,
  );

  Map<String, Object?> toJson() => {
    'at': at.toUtc().toIso8601String(),
    'format': format.name,
    'width': width,
    'height': height,
    'byteSize': byteSize,
    'savedToGallery': savedToGallery,
  };

  static ExportRecord fromJson(Object? data) {
    final map = _map(data, 'export');
    return ExportRecord(
      at: _date(map['at']),
      format: _enum(ExportFormat.values, map['format']),
      width: _int(map['width'], 1, 1 << 20),
      height: _int(map['height'], 1, 1 << 20),
      byteSize: _int(map['byteSize'], 1, 1 << 40),
      savedToGallery: _bool(map['savedToGallery']),
    );
  }
}

/// Product Studio state stored next to the source: the committed edit and a
/// reference to the current mask revision inside the project directory.
@immutable
class ProductProjectData {
  const ProductProjectData({
    required this.edit,
    required this.maskFile,
    required this.initialization,
  });

  /// Mask document format written by [ProductMaskStore.writeDocument].
  static const maskFormat = 2;

  final ProductEdit edit;
  final String maskFile;
  final MaskInitialization initialization;

  /// Project-owned files this state references, besides the source.
  Set<String> get files => {maskFile, ?edit.background.imageFile};

  ProductProjectData copyWith({ProductEdit? edit, String? maskFile}) =>
      ProductProjectData(
        edit: edit ?? this.edit,
        maskFile: maskFile ?? this.maskFile,
        initialization: initialization,
      );

  Map<String, Object?> toJson() => {
    'edit': edit.toJson(),
    'mask': {'file': maskFile, 'format': maskFormat},
    'initialization': initialization.name,
  };

  static ProductProjectData fromJson(Object? data) {
    final map = _map(data, 'product');
    final mask = _map(map['mask'], 'mask');
    final file = mask['file'];
    if (file is! String ||
        !ProductMaskStore.isMaskFileName(file) ||
        mask['format'] != maskFormat) {
      throw const FormatException('Invalid mask reference');
    }
    return ProductProjectData(
      edit: ProductEdit.fromJson(map['edit']),
      maskFile: file,
      initialization: _enum(MaskInitialization.values, map['initialization']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ProductProjectData &&
      other.edit == edit &&
      other.maskFile == maskFile &&
      other.initialization == initialization;

  @override
  int get hashCode => Object.hash(edit, maskFile, initialization);
}

/// What the project library shows about a Social page, read without keeping
/// its layers or images in memory.
@immutable
class DesignOutline {
  const DesignOutline({
    required this.width,
    required this.height,
    required this.layers,
    required this.embedded,
  });
  DesignOutline.of(DesignDocument page)
    : width = page.size.width.round(),
      height = page.size.height.round(),
      layers = page.layers.length,
      embedded = page.assets.any((a) => !isAssetRef(a));
  final int width, height, layers;

  /// Images still inside the manifest (schema 3 or 4, not yet upgraded).
  final bool embedded;
}

@immutable
class Project {
  const Project({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    required ProjectSource source,
    required this.edit,
    this.exports = const [],
    this.product,
    this.design,
    DesignOutline? outline,
    // Public names, private fields: the outline is derived when a page is
    // set, and a video project has no source image.
    // ignore: prefer_initializing_formals
  }) : _outline = outline,
       // ignore: prefer_initializing_formals
       _source = source,
       video = null;

  const Project.video({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    required VideoProjectData this.video,
    this.exports = const [],
  }) : _source = null,
       _outline = null,
       edit = const EditState(),
       product = null,
       design = null;

  static const maxTitleLength = 60;
  static const maxExportRecords = 20;

  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;
  final ProjectSource? _source;

  /// The imported image. Video projects have none: check [studio] first.
  ProjectSource get source =>
      _source ?? (throw StateError('A video project has no source image'));
  final EditState edit;

  /// Present exactly for Video Studio projects.
  final VideoProjectData? video;

  /// Present exactly for Product Studio projects.
  final ProductProjectData? product;

  /// The whole page when loaded. The library keeps only [outline]; open a
  /// project through [ProjectLibrary.openDesign] to read it.
  final DesignDocument? design;
  final DesignOutline? _outline;

  /// Present exactly for Social projects.
  DesignOutline? get outline =>
      _outline ?? (design == null ? null : DesignOutline.of(design!));

  /// A copy that keeps only the outline of its page.
  Project withoutDesign() => design == null
      ? this
      : Project(
          id: id,
          title: title,
          createdAt: createdAt,
          updatedAt: updatedAt,
          source: source,
          edit: edit,
          exports: exports,
          outline: outline,
        );

  ProjectStudio get studio => video != null
      ? ProjectStudio.video
      : outline != null
      ? ProjectStudio.social
      : product == null
      ? ProjectStudio.photo
      : ProjectStudio.product;

  /// Newest first, at most [maxExportRecords].
  final List<ExportRecord> exports;

  DateTime? get lastExportedAt => exports.isEmpty ? null : exports.first.at;

  Project copyWith({
    String? title,
    DateTime? updatedAt,
    EditState? edit,
    List<ExportRecord>? exports,
    DesignDocument? design,
    VideoProjectData? video,
  }) => switch (video ?? this.video) {
    final video? => Project.video(
      id: id,
      title: title ?? this.title,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      video: video,
      exports: exports ?? this.exports,
    ),
    null => Project(
      id: id,
      title: title ?? this.title,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      source: source,
      edit: edit ?? this.edit,
      exports: exports ?? this.exports,
      product: product,
      design: design ?? this.design,
      outline: design == null ? _outline : null,
    ),
  };

  Project withProduct(ProductProjectData product) => Project(
    id: id,
    title: title,
    createdAt: createdAt,
    updatedAt: updatedAt,
    source: source,
    edit: edit,
    exports: exports,
    product: product,
  );

  Project withExport(ExportRecord record) => copyWith(
    exports: List.unmodifiable([record, ...exports].take(maxExportRecords)),
  );

  /// Metadata fields only, for updating a manifest whose page is not loaded.
  Map<String, Object?> toJsonWithoutDesign() => {
    'title': title,
    'updatedAt': updatedAt.toUtc().toIso8601String(),
    'exports': [for (final e in exports) e.toJson()],
  };

  /// Throws for a Social project whose page is not loaded: writing it would
  /// lose the page.
  Map<String, Object?> toJson() => {
    if (studio == ProjectStudio.social)
      'design': (design ?? (throw StateError('Design not loaded'))).toJson(),
    'schemaVersion': video != null
        ? videoSchemaVersion
        : design != null
        ? (design!.usesFiles
              ? designFileSchemaVersion
              : design!.extended
              ? designExtendedSchemaVersion
              : designSchemaVersion)
        : product == null
        ? photoSchemaVersion
        : productSchemaVersion,
    'id': id,
    'studio': studio.name,
    'title': title,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
    if (video case final video?)
      'video': video.toJson()
    else ...{
      'source': source.toJson(),
      'recipeVersion': imageEngineVersion,
      'edit': editStateToJson(edit),
    },
    'exports': [for (final e in exports) e.toJson()],
    if (product case final product?) 'product': product.toJson(),
  };

  /// Parses an untrusted manifest. Throws [FormatException]. With
  /// [outlineOnly], a Social page is checked but only its outline is kept, and
  /// embedded images are not decoded.
  static Project fromJson(Object? data, {bool outlineOnly = false}) {
    final map = _map(data, 'project');
    final schema = map['schemaVersion'];
    if (schema != photoSchemaVersion &&
        schema != productSchemaVersion &&
        schema != designSchemaVersion &&
        schema != designExtendedSchemaVersion &&
        schema != designFileSchemaVersion &&
        schema != videoSchemaVersion) {
      throw const FormatException('Unsupported schema version');
    }
    final studio = _enum(ProjectStudio.values, map['studio']);
    final isVideo = studio == ProjectStudio.video;
    if (isVideo != (schema == videoSchemaVersion) ||
        isVideo != map.containsKey('video')) {
      throw const FormatException('Video schema mismatch');
    }
    final designSchema =
        schema == designSchemaVersion ||
        schema == designExtendedSchemaVersion ||
        schema == designFileSchemaVersion;
    if ((studio == ProjectStudio.social) != designSchema ||
        (studio == ProjectStudio.social) != map.containsKey('design')) {
      throw const FormatException('Design schema mismatch');
    }
    if (studio == ProjectStudio.product && schema != productSchemaVersion) {
      throw const FormatException('Unsupported studio');
    }
    if ((studio == ProjectStudio.product) != map.containsKey('product')) {
      throw const FormatException('Studio data mismatch');
    }
    if (!isVideo && map['recipeVersion'] != imageEngineVersion) {
      throw const FormatException('Unsupported recipe version');
    }
    final id = map['id'];
    if (id is! String || !isProjectId(id)) {
      throw const FormatException('Invalid project ID');
    }
    final title = map['title'];
    if (title is! String ||
        title.trim().isEmpty ||
        title.length > maxTitleLength) {
      throw const FormatException('Invalid title');
    }
    final exports = map['exports'] ?? const [];
    if (exports is! List || exports.length > maxExportRecords) {
      throw const FormatException('Invalid exports');
    }
    if (isVideo) {
      return Project.video(
        id: id,
        title: title,
        createdAt: _date(map['createdAt']),
        updatedAt: _date(map['updatedAt']),
        video: VideoProjectData.fromJson(map['video']),
        exports: List.unmodifiable(exports.map(ExportRecord.fromJson)),
      );
    }
    DesignDocument? page;
    if (studio == ProjectStudio.social) {
      page = outlineOnly
          ? readOutline(map['design'])
          : DesignDocument.fromJson(map['design']);
      // Earlier schemas only ever embedded images.
      if (page.usesFiles && schema != designFileSchemaVersion) {
        throw const FormatException('Asset files need schema 5');
      }
    }
    return Project(
      id: id,
      title: title,
      createdAt: _date(map['createdAt']),
      updatedAt: _date(map['updatedAt']),
      source: ProjectSource.fromJson(map['source']),
      edit: editStateFromJson(map['edit']),
      exports: List.unmodifiable(exports.map(ExportRecord.fromJson)),
      design: outlineOnly ? null : page,
      outline: outlineOnly && page != null ? DesignOutline.of(page) : null,
      product: studio == ProjectStudio.product
          ? ProductProjectData.fromJson(map['product'])
          : null,
    );
  }
}

Map<String, Object?> editStateToJson(EditState edit) {
  final g = edit.geometry;
  final look = edit.look;
  return {
    'geometry': {
      'quarterTurns': g.quarterTurns,
      'flipHorizontal': g.flipHorizontal,
      'crop': [g.crop.left, g.crop.top, g.crop.right, g.crop.bottom],
      'aspect': g.aspect.name,
      'aspectTurned': g.aspectTurned,
    },
    'look': look == null
        ? null
        : {
            'id': look.id,
            'intensity': look.intensity,
            'adjustments': look.adjustments.toJson(),
          },
    'manual': edit.manual.toJson(),
  };
}

EditState editStateFromJson(Object? data) {
  final map = _map(data, 'edit');
  final g = _map(map['geometry'], 'geometry');
  final crop = g['crop'];
  if (crop is! List || crop.length != 4) {
    throw const FormatException('Invalid crop');
  }
  final c = [for (final v in crop) _double(v, 0, 1)];
  if (c[2] - c[0] <= 0 || c[3] - c[1] <= 0) {
    throw const FormatException('Empty crop');
  }
  final geometry = ImageGeometry(
    quarterTurns: _int(g['quarterTurns'], 0, 3),
    flipHorizontal: _bool(g['flipHorizontal']),
    crop: Rect.fromLTRB(c[0], c[1], c[2], c[3]),
    aspect: _enum(CropAspect.values, g['aspect']),
    aspectTurned: _bool(g['aspectTurned']),
  );
  AppliedLook? look;
  final lookData = map['look'];
  if (lookData != null) {
    final l = _map(lookData, 'look');
    final id = l['id'];
    if (id is! String ||
        id.length > 80 ||
        !RegExp(r'^(preset|custom):[A-Za-z0-9]+$').hasMatch(id)) {
      throw const FormatException('Invalid look ID');
    }
    look = AppliedLook(
      id: id,
      adjustments: Adjustments.fromJson(l['adjustments']),
      intensity: _double(l['intensity'], 0, 1),
    );
  }
  return EditState(
    geometry: geometry,
    look: look,
    manual: Adjustments.fromJson(map['manual'] ?? const {}),
  );
}

Map<String, Object?> _map(Object? value, String name) {
  if (value is! Map) throw FormatException('Invalid $name');
  return value.cast<String, Object?>();
}

int _int(Object? value, int min, int max) {
  if (value is! int || value < min || value > max) {
    throw const FormatException('Invalid integer');
  }
  return value;
}

double _double(Object? value, double min, double max) {
  if (value is! num) throw const FormatException('Invalid number');
  final v = value.toDouble();
  if (!v.isFinite || v < min || v > max) {
    throw const FormatException('Number out of range');
  }
  return v;
}

bool _bool(Object? value) {
  if (value is! bool) throw const FormatException('Invalid flag');
  return value;
}

T _enum<T extends Enum>(List<T> values, Object? name) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  throw const FormatException('Unknown value');
}

DateTime _date(Object? value) {
  if (value is! String) throw const FormatException('Invalid date');
  final parsed = DateTime.tryParse(value);
  if (parsed == null) throw const FormatException('Invalid date');
  return parsed.toUtc();
}

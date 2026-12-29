/// Figures, charts, maps, timelines and documents.
///
/// Every figure keeps its source description, caption and credit next to the
/// drawing, and structured data (chart series, diagram nodes, timeline entries)
/// is repeated as readable text so a student never depends on the picture
/// alone. Asset images are drawn as an explicit placeholder until a release
/// download supplies the bytes; the description stays readable either way.
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/app_context.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/digits.dart';
import '../../../../core/utils/parse.dart';
import '../../../../shared/widgets/content_text.dart';
import '../../domain/study_blocks.dart';
import '../asset_scope.dart';
import 'study_block_view.dart';

double? _numberOrNull(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return parseLooseNumber(value);
  return null;
}

String _numberText(double? value) {
  if (value == null) return '—';
  if (value == value.roundToDouble() && value.abs() < 1e15) {
    return value.toInt().toString();
  }
  return value
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

String _plainListLabel(Object? value) => richPlainText(value).trim();

/// The visible half of an asset block: the frame that says an image is not on
/// the device yet, rather than silently leaving an empty gap.
class FigureAssetBox extends StatelessWidget {
  const FigureAssetBox({
    super.key,
    required this.assetId,
    required this.label,
    this.compact = false,
  });

  final String assetId;
  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final File? file = LibraryAssetScope.fileOf(context, assetId);
    if (file == null) return _placeholder(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.input),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: compact ? 180 : 280),
        child: Image.file(
          file,
          fit: BoxFit.contain,
          width: double.infinity,
          errorBuilder: (BuildContext context, Object error, StackTrace? _) =>
              _placeholder(context),
        ),
      ),
    );
  }

  Widget _placeholder(BuildContext context) {
    final TextStyle? muted = context.text.bodySmall?.copyWith(
      color: context.scheme.onSurfaceVariant,
      height: 1.5,
    );
    return Container(
      padding: EdgeInsets.all(compact ? AppSpacing.xs : AppSpacing.sm),
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadii.input),
        border: Border.all(color: context.scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.image_outlined,
                size: 18,
                color: context.scheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  label,
                  style: context.text.labelMedium?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(context.l10n.blockImageUnavailableHint, style: muted),
          if (assetId.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              assetId,
              textDirection: TextDirection.ltr,
              style: muted?.copyWith(fontFamily: 'monospace'),
            ),
          ],
        ],
      ),
    );
  }
}

/// One image with the contract around it: purpose, accessible description,
/// caption, credit, long description and labelled points.
class FigureImage extends StatelessWidget {
  const FigureImage({
    super.key,
    required this.assetId,
    required this.alt,
    this.caption,
    this.credit,
    this.purpose = '',
    this.longDescription,
    this.hotspots = const <Map<String, Object?>>[],
    this.compact = false,
  });

  final String assetId;
  final String alt;
  final String? caption;
  final String? credit;
  final String purpose;
  final Object? longDescription;
  final List<Map<String, Object?>> hotspots;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final TextStyle? muted = context.text.bodySmall?.copyWith(
      color: context.scheme.onSurfaceVariant,
      height: 1.5,
    );
    final String description = _plainListLabel(longDescription);
    final String purposeLabel = _purposeLabel(context, purpose);
    return Container(
      padding: EdgeInsets.all(compact ? AppSpacing.xs : AppSpacing.sm),
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadii.input),
        border: Border.all(color: context.scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (purposeLabel.isNotEmpty) ...<Widget>[
            Text(
              purposeLabel,
              style: context.text.labelSmall?.copyWith(
                color: context.scheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
          ],
          FigureAssetBox(
            assetId: assetId,
            label: context.l10n.blockImageUnavailable,
            compact: compact,
          ),
          if (alt.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            ContentText(alt.trim(), style: muted),
          ],
          if (caption != null && caption!.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            ContentText(caption!.trim(), style: muted),
          ],
          if (credit != null && credit!.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            ContentText(credit!.trim(), style: muted),
          ],
          if (description.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            _FigureLabel(context.l10n.blockFigureDescription),
            RichContentText(longDescription, style: muted),
          ],
          if (hotspots.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            _FigureLabel(context.l10n.blockFigureHotspots),
            for (final Map<String, Object?> hotspot in hotspots)
              _HotspotLine(
                label: hotspot['label'],
                description: hotspot['description'],
                style: muted,
              ),
          ],
        ],
      ),
    );
  }
}

class _HotspotLine extends StatelessWidget {
  const _HotspotLine({
    required this.label,
    required this.description,
    required this.style,
  });

  final Object? label;
  final Object? description;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 18,
            child: Text(
              '\u2022',
              style: context.text.bodySmall?.copyWith(
                color: context.scheme.primary,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                RichContentText(label, style: style),
                if (_plainListLabel(description).isNotEmpty)
                  RichContentText(description, style: style),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A stack or a two-column grid of images. The grid falls back to one column
/// on narrow screens so captions never squeeze below a readable width.
class GalleryBlockView extends StatelessWidget {
  const GalleryBlockView({
    super.key,
    required this.data,
    required this.compact,
  });

  final Map<String, Object?> data;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final List<Map<String, Object?>> items = Parse.mapList(data['items']);
    final bool grid = Parse.string(data['presentation']) == 'grid';
    Widget item(Map<String, Object?> entry) {
      final String caption = _plainListLabel(entry['caption']);
      return FigureImage(
        assetId: Parse.string(entry['asset_id']),
        alt: Parse.string(entry['alt']),
        caption: caption.isEmpty ? null : caption,
        credit: Parse.stringOrNull(entry['credit']),
        purpose: Parse.string(entry['purpose']),
        longDescription: entry['long_description'],
        hotspots: Parse.mapList(entry['hotspots']),
        compact: compact,
      );
    }

    if (!grid) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (int index = 0; index < items.length; index += 1) ...<Widget>[
            if (index > 0) const SizedBox(height: AppSpacing.xs),
            item(items[index]),
          ],
        ],
      );
    }
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        const double gap = AppSpacing.xs;
        final bool oneColumn = constraints.maxWidth < 320;
        final double width = oneColumn
            ? constraints.maxWidth
            : (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: <Widget>[
            for (final Map<String, Object?> entry in items)
              SizedBox(width: width, child: item(entry)),
          ],
        );
      },
    );
  }
}

/// A diagram keeps its nodes and connections readable as text. An asset-backed
/// specialist figure falls back to the image frame with its description.
class DiagramBlockView extends StatelessWidget {
  const DiagramBlockView({
    super.key,
    required this.data,
    required this.compact,
  });

  final Map<String, Object?> data;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final String kind = Parse.string(data['kind']);
    final String representation = Parse.string(data['representation']);
    final String assetId = Parse.string(data['asset_id']);
    final String alt = Parse.string(data['alt']);
    final List<Map<String, Object?>> nodes = Parse.mapList(data['nodes']);
    final List<Map<String, Object?>> edges = Parse.mapList(data['edges']);
    if (representation == 'asset' && assetId.trim().isNotEmpty) {
      return FigureImage(
        assetId: assetId,
        alt: alt,
        caption: _plainListLabel(data['caption']).isEmpty
            ? null
            : _plainListLabel(data['caption']),
        purpose: 'figure',
        longDescription: data['long_description'],
        compact: compact,
      );
    }
    final Map<String, String> labels = <String, String>{
      for (final Map<String, Object?> node in nodes)
        Parse.string(node['id']): _plainListLabel(node['label']),
    };
    final TextStyle? muted = context.text.bodySmall?.copyWith(
      color: context.scheme.onSurfaceVariant,
      height: 1.5,
    );
    return Semantics(
      label: alt,
      child: Container(
        padding: EdgeInsets.all(compact ? AppSpacing.xs : AppSpacing.sm),
        decoration: BoxDecoration(
          color: context.scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(AppRadii.input),
          border: Border.all(color: context.scheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.account_tree_outlined,
                  size: 18,
                  color: context.scheme.primary,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  _diagramKindLabel(context, kind),
                  style: context.text.labelMedium?.copyWith(
                    color: context.scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (alt.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.xxs),
              ContentText(alt.trim(), style: muted),
            ],
            if (nodes.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              _FigureLabel(context.l10n.blockDiagramNodes),
              for (final Map<String, Object?> node in nodes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      SizedBox(
                        width: 18,
                        child: Text(
                          '\u2022',
                          style: muted?.copyWith(color: context.scheme.primary),
                        ),
                      ),
                      Expanded(
                        child: RichContentText(node['label'], style: muted),
                      ),
                    ],
                  ),
                ),
            ],
            if (edges.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              _FigureLabel(context.l10n.blockDiagramEdges),
              for (final Map<String, Object?> edge in edges)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: ContentText(_edgeText(edge, labels), style: muted),
                ),
            ],
            if (_plainListLabel(
              data['long_description'],
            ).isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              _FigureLabel(context.l10n.blockDiagramDescription),
              RichContentText(data['long_description'], style: muted),
            ],
          ],
        ),
      ),
    );
  }

  static String _edgeText(
    Map<String, Object?> edge,
    Map<String, String> labels,
  ) {
    final String fromId = Parse.string(edge['from']);
    final String toId = Parse.string(edge['to']);
    final String from = labels[fromId] ?? fromId;
    final String to = labels[toId] ?? toId;
    final String connector = Parse.string(edge['connector']);
    final String arrow = switch (Parse.string(edge['direction'])) {
      'both' => '\u2194',
      'none' => '\u2014',
      _ => connector == 'line' ? '\u2014' : '\u2192',
    };
    final String label = _plainListLabel(edge['label']);
    return label.isEmpty ? '$from $arrow $to' : '$from $arrow $to ($label)';
  }
}

class _SeriesPoint {
  const _SeriesPoint(this.x, this.y, this.label);

  final Object? x;
  final double? y;
  final String label;
}

class _ChartSeriesData {
  const _ChartSeriesData(this.label, this.points);

  final String label;
  final List<_SeriesPoint> points;

  String get plain => label.trim().isEmpty ? '—' : label.trim();
}

/// The shared, testable shape behind a chart: categories, per-series values and
/// the numeric bounds the painter needs. The table below the drawing is built
/// from the same shape, so the picture and the data can never disagree.
class _ChartData {
  _ChartData._({
    required this.kind,
    required this.series,
    required this.categories,
    required this.numericX,
    required this.xPositions,
    required this.yMin,
    required this.yMax,
    required this.logY,
    required this.xLabel,
    required this.yLabel,
    required this.yUnit,
  });

  factory _ChartData.from(Map<String, Object?> data) {
    final String kind = Parse.string(data['kind']);
    final List<_ChartSeriesData> series = <_ChartSeriesData>[
      for (final Map<String, Object?> entry in Parse.mapList(data['series']))
        _ChartSeriesData(_plainListLabel(entry['label']), <_SeriesPoint>[
          for (final Map<String, Object?> point in Parse.mapList(
            entry['points'],
          ))
            _SeriesPoint(
              point['x'],
              _numberOrNull(point['y']),
              Parse.string(point['label']),
            ),
        ]),
    ];
    final List<Map<String, Object?>> axes = Parse.mapList(data['axes']);
    final Map<String, Object?> xAxis = axes.isNotEmpty
        ? axes.first
        : const <String, Object?>{};
    final Map<String, Object?> yAxis = axes.length > 1
        ? axes[1]
        : const <String, Object?>{};
    final List<String> declared = <String>[
      for (final Object? value in Parse.list(xAxis['categories']))
        if (value is String && value.trim().isNotEmpty) value.trim(),
    ];
    final List<Object?> rawX = <Object?>[
      for (final _ChartSeriesData entry in series)
        for (final _SeriesPoint point in entry.points)
          if (point.x != null) point.x,
    ];
    final bool numericX =
        rawX.isNotEmpty && rawX.every((Object? value) => value is num);
    final List<String> categories = <String>[];
    if (numericX) {
      final List<double> values =
          rawX
              .map((Object? value) => (value! as num).toDouble())
              .toSet()
              .toList()
            ..sort();
      categories.addAll(values.map(_numberText));
    } else {
      for (final String label in declared) {
        if (!categories.contains(label)) categories.add(label);
      }
      for (final Object? value in rawX) {
        final String label = value is String ? value.trim() : '$value';
        if (label.isNotEmpty && !categories.contains(label)) {
          categories.add(label);
        }
      }
    }
    final List<double> positions = <double>[
      for (int index = 0; index < categories.length; index += 1)
        numericX ? double.parse(categories[index]) : index.toDouble(),
    ];
    double? minY;
    double? maxY;
    for (final _ChartSeriesData entry in series) {
      for (final _SeriesPoint point in entry.points) {
        final double? value = point.y;
        if (value == null) continue;
        minY = minY == null ? value : math.min(minY, value);
        maxY = maxY == null ? value : math.max(maxY, value);
      }
    }
    final double? dataMin = minY;
    final double? dataMax = maxY;
    final bool logY =
        Parse.string(yAxis['scale']) == 'log' && dataMin != null && dataMin > 0;
    double? axisMin = _numberOrNull(yAxis['min']);
    double? axisMax = _numberOrNull(yAxis['max']);
    if (logY) {
      double lower = math.log(dataMin) / math.ln10;
      double upper = math.log(dataMax ?? dataMin) / math.ln10;
      if (axisMin != null && axisMin > 0) lower = math.log(axisMin) / math.ln10;
      if (axisMax != null && axisMax > 0) upper = math.log(axisMax) / math.ln10;
      axisMin = lower;
      axisMax = upper;
    }
    axisMin ??= dataMin ?? 0;
    axisMax ??= dataMax ?? 1;
    if (axisMin == axisMax) {
      axisMin = axisMin - 0.5;
      axisMax = axisMax + 0.5;
    }
    return _ChartData._(
      kind: kind,
      series: series,
      categories: categories,
      numericX: numericX,
      xPositions: positions,
      yMin: axisMin,
      yMax: axisMax,
      logY: logY,
      xLabel: _plainListLabel(xAxis['label']),
      yLabel: _plainListLabel(yAxis['label']),
      yUnit: Parse.string(yAxis['unit']),
    );
  }

  final String kind;
  final List<_ChartSeriesData> series;
  final List<String> categories;
  final bool numericX;
  final List<double> xPositions;
  final double yMin;
  final double yMax;
  final bool logY;
  final String xLabel;
  final String yLabel;
  final String yUnit;

  bool get isPie => kind == 'pie';

  List<_SeriesPoint> get pieSlices => series.isEmpty
      ? const <_SeriesPoint>[]
      : series.first.points
            .where((_SeriesPoint point) => (point.y ?? 0) > 0)
            .toList(growable: false);

  bool get hasDrawing => isPie
      ? pieSlices.isNotEmpty
      : series.any((s) => s.points.any((p) => p.y != null));

  double position(double x) {
    if (categories.length <= 1) return 0;
    if (!numericX) return x / (categories.length - 1);
    final double min = xPositions.first;
    final double max = xPositions.last;
    if (max == min) return 0.5;
    return (x - min) / (max - min);
  }

  double positionAt(int index) => position(index.toDouble());

  double ratio(double y) {
    final double value = logY ? math.log(y) / math.ln10 : y;
    return ((value - yMin) / (yMax - yMin)).clamp(0, 1);
  }

  double axisValueAt(double ratio) {
    final double value = yMin + (yMax - yMin) * ratio;
    return logY ? math.pow(10, value).toDouble() : value;
  }
}

class ChartBlockView extends StatelessWidget {
  const ChartBlockView({super.key, required this.data, required this.compact});

  final Map<String, Object?> data;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final _ChartData chart = _ChartData.from(data);
    final List<Color> palette = _palette(context.scheme);
    final TextStyle? muted = context.text.bodySmall?.copyWith(
      color: context.scheme.onSurfaceVariant,
      height: 1.5,
    );
    final String description = _plainListLabel(data['data_description']);
    final bool legend = data['legend'] == true;
    final double labelSize = MediaQuery.textScalerOf(
      context,
    ).scale(10).clamp(10, 18).toDouble();
    return Container(
      padding: EdgeInsets.all(compact ? AppSpacing.xs : AppSpacing.sm),
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadii.input),
        border: Border.all(color: context.scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.insert_chart_outlined_rounded,
                size: 18,
                color: context.scheme.primary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  _chartKindLabel(context, chart.kind),
                  style: context.text.labelMedium?.copyWith(
                    color: context.scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (_plainListLabel(data['title']).isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            RichContentText(data['title'], style: context.text.titleSmall),
          ],
          if (chart.hasDrawing) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Semantics(
              label: description,
              child: ExcludeSemantics(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: SizedBox(
                    height: (compact ? 150 : 200) + (labelSize - 10) * 4,
                    child: CustomPaint(
                      painter: _ChartPainter(
                        chart: chart,
                        palette: palette,
                        grid: context.scheme.outlineVariant,
                        ink: context.scheme.onSurfaceVariant,
                        surface: context.scheme.surfaceContainer,
                        labelSize: labelSize,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
            if (legend) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              _ChartLegend(chart: chart, palette: palette, style: muted),
            ],
          ],
          const SizedBox(height: AppSpacing.xs),
          _FigureLabel(context.l10n.blockChartData),
          _ChartDataTable(chart: chart, style: muted),
          if (description.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            _FigureLabel(context.l10n.blockChartDescription),
            RichContentText(data['data_description'], style: muted),
          ],
        ],
      ),
    );
  }
}

class _ChartLegend extends StatelessWidget {
  const _ChartLegend({
    required this.chart,
    required this.palette,
    required this.style,
  });

  final _ChartData chart;
  final List<Color> palette;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final List<String> labels = chart.isPie
        ? <String>[
            for (final _SeriesPoint point in chart.pieSlices)
              point.label.trim().isEmpty
                  ? _seriesPointLabel(point)
                  : point.label.trim(),
          ]
        : <String>[
            for (final _ChartSeriesData series in chart.series) series.plain,
          ];
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xxs,
      children: <Widget>[
        for (int index = 0; index < labels.length; index += 1)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: palette[index % palette.length],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 6),
              ContentText(labels[index], style: style),
            ],
          ),
      ],
    );
  }
}

class _ChartDataTable extends StatelessWidget {
  const _ChartDataTable({required this.chart, required this.style});

  final _ChartData chart;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final List<String> header = <String>[
      chart.xLabel.trim().isEmpty
          ? context.l10n.blockChartCategory
          : chart.xLabel,
      for (final _ChartSeriesData series in chart.series)
        chart.yUnit.trim().isEmpty
            ? series.plain
            : '${series.plain} (${chart.yUnit})',
    ];
    final List<List<String>> rows = <List<String>>[
      for (final String category in chart.categories)
        <String>[
          category,
          for (final _ChartSeriesData series in chart.series)
            _numberText(_valueFor(series, category)),
        ],
    ];
    if (rows.isEmpty) {
      return ContentText(context.l10n.blockChartEmpty, style: style);
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowHeight: 36,
        dataRowMinHeight: 30,
        dataRowMaxHeight: 40,
        columnSpacing: AppSpacing.md,
        headingTextStyle: context.text.labelSmall?.copyWith(
          color: context.scheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        ),
        dataTextStyle: context.text.bodySmall?.copyWith(
          color: context.scheme.onSurface,
        ),
        columns: <DataColumn>[
          for (int index = 0; index < header.length; index += 1)
            DataColumn(label: Text(header[index]), numeric: index > 0),
        ],
        rows: <DataRow>[
          for (final List<String> row in rows)
            DataRow(
              cells: <DataCell>[
                for (final String cell in row) DataCell(Text(cell)),
              ],
            ),
        ],
      ),
    );
  }

  static double? _valueFor(_ChartSeriesData series, String category) {
    for (final _SeriesPoint point in series.points) {
      final Object? x = point.x;
      final String label = x is String ? x.trim() : (x == null ? '' : '$x');
      final bool match = x is num
          ? _numberText(x.toDouble()) == category
          : label == category;
      if (match) return point.y;
    }
    return null;
  }
}

String _seriesPointLabel(_SeriesPoint point) {
  final Object? x = point.x;
  if (x is String) return x.trim();
  if (x is num) return _numberText(x.toDouble());
  return '—';
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.chart,
    required this.palette,
    required this.grid,
    required this.ink,
    required this.surface,
    required this.labelSize,
  });

  final _ChartData chart;
  final List<Color> palette;
  final Color grid;
  final Color ink;
  final Color surface;
  final double labelSize;

  @override
  void paint(Canvas canvas, Size size) {
    if (chart.isPie) {
      _paintPie(canvas, size);
      return;
    }
    const double left = 46;
    const double right = 8;
    final double top = labelSize + 4;
    final double bottom = labelSize + 12;
    final Rect plot = Rect.fromLTRB(
      left,
      top,
      math.max(left + 1, size.width - right),
      math.max(top + 1, size.height - bottom),
    );
    final Paint line = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (int index = 0; index <= 4; index += 1) {
      final double ratio = index / 4;
      final double y = plot.bottom - plot.height * ratio;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), line);
      _label(
        canvas,
        _axisLabel(chart.axisValueAt(ratio)),
        Offset(plot.left - 4, y),
        alignRight: true,
      );
    }
    _paintCategoryLabels(canvas, plot);
    switch (chart.kind) {
      case 'bar':
        _paintBars(canvas, plot);
      case 'area':
        _paintLines(canvas, plot, fill: true);
      case 'scatter':
        _paintScatter(canvas, plot);
      default:
        _paintLines(canvas, plot, fill: false);
    }
  }

  String _axisLabel(double value) {
    if (chart.logY) {
      if (value >= 1000) return value.toStringAsExponential(0);
      return _numberText(value);
    }
    if (value.abs() >= 100000 || (value != 0 && value.abs() < 0.01)) {
      return value.toStringAsExponential(1);
    }
    return _numberText(value);
  }

  void _paintCategoryLabels(Canvas canvas, Rect plot) {
    if (chart.categories.isEmpty) return;
    final int maxLabels = math.max(1, (plot.width / 48).floor());
    final int step = math.max(1, (chart.categories.length / maxLabels).ceil());
    for (int index = 0; index < chart.categories.length; index += step) {
      final double ratio = chart.positionAt(index);
      final double x = plot.left + plot.width * ratio;
      _label(
        canvas,
        chart.categories[index],
        Offset(x, plot.bottom + 4),
        center: true,
        maxWidth: math.min(
          90,
          plot.width / math.min(4, chart.categories.length),
        ),
      );
    }
  }

  void _paintBars(Canvas canvas, Rect plot) {
    final int count = chart.categories.length;
    if (count == 0) return;
    final double slot = plot.width / count;
    final double width = math.max(
      2,
      slot * 0.7 / math.max(1, chart.series.length),
    );
    final double zero = plot.bottom - plot.height * chart.ratio(0);
    for (
      int seriesIndex = 0;
      seriesIndex < chart.series.length;
      seriesIndex += 1
    ) {
      final Paint paint = Paint()
        ..color = palette[seriesIndex % palette.length];
      for (final _SeriesPoint point in chart.series[seriesIndex].points) {
        if (point.y == null) continue;
        final int category = chart.categoryIndexOf(point);
        if (category < 0) continue;
        final double left =
            plot.left +
            slot * category +
            slot / 2 -
            (chart.series.length * width) / 2 +
            width * seriesIndex;
        final double y = plot.bottom - plot.height * chart.ratio(point.y!);
        canvas.drawRect(
          Rect.fromLTRB(
            left,
            math.min(y, zero),
            left + width,
            math.max(y, zero),
          ),
          paint,
        );
      }
    }
  }

  void _paintLines(Canvas canvas, Rect plot, {required bool fill}) {
    final Paint stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (
      int seriesIndex = 0;
      seriesIndex < chart.series.length;
      seriesIndex += 1
    ) {
      final Color color = palette[seriesIndex % palette.length];
      stroke.color = color;
      final Path path = Path();
      final List<Offset> run = <Offset>[];
      void flushRun() {
        if (run.length < 2) {
          run.clear();
          return;
        }
        if (fill) {
          final Path area = Path()..moveTo(run.first.dx, plot.bottom);
          for (final Offset point in run) {
            area.lineTo(point.dx, point.dy);
          }
          area.lineTo(run.last.dx, plot.bottom);
          area.close();
          canvas.drawPath(area, Paint()..color = color.withValues(alpha: 0.18));
        }
        run.clear();
      }

      for (final _SeriesPoint point in chart.series[seriesIndex].points) {
        if (point.y == null) {
          flushRun();
          continue;
        }
        final int category = chart.categoryIndexOf(point);
        if (category < 0) continue;
        final Offset offset = Offset(
          plot.left + plot.width * chart.positionAt(category),
          plot.bottom - plot.height * chart.ratio(point.y!),
        );
        if (run.isEmpty) {
          path.moveTo(offset.dx, offset.dy);
        } else {
          path.lineTo(offset.dx, offset.dy);
        }
        run.add(offset);
      }
      flushRun();
      canvas.drawPath(path, stroke);
    }
  }

  void _paintScatter(Canvas canvas, Rect plot) {
    for (
      int seriesIndex = 0;
      seriesIndex < chart.series.length;
      seriesIndex += 1
    ) {
      final Color color = palette[seriesIndex % palette.length];
      for (final _SeriesPoint point in chart.series[seriesIndex].points) {
        if (point.y == null) continue;
        final int category = chart.categoryIndexOf(point);
        if (category < 0) continue;
        final double x = plot.left + plot.width * chart.positionAt(category);
        final double y = plot.bottom - plot.height * chart.ratio(point.y!);
        canvas.drawCircle(Offset(x, y), 3.5, Paint()..color = color);
      }
    }
  }

  void _paintPie(Canvas canvas, Size size) {
    final List<_SeriesPoint> slices = chart.pieSlices;
    if (slices.isEmpty) return;
    final double total = slices.fold<double>(0, (sum, p) => sum + p.y!);
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = math.min(size.width, size.height) / 2 - 6;
    double start = -math.pi / 2;
    for (int index = 0; index < slices.length; index += 1) {
      final double sweep = 2 * math.pi * (slices[index].y! / total);
      final Paint paint = Paint()
        ..color = palette[index % palette.length]
        ..style = PaintingStyle.fill;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        sweep,
        true,
        paint,
      );
      start += sweep;
    }
  }

  void _label(
    Canvas canvas,
    String text,
    Offset at, {
    bool alignRight = false,
    bool center = false,
    double maxWidth = 84,
  }) {
    if (text.trim().isEmpty) return;
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontSize: labelSize, color: ink),
      ),
      textDirection: containsArabic(text)
          ? TextDirection.rtl
          : TextDirection.ltr,
      textAlign: center
          ? TextAlign.center
          : (alignRight ? TextAlign.right : TextAlign.left),
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
    final double dx = alignRight
        ? at.dx - painter.width
        : (center ? at.dx - painter.width / 2 : at.dx);
    final double dy = alignRight || !center
        ? at.dy - painter.height / 2
        : at.dy;
    painter.paint(canvas, Offset(dx, dy));
  }

  @override
  bool shouldRepaint(_ChartPainter oldDelegate) =>
      oldDelegate.chart != chart ||
      oldDelegate.grid != grid ||
      oldDelegate.ink != ink ||
      oldDelegate.labelSize != labelSize;
}

extension on _ChartData {
  int categoryIndexOf(_SeriesPoint point) {
    final Object? x = point.x;
    if (x == null) return -1;
    if (x is num) {
      final String label = _numberText(x.toDouble());
      return categories.indexOf(label);
    }
    return categories.indexOf('$x'.trim());
  }
}

class MapBlockView extends StatelessWidget {
  const MapBlockView({super.key, required this.data, required this.compact});

  final Map<String, Object?> data;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final String alt = Parse.string(data['alt']);
    final TextStyle? muted = context.text.bodySmall?.copyWith(
      color: context.scheme.onSurfaceVariant,
      height: 1.5,
    );
    final List<Map<String, Object?>> legend = Parse.mapList(data['legend']);
    final List<Map<String, Object?>> hotspots = Parse.mapList(data['hotspots']);
    final Map<String, Object?> scale = Parse.map(data['scale']);
    final double? scaleValue = _numberOrNull(scale['value']);
    final String scaleText = scaleValue == null
        ? _plainListLabel(scale['label'])
        : <String?>[_numberText(scaleValue), Parse.string(scale['unit'])]
              .whereType<String>()
              .where((String part) => part.trim().isNotEmpty)
              .join(' ');
    return Semantics(
      label: alt,
      child: Container(
        padding: EdgeInsets.all(compact ? AppSpacing.xs : AppSpacing.sm),
        decoration: BoxDecoration(
          color: context.scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(AppRadii.input),
          border: Border.all(color: context.scheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.public_rounded,
                  size: 18,
                  color: context.scheme.primary,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    context.l10n.blockMapTitle,
                    style: context.text.labelMedium?.copyWith(
                      color: context.scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (_plainListLabel(data['title']).isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.xxs),
              RichContentText(data['title'], style: context.text.titleSmall),
            ],
            const SizedBox(height: AppSpacing.xs),
            FigureAssetBox(
              assetId: Parse.string(data['asset_id']),
              label: context.l10n.blockImageUnavailable,
              compact: compact,
            ),
            if (alt.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              ContentText(alt.trim(), style: muted),
            ],
            if (legend.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              _FigureLabel(context.l10n.blockMapLegend),
              for (final Map<String, Object?> entry in legend)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Icon(
                          Icons.circle,
                          size: 8,
                          color: context.scheme.primary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: RichContentText(entry['label'], style: muted),
                      ),
                      if (Parse.string(entry['symbol_asset_id']).isNotEmpty)
                        Text(
                          Parse.string(entry['symbol_asset_id']),
                          textDirection: TextDirection.ltr,
                          style: muted?.copyWith(fontFamily: 'monospace'),
                        ),
                    ],
                  ),
                ),
            ],
            if (scaleText.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              _FigureLabel(context.l10n.blockMapScale),
              ContentText(scaleText, style: muted),
            ],
            if (_plainListLabel(
              data['orientation_note'],
            ).isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              _FigureLabel(context.l10n.blockMapOrientation),
              RichContentText(data['orientation_note'], style: muted),
            ],
            if (hotspots.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              _FigureLabel(context.l10n.blockMapHotspots),
              for (final Map<String, Object?> hotspot in hotspots)
                _HotspotLine(
                  label: hotspot['label'],
                  description: hotspot['description'],
                  style: muted,
                ),
            ],
            if (_plainListLabel(
              data['long_description'],
            ).isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              _FigureLabel(context.l10n.blockMapDescription),
              RichContentText(data['long_description'], style: muted),
            ],
          ],
        ),
      ),
    );
  }
}

class _TimelineCard extends StatelessWidget {
  const _TimelineCard({required this.entry, required this.style});

  final Map<String, Object?> entry;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final String date = Parse.string(entry['source_date_label']);
    final String era = Parse.string(entry['era']);
    final String precision = _precisionLabel(
      context,
      Parse.string(entry['precision']),
    );
    final String imageId = Parse.string(entry['image_asset_id']);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadii.input),
        border: Border.all(color: context.scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xxs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              if (date.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: context.scheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: ContentText(
                    date,
                    style: context.text.labelSmall?.copyWith(
                      color: context.scheme.onSecondaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (era.isNotEmpty)
                Text(
                  '${context.l10n.blockTimelineEra}: $era',
                  style: context.text.labelSmall?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                  ),
                ),
              if (precision.isNotEmpty)
                Text(
                  precision,
                  style: context.text.labelSmall?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          RichContentText(entry['title'], style: context.text.titleSmall),
          if (_plainListLabel(entry['description']).isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            RichContentText(entry['description'], style: style),
          ],
          if (imageId.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            Row(
              children: <Widget>[
                Icon(
                  Icons.image_outlined,
                  size: 16,
                  color: context.scheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xxs),
                Expanded(
                  child: Text(context.l10n.blockImageUnavailable, style: style),
                ),
                Text(
                  imageId,
                  textDirection: TextDirection.ltr,
                  style: style?.copyWith(fontFamily: 'monospace'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class TimelineBlockView extends StatelessWidget {
  const TimelineBlockView({
    super.key,
    required this.data,
    required this.compact,
  });

  final Map<String, Object?> data;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final List<Map<String, Object?>> entries = Parse.mapList(data['entries']);
    final bool horizontal = Parse.string(data['presentation']) == 'horizontal';
    final TextStyle? style = context.text.bodySmall?.copyWith(
      color: context.scheme.onSurfaceVariant,
      height: 1.5,
    );
    if (entries.isEmpty) return const SizedBox.shrink();
    if (horizontal) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const _TimelineHeader(),
          const SizedBox(height: AppSpacing.xs),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (
                  int index = 0;
                  index < entries.length;
                  index += 1
                ) ...<Widget>[
                  if (index > 0)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: AppSpacing.lg,
                      ),
                      child: Icon(
                        Directionality.of(context) == TextDirection.rtl
                            ? Icons.chevron_left_rounded
                            : Icons.chevron_right_rounded,
                        size: 18,
                        color: context.scheme.onSurfaceVariant,
                      ),
                    ),
                  SizedBox(
                    width: 220,
                    child: _TimelineCard(entry: entries[index], style: style),
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const _TimelineHeader(),
        const SizedBox(height: AppSpacing.xs),
        for (int index = 0; index < entries.length; index += 1)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SizedBox(
                  width: 16,
                  child: Column(
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: context.scheme.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      if (index < entries.length - 1)
                        Expanded(
                          child: Container(
                            width: 2,
                            color: context.scheme.outlineVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: index < entries.length - 1 ? AppSpacing.xs : 0,
                    ),
                    child: _TimelineCard(entry: entries[index], style: style),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _TimelineHeader extends StatelessWidget {
  const _TimelineHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(Icons.timeline_rounded, size: 18, color: context.scheme.primary),
        const SizedBox(width: AppSpacing.xs),
        Text(
          context.l10n.blockTimelineTitle,
          style: context.text.labelMedium?.copyWith(
            color: context.scheme.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class DocumentBlockView extends StatelessWidget {
  const DocumentBlockView({
    super.key,
    required this.data,
    required this.compact,
  });

  final Map<String, Object?> data;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final Map<String, Object?> metadata = Parse.map(data['metadata']);
    final List<Map<String, Object?>> pages = Parse.mapList(data['pages']);
    final List<StudyBlock> transcription = StudyBlock.listFromJson(
      data['transcription'],
    );
    final String assetId = Parse.string(data['asset_id']);
    final TextStyle? muted = context.text.bodySmall?.copyWith(
      color: context.scheme.onSurfaceVariant,
      height: 1.5,
    );
    final List<(String, String)> details = <(String, String)>[
      if (Parse.string(metadata['author']).trim().isNotEmpty)
        (context.l10n.blockDocumentAuthor, Parse.string(metadata['author'])),
      if (Parse.string(metadata['date_label']).trim().isNotEmpty)
        (context.l10n.blockDocumentDate, Parse.string(metadata['date_label'])),
      if (Parse.string(metadata['issuer']).trim().isNotEmpty)
        (context.l10n.blockDocumentIssuer, Parse.string(metadata['issuer'])),
    ];
    return Container(
      padding: EdgeInsets.all(compact ? AppSpacing.xs : AppSpacing.sm),
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadii.input),
        border: Border.all(color: context.scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.description_outlined,
                size: 18,
                color: context.scheme.primary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  _documentKindLabel(context, Parse.string(data['kind'])),
                  style: context.text.labelMedium?.copyWith(
                    color: context.scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (_plainListLabel(metadata['title']).isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            RichContentText(metadata['title'], style: context.text.titleSmall),
          ],
          if (details.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            _FigureLabel(context.l10n.blockDocumentDetails),
            for (final (String, String) detail in details)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${detail.$1}: ',
                      style: muted?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Expanded(child: ContentText(detail.$2, style: muted)),
                  ],
                ),
              ),
          ],
          if (pages.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            _FigureLabel(context.l10n.blockDocumentPages),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xxs,
              children: <Widget>[
                for (final Map<String, Object?> page in pages)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: context.scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: ContentText(
                      Parse.string(page['printed_label']).trim().isEmpty
                          ? context.l10n.blockDocumentPage(
                              Parse.string(page['pdf_index']),
                            )
                          : Parse.string(page['printed_label']),
                      style: muted,
                    ),
                  ),
              ],
            ),
          ],
          if (assetId.isNotEmpty || pages.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            FigureAssetBox(
              assetId: assetId.isNotEmpty
                  ? assetId
                  : Parse.string(pages.first['asset_id']),
              label: context.l10n.blockDocumentFacsimile,
              compact: compact,
            ),
          ],
          if (transcription.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            _FigureLabel(context.l10n.blockDocumentTranscription),
            StudyBlockList(transcription, compact: compact),
          ],
        ],
      ),
    );
  }
}

class _FigureLabel extends StatelessWidget {
  const _FigureLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: context.text.labelSmall?.copyWith(
            color: context.scheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

List<Color> _palette(ColorScheme scheme) => <Color>[
  scheme.primary,
  scheme.tertiary,
  scheme.secondary,
  scheme.error,
  scheme.primary.withValues(alpha: 0.55),
  scheme.tertiary.withValues(alpha: 0.55),
];

String _purposeLabel(BuildContext context, String purpose) => switch (purpose) {
  'photo' => context.l10n.blockFigurePurposePhoto,
  'illustration' => context.l10n.blockFigurePurposeIllustration,
  'facsimile' => context.l10n.blockFigurePurposeFacsimile,
  'figure' => context.l10n.blockFigurePurposeFigure,
  _ => '',
};

String _diagramKindLabel(BuildContext context, String kind) => switch (kind) {
  'flow' => context.l10n.blockDiagramKindFlow,
  'cycle' => context.l10n.blockDiagramKindCycle,
  'hierarchy' => context.l10n.blockDiagramKindHierarchy,
  'network' => context.l10n.blockDiagramKindNetwork,
  'specialist_figure' => context.l10n.blockDiagramKindSpecialist,
  _ => context.l10n.blockDiagramTitle,
};

String _chartKindLabel(BuildContext context, String kind) => switch (kind) {
  'bar' => context.l10n.blockChartKindBar,
  'line' => context.l10n.blockChartKindLine,
  'scatter' => context.l10n.blockChartKindScatter,
  'area' => context.l10n.blockChartKindArea,
  'pie' => context.l10n.blockChartKindPie,
  _ => context.l10n.blockChartTitle,
};

String _precisionLabel(BuildContext context, String precision) =>
    switch (precision) {
      'approximate' => context.l10n.blockTimelineApproximate,
      'range' => context.l10n.blockTimelineRange,
      _ => '',
    };

String _documentKindLabel(BuildContext context, String kind) => switch (kind) {
  'letter' => context.l10n.blockDocumentKindLetter,
  'form' => context.l10n.blockDocumentKindForm,
  'primary_source' => context.l10n.blockDocumentKindPrimarySource,
  'pdf_excerpt' => context.l10n.blockDocumentKindPdfExcerpt,
  'technical_document' => context.l10n.blockDocumentKindTechnical,
  'other' => context.l10n.blockDocumentKindOther,
  _ => context.l10n.blockDocumentTitle,
};

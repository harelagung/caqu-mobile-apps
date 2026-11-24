import 'dart:math' as math;

import 'package:caqu/design/app_palette.dart';
import 'package:flutter/material.dart';

/// One arc of the report ring: a colour and the amount it stands for. The painter sums the values
/// itself, so a caller cannot pass a share that disagrees with the totals around it.
class DonutSlice {
  const DonutSlice({required this.color, required this.value});

  final Color color;
  final int value;
}

/// A share ring for the report. Drawn with `CustomPaint` rather than a plotting package, because a
/// single screen does not justify the dependency. See `AGENTS.md` §9.
class ReportDonutChart extends StatefulWidget {
  const ReportDonutChart({required this.slices, required this.semanticLabel, super.key});

  final List<DonutSlice> slices;
  final String semanticLabel;

  @override
  State<ReportDonutChart> createState() => _ReportDonutChartState();
}

class _ReportDonutChartState extends State<ReportDonutChart>
    with SingleTickerProviderStateMixin {
  static const _entrancePeriod = Duration(milliseconds: 600);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _entrancePeriod,
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void didUpdateWidget(ReportDonutChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_slicesChanged(oldWidget.slices, widget.slices)) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final animate = !MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: widget.semanticLabel,
      child: AnimatedBuilder(
        animation: _progress,
        builder: (context, child) => CustomPaint(
          painter: _DonutPainter(
            widget.slices,
            trackColor: context.palette.hairline,
            progress: animate ? _progress.value : 1,
          ),
        ),
      ),
    );
  }

  static bool _slicesChanged(List<DonutSlice> old, List<DonutSlice> current) {
    if (old.length != current.length) return true;
    for (var i = 0; i < old.length; i++) {
      if (old[i].value != current[i].value || old[i].color != current[i].color) {
        return true;
      }
    }
    return false;
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter(this.slices, {required this.trackColor, required this.progress});

  final List<DonutSlice> slices;
  final Color trackColor;
  final double progress;

  /// The band is a fraction of the box rather than a fixed width, so the same widget can sit small
  /// beside the total without its band becoming disproportionately thick.
  static const _bandFraction = 0.16;

  /// A small gap keeps two neighbours apart. Four of the eight category colours sit within 1.05:1
  /// of each other, and the income ramp deliberately shares one hue, so without the gap two
  /// adjacent arcs read as one.
  static const _gapRadians = 0.04;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final thickness = side * _bandFraction;
    if (thickness <= 0) return;
    final centre = size.center(Offset.zero);
    final radius = (side - thickness) / 2;
    final rect = Rect.fromCircle(center: centre, radius: radius);

    canvas.drawCircle(
      centre,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness
        ..color = trackColor,
    );

    final total = slices.fold<int>(0, (sum, slice) => sum + slice.value);
    if (total <= 0 || slices.isEmpty) return;
    final many = slices.length > 1;
    var start = -math.pi / 2;
    var budget = progress * 2 * math.pi;
    for (final slice in slices) {
      if (budget <= 0) break;
      final sweep = slice.value / total * 2 * math.pi;
      final gap = many ? _gapRadians.clamp(0.0, sweep) : 0.0;
      final visible = math.min(sweep, budget) - gap / 2;
      if (visible > 0) {
        canvas.drawArc(
          rect,
          start + gap / 2,
          visible,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = thickness
            ..strokeCap = StrokeCap.butt
            ..color = slice.color,
        );
      }
      start += sweep;
      budget -= sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.progress != progress || old.slices != slices;
}

import 'dart:math';

import 'package:flutter/material.dart';

import 'package:trading_app_021/app/theme/app_colors.dart';
import 'package:trading_app_021/core/utils/currency_formatter.dart';

enum ChartTimeframe {
  day1('1D'),
  week1('1W'),
  month1('1M'),
  year1('1Y');

  const ChartTimeframe(this.label);
  final String label;
}

/// Interactive CustomPainter line & gradient-area chart with baseline,
/// high/low markers, glowing live endpoint, and touch scrubbing.
class StockPriceChart extends StatelessWidget {
  const StockPriceChart({
    super.key,
    required this.pointsPaise,
    required this.isPositive,
    this.scrubIndex,
    this.onScrubIndexChanged,
    this.height = 200,
  });

  final List<int> pointsPaise;
  final bool isPositive;
  final int? scrubIndex;
  final ValueChanged<int?>? onScrubIndexChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final lineColor = isPositive
        ? (isDark ? AppColors.profitGreenDark : AppColors.profitGreen)
        : (isDark ? AppColors.lossRedDark : AppColors.lossRed);

    final minVal = pointsPaise.isEmpty ? 0 : pointsPaise.reduce(min);
    final maxVal = pointsPaise.isEmpty ? 0 : pointsPaise.reduce(max);

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'H: ${CurrencyFormatter.formatInr(maxVal)}',
              style: theme.textTheme.bodySmall,
            ),
            Text(
              'L: ${CurrencyFormatter.formatInr(minVal)}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 4),
        LayoutBuilder(
          builder: (context, constraints) {
            return GestureDetector(
              onHorizontalDragStart: (details) => _emitIndex(
                details.localPosition.dx,
                constraints.maxWidth,
              ),
              onHorizontalDragUpdate: (details) => _emitIndex(
                details.localPosition.dx,
                constraints.maxWidth,
              ),
              onHorizontalDragEnd: (_) => onScrubIndexChanged?.call(null),
              onTapUp: (_) => onScrubIndexChanged?.call(null),
              child: SizedBox(
                height: height,
                width: double.infinity,
                child: CustomPaint(
                  painter: _StockChartPainter(
                    pointsPaise: pointsPaise,
                    lineColor: lineColor,
                    gridColor: theme.dividerColor.withValues(alpha: 0.45),
                    scrubIndex: scrubIndex,
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  void _emitIndex(double dx, double width) {
    if (pointsPaise.length < 2 || width <= 0 || onScrubIndexChanged == null) {
      return;
    }
    final clamped = dx.clamp(0.0, width);
    final index = ((clamped / width) * (pointsPaise.length - 1)).round();
    onScrubIndexChanged!(index.clamp(0, pointsPaise.length - 1));
  }

  /// Generates deterministic historical price series for a given [symbol] and [timeframe].
  static List<int> buildSeries({
    required String symbol,
    required int openPricePaise,
    required int currentLtpPaise,
    required ChartTimeframe timeframe,
    required List<int> liveIntradayPoints,
  }) {
    if (timeframe == ChartTimeframe.day1 && liveIntradayPoints.length >= 2) {
      return liveIntradayPoints;
    }

    final seed =
        symbol.codeUnits.fold<int>(0, (a, b) => a * 31 + b) +
        timeframe.index * 997;
    final rng = Random(seed);
    final count = switch (timeframe) {
      ChartTimeframe.day1 => 24,
      ChartTimeframe.week1 => 28,
      ChartTimeframe.month1 => 30,
      ChartTimeframe.year1 => 36,
    };

    final volatilityBps = switch (timeframe) {
      ChartTimeframe.day1 => 45,
      ChartTimeframe.week1 => 95,
      ChartTimeframe.month1 => 160,
      ChartTimeframe.year1 => 280,
    };

    final startFactor = switch (timeframe) {
      ChartTimeframe.day1 => 1.0,
      ChartTimeframe.week1 => 0.985,
      ChartTimeframe.month1 => 0.955,
      ChartTimeframe.year1 => 0.86,
    };

    var cursor = (openPricePaise * startFactor).round();
    final points = <int>[cursor];
    for (var i = 1; i < count - 1; i++) {
      final deltaBps = rng.nextInt(volatilityBps * 2 + 1) - volatilityBps;
      cursor = (cursor + ((cursor * deltaBps) ~/ 10000)).clamp(100, 100000000);
      points.add(cursor);
    }
    points.add(currentLtpPaise);
    return points;
  }
}

class _StockChartPainter extends CustomPainter {
  _StockChartPainter({
    required this.pointsPaise,
    required this.lineColor,
    required this.gridColor,
    required this.scrubIndex,
  });

  final List<int> pointsPaise;
  final Color lineColor;
  final Color gridColor;
  final int? scrubIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (pointsPaise.length < 2) return;

    final minVal = pointsPaise.reduce(min).toDouble();
    final maxVal = pointsPaise.reduce(max).toDouble();
    final range = (maxVal - minVal) == 0 ? 1.0 : (maxVal - minVal);

    const verticalPad = 14.0;
    final usableHeight = size.height - (verticalPad * 2);

    Offset pointOffset(int i) {
      final x = (i / (pointsPaise.length - 1)) * size.width;
      final normalized = (pointsPaise[i] - minVal) / range;
      final y = verticalPad + usableHeight * (1.0 - normalized);
      return Offset(x, y);
    }

    // Dashed opening baseline.
    final baseY = pointOffset(0).dy;
    final dashPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0;
    const dashWidth = 5.0;
    const dashGap = 4.0;
    for (var x = 0.0; x < size.width; x += dashWidth + dashGap) {
      canvas.drawLine(
        Offset(x, baseY),
        Offset(min(x + dashWidth, size.width), baseY),
        dashPaint,
      );
    }

    final linePath = Path();
    final fillPath = Path();

    for (var i = 0; i < pointsPaise.length; i++) {
      final pt = pointOffset(i);
      if (i == 0) {
        linePath.moveTo(pt.dx, pt.dy);
        fillPath.moveTo(pt.dx, size.height);
        fillPath.lineTo(pt.dx, pt.dy);
      } else {
        linePath.lineTo(pt.dx, pt.dy);
        fillPath.lineTo(pt.dx, pt.dy);
      }
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.22),
          lineColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, strokePaint);

    // Glowing endpoint or scrub crosshair.
    final highlightIdx =
        scrubIndex != null && scrubIndex! < pointsPaise.length
        ? scrubIndex!
        : pointsPaise.length - 1;
    final activePt = pointOffset(highlightIdx);

    if (scrubIndex != null) {
      canvas.drawLine(
        Offset(activePt.dx, 0),
        Offset(activePt.dx, size.height),
        dashPaint,
      );
    }

    canvas.drawCircle(
      activePt,
      7,
      Paint()..color = lineColor.withValues(alpha: 0.22),
    );
    canvas.drawCircle(activePt, 3.8, Paint()..color = lineColor);
  }

  @override
  bool shouldRepaint(covariant _StockChartPainter oldDelegate) {
    return oldDelegate.pointsPaise != pointsPaise ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.scrubIndex != scrubIndex;
  }
}

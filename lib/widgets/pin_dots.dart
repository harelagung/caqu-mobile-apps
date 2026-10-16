import 'dart:math' as math;

import 'package:caqu/design/app_palette.dart';
import 'package:flutter/material.dart';

/// Four dots, filled as digits land.
///
/// [errorTick] is a counter, not a flag: shake on every wrong entry, not on every rebuild
/// while the error is still showing.
class PinDots extends StatefulWidget {
  const PinDots({
    required this.filledCount,
    required this.errorTick,
    this.length = 4,
    super.key,
  });

  final int filledCount;
  final int errorTick;
  final int length;

  @override
  State<PinDots> createState() => _PinDotsState();
}

class _PinDotsState extends State<PinDots> with SingleTickerProviderStateMixin {
  static const _dotSize = 14.0;
  static const _shakeDistance = 10.0;
  static const _shakePeriod = 260;

  late final AnimationController _shake =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: _shakePeriod),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) _shake.value = 0;
      });

  @override
  void didUpdateWidget(PinDots oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.errorTick != oldWidget.errorTick) _shake.forward(from: 0);
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${widget.filledCount} dari ${widget.length} digit entered',
      child: AnimatedBuilder(
        animation: _shake,
        builder: (context, child) => Transform.translate(
          offset: Offset(
            math.sin(_shake.value * math.pi * 6) * _shakeDistance * (1 - _shake.value),
            0,
          ),
          child: child,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: _Dot(isFilled: i < widget.filledCount),
              ),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.isFilled});

  final bool isFilled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _PinDotsState._dotSize,
      height: _PinDotsState._dotSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isFilled ? context.palette.focusBorder : Colors.transparent,
        border: isFilled
            ? null
            : Border.all(color: context.palette.textSecondary, width: 1.5),
      ),
    );
  }
}

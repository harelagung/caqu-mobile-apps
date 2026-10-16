import 'package:caqu/design/app_colors.dart';
import 'package:flutter/material.dart';

/// A spinner that announces itself. An unlabelled one reads as a frozen screen.
class LoadingState extends StatelessWidget {
  const LoadingState({
    this.label = 'Memuat...',
    this.canvas = StateCanvas.sheet,
    super.key,
  });

  final String label;
  final StateCanvas canvas;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Semantics(
        label: label,
        liveRegion: true,
        child: CircularProgressIndicator(color: canvas.accent(context)),
      ),
    );
  }
}

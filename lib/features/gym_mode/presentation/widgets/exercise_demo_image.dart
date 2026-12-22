import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class ExerciseDemoImage extends StatefulWidget {
  final List<String> imagePaths;
  const ExerciseDemoImage({super.key, required this.imagePaths});

  @override
  State<ExerciseDemoImage> createState() => _ExerciseDemoImageState();
}

class _ExerciseDemoImageState extends State<ExerciseDemoImage> {
  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.imagePaths.length > 1) {
      _timer = Timer.periodic(const Duration(milliseconds: 1200), (_) {
        if (mounted) setState(() => _index = (_index + 1) % widget.imagePaths.length);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.imagePaths.isEmpty) {
      return Container(
        height: 120,
        width: double.infinity,
        decoration: BoxDecoration(color: AppColors.t10, borderRadius: BorderRadius.circular(12)),
        child: Center(child: Icon(Icons.accessibility_new, color: AppColors.t38, size: 56)),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 200,
        width: double.infinity,
        color: AppColors.t10,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: Image.asset(
            widget.imagePaths[_index],
            key: ValueKey(widget.imagePaths[_index]),
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}
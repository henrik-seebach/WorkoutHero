import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

class PosePainter extends CustomPainter {
  final Pose pose;
  final Size imageSize;

  PosePainter({required this.pose, required this.imageSize});

  @override
  void paint(Canvas canvas, Size size) {
    // Frontkamera liefert gespiegeltes Bild -> Canvas horizontal spiegeln
    canvas.save();
    canvas.translate(size.width, 0);
    canvas.scale(-1, 1);

    final paintDot = Paint()
      ..color = AppColors.cyan
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    final paintLine = Paint()
      ..color = const Color(0xFF8E2DE2)
      ..strokeWidth = 3;

    final scaleX = size.width / imageSize.width;
    final scaleY = size.height / imageSize.height;

    Offset scaled(PoseLandmark lm) =>
        Offset(lm.x * scaleX, lm.y * scaleY);

    // Skelett-Verbindungen zeichnen
    void drawLine(PoseLandmarkType a, PoseLandmarkType b) {
      final la = pose.landmarks[a];
      final lb = pose.landmarks[b];
      if (la != null && lb != null) {
        canvas.drawLine(scaled(la), scaled(lb), paintLine);
      }
    }

    drawLine(PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder);
    drawLine(PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow);
    drawLine(PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist);
    drawLine(PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow);
    drawLine(PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist);
    drawLine(PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip);
    drawLine(PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip);
    drawLine(PoseLandmarkType.leftHip, PoseLandmarkType.rightHip);
    drawLine(PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee);
    drawLine(PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle);
    drawLine(PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee);
    drawLine(PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle);
    drawLine(PoseLandmarkType.leftAnkle, PoseLandmarkType.leftHeel);
    drawLine(PoseLandmarkType.leftHeel, PoseLandmarkType.leftFootIndex);
    drawLine(PoseLandmarkType.rightAnkle, PoseLandmarkType.rightHeel);
    drawLine(PoseLandmarkType.rightHeel, PoseLandmarkType.rightFootIndex);

    // Landmark-Punkte zeichnen
    for (final landmark in pose.landmarks.values) {
      canvas.drawCircle(scaled(landmark), 4, paintDot);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant PosePainter oldDelegate) => true;
}
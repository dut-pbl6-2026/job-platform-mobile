import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Product name shown to users. Package and service identifiers keep the
/// `job-platform` name.
const productName = 'Vialo';

/// The Vialo mark on its navy tile, drawn from
/// `job-platform-docs/brand/vialo-icon.svg`.
class VialoMark extends StatelessWidget {
  const VialoMark({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _VialoMarkPainter());
}

/// Mark and lowercase wordmark side by side.
class VialoLogo extends StatelessWidget {
  const VialoLogo({super.key, this.height = 32});

  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
    label: productName,
    header: true,
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        VialoMark(size: height),
        SizedBox(width: height * 0.3),
        Text(
          productName.toLowerCase(),
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: height * 0.82,
            height: 1,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : _navy,
          ),
        ),
      ],
    ),
  );
}

const _navy = Color(0xFF133A6B);
const _destination = Color(0xFFF5B400);

class _VialoMarkPainter extends CustomPainter {
  const _VialoMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64);
    canvas.drawRRect(
      RRect.fromLTRBR(0, 0, 64, 64, const Radius.circular(15)),
      Paint()..color = _navy,
    );
    final route = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(17, 42.5)
        ..lineTo(17, 37)
        ..lineTo(27, 27)
        ..lineTo(37, 27)
        ..lineTo(47, 17),
      route,
    );
    canvas.drawCircle(const Offset(17, 49), 5, route..strokeWidth = 4);
    canvas.drawCircle(const Offset(47, 17), 8, Paint()..color = _destination);
  }

  @override
  bool shouldRepaint(_VialoMarkPainter oldDelegate) => false;
}

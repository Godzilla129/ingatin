import 'package:material_ui/material_ui.dart';

// The IngatIn mark: an alarm clock with a check mark, drawn on a 108-unit grid like the launcher icon.
class IngatInLogo extends StatelessWidget {
  final double size;
  final Color background;
  final Color foreground;

  const IngatInLogo({super.key, this.size = 40, required this.background, required this.foreground});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Logo IngatIn',
      image: true,
      child: CustomPaint(size: Size.square(size), painter: _LogoPainter(background, foreground)),
    );
  }
}

class _LogoPainter extends CustomPainter {
  final Color background;
  final Color foreground;

  _LogoPainter(this.background, this.foreground);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 108;
    canvas.scale(s);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 108, 108), const Radius.circular(24)),
      Paint()..color = background,
    );
    canvas.translate(54, 54);
    canvas.scale(0.86);
    canvas.translate(-54, -54);

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final ears = Path()
      ..moveTo(27, 31)
      ..arcToPoint(const Offset(41, 19), radius: const Radius.circular(14))
      ..moveTo(81, 31)
      ..arcToPoint(const Offset(67, 19), radius: const Radius.circular(14), clockwise: false);
    canvas.drawPath(ears, stroke..color = foreground..strokeWidth = 6);
    canvas.drawCircle(const Offset(54, 58), 31, Paint()..color = foreground);
    final check = Path()
      ..moveTo(43, 50)
      ..lineTo(54, 61)
      ..lineTo(72, 40);
    canvas.drawPath(check, stroke..color = background..strokeWidth = 7.5);
    final dot = Paint()..color = background;
    for (final c in const [Offset(54, 34), Offset(54, 82), Offset(30, 58), Offset(78, 58)]) {
      canvas.drawCircle(c, 3, dot);
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.background != background || old.foreground != foreground;
}

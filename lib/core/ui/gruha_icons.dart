import 'dart:math' as math;
import 'package:flutter/widgets.dart';

/// 100% custom vector icon set rendered via CustomPaint (Lucide-style 24×24
/// stroke paths matching the web app). Zero Material Icons font dependency.
enum GruhaIcons {
  home,
  search,
  sparkles,
  heart,
  heartFilled,
  user,
  bell,
  settings,
  arrowLeft,
  arrowRight,
  chevronRight,
  chevronDown,
  chevronUp,
  chevronLeft,
  close,
  check,
  checkCircle,
  shield,
  shieldCheck,
  lock,
  unlock,
  eye,
  eyeOff,
  mapPin,
  map,
  compass,
  crosshair,
  building,
  buildings,
  layers,
  grid,
  list,
  sliders,
  filter,
  sort,
  plus,
  plusCircle,
  minus,
  trash,
  edit,
  share,
  copy,
  phone,
  mail,
  messageSquare,
  calendar,
  clock,
  send,
  mic,
  scale,
  calculator,
  trendingUp,
  tag,
  zap,
  star,
  starFilled,
  info,
  alertTriangle,
  alertCircle,
  refresh,
  logout,
  bookmark,
  fileText,
  upload,
  image,
  camera,
  bed,
  bath,
  maximize,
  car,
  bike,
  navigation,
  externalLink,
  sun,
  moon,
  monitor,
  helpCircle,
  briefcase,
  users,
  wallet,
  award,
  qrCode,
  key,
  globe,
  bookOpen,
  barChart,
  checkSquare,
  moreVertical,
  utensils,
  wifi,
  droplets,
}

class GruhaIcon extends StatelessWidget {
  final GruhaIcons icon;
  final double size;
  final Color? color;
  final double strokeWidth;

  const GruhaIcon(
    this.icon, {
    super.key,
    this.size = 20,
    this.color,
    this.strokeWidth = 1.85,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedColor =
        color ?? DefaultTextStyle.of(context).style.color ?? const Color(0xFF0B2948);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GruhaIconPainter(
          icon: icon,
          color: resolvedColor,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _GruhaIconPainter extends CustomPainter {
  final GruhaIcons icon;
  final Color color;
  final double strokeWidth;

  const _GruhaIconPainter({
    required this.icon,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24.0;
    final sy = size.height / 24.0;
    canvas.save();
    canvas.scale(sx, sy);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    void line(double x1, double y1, double x2, double y2) =>
        canvas.drawLine(Offset(x1, y1), Offset(x2, y2), stroke);

    void rrect(double l, double t, double w, double h, double r) =>
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(l, t, w, h), Radius.circular(r)),
          stroke,
        );

    void poly(List<Offset> pts, {bool close = false, bool filled = false}) {
      if (pts.isEmpty) return;
      final p = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < pts.length; i++) {
        p.lineTo(pts[i].dx, pts[i].dy);
      }
      if (close) p.close();
      canvas.drawPath(p, filled ? fill : stroke);
    }

    switch (icon) {
      case GruhaIcons.home:
        poly([
          const Offset(3, 10.5),
          const Offset(12, 3),
          const Offset(21, 10.5),
        ]);
        poly([
          const Offset(5, 9.5),
          const Offset(5, 20),
          const Offset(19, 20),
          const Offset(19, 9.5),
        ]);
        poly([
          const Offset(9.5, 20),
          const Offset(9.5, 13.5),
          const Offset(14.5, 13.5),
          const Offset(14.5, 20),
        ]);
      case GruhaIcons.search:
        canvas.drawCircle(const Offset(11, 11), 7, stroke);
        line(20.5, 20.5, 16.2, 16.2);
      case GruhaIcons.sparkles:
        final p = Path()
          ..moveTo(12, 3)
          ..quadraticBezierTo(12.8, 9.2, 19, 10)
          ..quadraticBezierTo(12.8, 10.8, 12, 17)
          ..quadraticBezierTo(11.2, 10.8, 5, 10)
          ..quadraticBezierTo(11.2, 9.2, 12, 3)
          ..close();
        canvas.drawPath(p, stroke);
        line(19, 15.5, 19, 19.5);
        line(17, 17.5, 21, 17.5);
        line(5.5, 17.5, 5.5, 20.5);
        line(4, 19, 7, 19);
      case GruhaIcons.heart:
      case GruhaIcons.heartFilled:
        final p = Path()
          ..moveTo(12, 20.2)
          ..cubicTo(6.5, 16.4, 3, 12.8, 3, 8.7)
          ..cubicTo(3, 5.8, 5.2, 3.8, 7.8, 3.8)
          ..cubicTo(9.6, 3.8, 11.2, 4.7, 12, 6.2)
          ..cubicTo(12.8, 4.7, 14.4, 3.8, 16.2, 3.8)
          ..cubicTo(18.8, 3.8, 21, 5.8, 21, 8.7)
          ..cubicTo(21, 12.8, 17.5, 16.4, 12, 20.2)
          ..close();
        canvas.drawPath(p, icon == GruhaIcons.heartFilled ? fill : stroke);
      case GruhaIcons.user:
        canvas.drawCircle(const Offset(12, 8), 4, stroke);
        final p = Path()
          ..moveTo(4.5, 20.5)
          ..quadraticBezierTo(4.5, 14.5, 12, 14.5)
          ..quadraticBezierTo(19.5, 14.5, 19.5, 20.5);
        canvas.drawPath(p, stroke);
      case GruhaIcons.bell:
        final p = Path()
          ..moveTo(6, 9.5)
          ..cubicTo(6, 6, 8.7, 3.5, 12, 3.5)
          ..cubicTo(15.3, 3.5, 18, 6, 18, 9.5)
          ..lineTo(18, 14.5)
          ..lineTo(20, 17.5)
          ..lineTo(4, 17.5)
          ..lineTo(6, 14.5)
          ..close();
        canvas.drawPath(p, stroke);
        canvas.drawArc(
          const Rect.fromLTWH(9.5, 17.5, 5, 3.2),
          0,
          math.pi,
          false,
          stroke,
        );
      case GruhaIcons.settings:
        canvas.drawCircle(const Offset(12, 12), 3, stroke);
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          line(
            12 + math.cos(a) * 6.2,
            12 + math.sin(a) * 6.2,
            12 + math.cos(a) * 9.0,
            12 + math.sin(a) * 9.0,
          );
        }
        canvas.drawCircle(const Offset(12, 12), 6.2, stroke);
      case GruhaIcons.arrowLeft:
        line(19, 12, 5, 12);
        poly([const Offset(11, 6), const Offset(5, 12), const Offset(11, 18)]);
      case GruhaIcons.arrowRight:
        line(5, 12, 19, 12);
        poly([
          const Offset(13, 6),
          const Offset(19, 12),
          const Offset(13, 18),
        ]);
      case GruhaIcons.chevronRight:
        poly([
          const Offset(9, 6),
          const Offset(15, 12),
          const Offset(9, 18),
        ]);
      case GruhaIcons.chevronLeft:
        poly([
          const Offset(15, 6),
          const Offset(9, 12),
          const Offset(15, 18),
        ]);
      case GruhaIcons.chevronDown:
        poly([
          const Offset(6, 9),
          const Offset(12, 15),
          const Offset(18, 9),
        ]);
      case GruhaIcons.chevronUp:
        poly([
          const Offset(6, 15),
          const Offset(12, 9),
          const Offset(18, 15),
        ]);
      case GruhaIcons.close:
        line(6, 6, 18, 18);
        line(18, 6, 6, 18);
      case GruhaIcons.check:
        poly([
          const Offset(4.5, 12.5),
          const Offset(9.5, 17.5),
          const Offset(19.5, 6.5),
        ]);
      case GruhaIcons.checkCircle:
        canvas.drawCircle(const Offset(12, 12), 9, stroke);
        poly([
          const Offset(8, 12.3),
          const Offset(10.8, 15.2),
          const Offset(16.2, 9.2),
        ]);
      case GruhaIcons.shield:
      case GruhaIcons.shieldCheck:
        final p = Path()
          ..moveTo(12, 2.8)
          ..lineTo(20, 6)
          ..lineTo(20, 11.8)
          ..cubicTo(20, 16.5, 16.5, 19.8, 12, 21.5)
          ..cubicTo(7.5, 19.8, 4, 16.5, 4, 11.8)
          ..lineTo(4, 6)
          ..close();
        canvas.drawPath(p, stroke);
        if (icon == GruhaIcons.shieldCheck) {
          poly([
            const Offset(8.5, 12),
            const Offset(11, 14.5),
            const Offset(15.8, 9.5),
          ]);
        }
      case GruhaIcons.lock:
        rrect(5, 11, 14, 9.5, 2.2);
        canvas.drawArc(
          const Rect.fromLTWH(8, 4, 8, 10),
          math.pi,
          math.pi,
          false,
          stroke,
        );
        line(8, 9, 8, 11);
        line(16, 9, 16, 11);
      case GruhaIcons.unlock:
        rrect(5, 11, 14, 9.5, 2.2);
        canvas.drawArc(
          const Rect.fromLTWH(8, 4, 8, 8),
          math.pi,
          math.pi * 0.9,
          false,
          stroke,
        );
        line(8, 8, 8, 11);
      case GruhaIcons.eye:
        final p = Path()
          ..moveTo(2.5, 12)
          ..quadraticBezierTo(12, 4.5, 21.5, 12)
          ..quadraticBezierTo(12, 19.5, 2.5, 12)
          ..close();
        canvas.drawPath(p, stroke);
        canvas.drawCircle(const Offset(12, 12), 3, stroke);
      case GruhaIcons.eyeOff:
        final p = Path()
          ..moveTo(2.5, 12)
          ..quadraticBezierTo(12, 4.5, 21.5, 12)
          ..quadraticBezierTo(12, 19.5, 2.5, 12)
          ..close();
        canvas.drawPath(p, stroke);
        line(4, 4, 20, 20);
      case GruhaIcons.mapPin:
        final p = Path()
          ..moveTo(12, 21.2)
          ..cubicTo(12, 21.2, 5.2, 15, 5.2, 9.8)
          ..arcToPoint(
            const Offset(18.8, 9.8),
            radius: const Radius.circular(6.8),
          )
          ..cubicTo(18.8, 15, 12, 21.2, 12, 21.2)
          ..close();
        canvas.drawPath(p, stroke);
        canvas.drawCircle(const Offset(12, 9.8), 2.5, stroke);
      case GruhaIcons.map:
        poly([
          const Offset(3, 6),
          const Offset(9, 3.5),
          const Offset(15, 6),
          const Offset(21, 3.5),
          const Offset(21, 18),
          const Offset(15, 20.5),
          const Offset(9, 18),
          const Offset(3, 20.5),
        ], close: true);
        line(9, 3.5, 9, 18);
        line(15, 6, 15, 20.5);
      case GruhaIcons.compass:
        canvas.drawCircle(const Offset(12, 12), 9, stroke);
        poly([
          const Offset(15.5, 8.5),
          const Offset(13.6, 13.6),
          const Offset(8.5, 15.5),
          const Offset(10.4, 10.4),
        ], close: true);
      case GruhaIcons.crosshair:
        canvas.drawCircle(const Offset(12, 12), 7, stroke);
        canvas.drawCircle(const Offset(12, 12), 1.8, fill);
        line(12, 2, 12, 5);
        line(12, 19, 12, 22);
        line(2, 12, 5, 12);
        line(19, 12, 22, 12);
      case GruhaIcons.building:
      case GruhaIcons.buildings:
        rrect(5, 3, 14, 18, 1.5);
        for (final y in [7.0, 11.0, 15.0]) {
          line(9, y, 10.2, y);
          line(13.8, y, 15, y);
        }
        line(10.5, 21, 10.5, 18);
        line(13.5, 21, 13.5, 18);
      case GruhaIcons.layers:
        poly([
          const Offset(12, 3),
          const Offset(21, 7.5),
          const Offset(12, 12),
          const Offset(3, 7.5),
        ], close: true);
        poly([const Offset(3, 12.2), const Offset(12, 16.7), const Offset(21, 12.2)]);
        poly([const Offset(3, 16.8), const Offset(12, 21.3), const Offset(21, 16.8)]);
      case GruhaIcons.grid:
        rrect(3.5, 3.5, 7, 7, 1.4);
        rrect(13.5, 3.5, 7, 7, 1.4);
        rrect(3.5, 13.5, 7, 7, 1.4);
        rrect(13.5, 13.5, 7, 7, 1.4);
      case GruhaIcons.list:
        for (final y in [6.5, 12.0, 17.5]) {
          canvas.drawCircle(Offset(4.5, y), 1, fill);
          line(8.5, y, 20.5, y);
        }
      case GruhaIcons.sliders:
        line(4, 7, 14, 7);
        line(18, 7, 20, 7);
        canvas.drawCircle(const Offset(16, 7), 2, stroke);
        line(4, 17, 7, 17);
        line(11, 17, 20, 17);
        canvas.drawCircle(const Offset(9, 17), 2, stroke);
      case GruhaIcons.filter:
        poly([
          const Offset(3.5, 5),
          const Offset(20.5, 5),
          const Offset(14, 12.5),
          const Offset(14, 19.5),
          const Offset(10, 17.5),
          const Offset(10, 12.5),
        ], close: true);
      case GruhaIcons.sort:
        line(7, 4, 7, 20);
        poly([const Offset(4, 7), const Offset(7, 4), const Offset(10, 7)]);
        line(17, 20, 17, 4);
        poly([const Offset(14, 17), const Offset(17, 20), const Offset(20, 17)]);
      case GruhaIcons.plus:
        line(12, 5, 12, 19);
        line(5, 12, 19, 12);
      case GruhaIcons.plusCircle:
        canvas.drawCircle(const Offset(12, 12), 9, stroke);
        line(12, 8, 12, 16);
        line(8, 12, 16, 12);
      case GruhaIcons.minus:
        line(5, 12, 19, 12);
      case GruhaIcons.trash:
        line(4, 7, 20, 7);
        poly([
          const Offset(9, 7),
          const Offset(9, 4),
          const Offset(15, 4),
          const Offset(15, 7),
        ]);
        poly([
          const Offset(6, 7),
          const Offset(7, 20),
          const Offset(17, 20),
          const Offset(18, 7),
        ]);
        line(10, 11, 10, 16.5);
        line(14, 11, 14, 16.5);
      case GruhaIcons.edit:
        poly([
          const Offset(16.5, 3.8),
          const Offset(20.2, 7.5),
          const Offset(8.5, 19.2),
          const Offset(4, 20),
          const Offset(4.8, 15.5),
        ], close: true);
      case GruhaIcons.share:
        canvas.drawCircle(const Offset(18, 5.5), 2.5, stroke);
        canvas.drawCircle(const Offset(6, 12), 2.5, stroke);
        canvas.drawCircle(const Offset(18, 18.5), 2.5, stroke);
        line(8.2, 10.7, 15.8, 6.7);
        line(8.2, 13.3, 15.8, 17.3);
      case GruhaIcons.copy:
        rrect(9, 9, 11, 11, 2);
        poly([
          const Offset(5, 15),
          const Offset(4, 15),
          const Offset(4, 4),
          const Offset(15, 4),
          const Offset(15, 5),
        ]);
      case GruhaIcons.phone:
        final p = Path()
          ..moveTo(6.2, 3.8)
          ..lineTo(9.4, 3.8)
          ..lineTo(10.8, 8.2)
          ..lineTo(8.6, 10.1)
          ..quadraticBezierTo(10.6, 13.7, 13.9, 15.4)
          ..lineTo(15.8, 13.2)
          ..lineTo(20.2, 14.6)
          ..lineTo(20.2, 17.8)
          ..quadraticBezierTo(20.2, 20.5, 17, 20.2)
          ..cubicTo(9.6, 19.5, 4.5, 14.4, 3.8, 7)
          ..quadraticBezierTo(3.5, 3.8, 6.2, 3.8)
          ..close();
        canvas.drawPath(p, stroke);
      case GruhaIcons.mail:
        rrect(3, 5.5, 18, 13, 2);
        poly([
          const Offset(3.5, 6.5),
          const Offset(12, 13.2),
          const Offset(20.5, 6.5),
        ]);
      case GruhaIcons.messageSquare:
        final p = Path()
          ..moveTo(4, 5.5)
          ..quadraticBezierTo(4, 4, 5.5, 4)
          ..lineTo(18.5, 4)
          ..quadraticBezierTo(20, 4, 20, 5.5)
          ..lineTo(20, 14.5)
          ..quadraticBezierTo(20, 16, 18.5, 16)
          ..lineTo(9, 16)
          ..lineTo(4, 20)
          ..close();
        canvas.drawPath(p, stroke);
      case GruhaIcons.calendar:
        rrect(3.5, 5.5, 17, 15, 2);
        line(3.5, 10, 20.5, 10);
        line(8, 3.2, 8, 7);
        line(16, 3.2, 16, 7);
      case GruhaIcons.clock:
        canvas.drawCircle(const Offset(12, 12), 9, stroke);
        poly([const Offset(12, 7), const Offset(12, 12), const Offset(15.5, 14)]);
      case GruhaIcons.send:
        poly([
          const Offset(21, 3),
          const Offset(10, 14),
        ]);
        poly([
          const Offset(21, 3),
          const Offset(14.5, 21),
          const Offset(10, 14),
          const Offset(3, 9.5),
        ], close: true);
      case GruhaIcons.mic:
        rrect(9, 3, 6, 11, 3);
        canvas.drawArc(
          const Rect.fromLTWH(5.5, 7, 13, 10),
          0,
          math.pi,
          false,
          stroke,
        );
        line(12, 17, 12, 21);
        line(8.5, 21, 15.5, 21);
      case GruhaIcons.scale:
        line(12, 4, 12, 20);
        line(7, 20, 17, 20);
        line(4, 7.5, 20, 7.5);
        poly([
          const Offset(4, 7.5),
          const Offset(1.8, 13.2),
          const Offset(6.2, 13.2),
        ], close: true);
        poly([
          const Offset(20, 7.5),
          const Offset(17.8, 13.2),
          const Offset(22.2, 13.2),
        ], close: true);
      case GruhaIcons.calculator:
        rrect(4.5, 3, 15, 18, 2);
        rrect(7.5, 6, 9, 4, 0.8);
        for (final x in [8.5, 12.0, 15.5]) {
          for (final y in [13.2, 16.5]) {
            canvas.drawCircle(Offset(x, y), 0.75, fill);
          }
        }
      case GruhaIcons.trendingUp:
        poly([
          const Offset(3.5, 16.5),
          const Offset(9.5, 10.5),
          const Offset(13.5, 14.5),
          const Offset(20.5, 7.5),
        ]);
        poly([
          const Offset(15.5, 7.5),
          const Offset(20.5, 7.5),
          const Offset(20.5, 12.5),
        ]);
      case GruhaIcons.tag:
        poly([
          const Offset(3.5, 11.5),
          const Offset(3.5, 4),
          const Offset(11, 4),
          const Offset(20.2, 13.2),
          const Offset(12.7, 20.7),
        ], close: true);
        canvas.drawCircle(const Offset(8, 8.5), 1.3, fill);
      case GruhaIcons.zap:
        poly([
          const Offset(13, 2.5),
          const Offset(4.5, 13.5),
          const Offset(11.5, 13.5),
          const Offset(10.5, 21.5),
          const Offset(19.5, 10.5),
          const Offset(12.5, 10.5),
        ], close: true);
      case GruhaIcons.star:
      case GruhaIcons.starFilled:
        final pts = <Offset>[];
        for (var i = 0; i < 10; i++) {
          final r = i.isEven ? 9.0 : 3.9;
          final a = -math.pi / 2 + i * math.pi / 5;
          pts.add(Offset(12 + math.cos(a) * r, 12 + math.sin(a) * r));
        }
        poly(pts, close: true, filled: icon == GruhaIcons.starFilled);
      case GruhaIcons.info:
        canvas.drawCircle(const Offset(12, 12), 9, stroke);
        line(12, 11.2, 12, 16.5);
        canvas.drawCircle(const Offset(12, 7.8), 0.9, fill);
      case GruhaIcons.alertTriangle:
        poly([
          const Offset(12, 3.8),
          const Offset(21, 19.5),
          const Offset(3, 19.5),
        ], close: true);
        line(12, 9.5, 12, 14);
        canvas.drawCircle(const Offset(12, 16.8), 0.9, fill);
      case GruhaIcons.alertCircle:
        canvas.drawCircle(const Offset(12, 12), 9, stroke);
        line(12, 7.5, 12, 12.8);
        canvas.drawCircle(const Offset(12, 16.2), 0.9, fill);
      case GruhaIcons.refresh:
        canvas.drawArc(
          const Rect.fromLTWH(4, 4, 16, 16),
          -math.pi * 0.25,
          math.pi * 1.55,
          false,
          stroke,
        );
        poly([
          const Offset(16.5, 4.5),
          const Offset(20.5, 4.5),
          const Offset(20.5, 8.5),
        ]);
      case GruhaIcons.logout:
        poly([
          const Offset(9.5, 4),
          const Offset(4.5, 4),
          const Offset(4.5, 20),
          const Offset(9.5, 20),
        ]);
        line(10, 12, 20, 12);
        poly([
          const Offset(15.5, 7.5),
          const Offset(20, 12),
          const Offset(15.5, 16.5),
        ]);
      case GruhaIcons.bookmark:
        poly([
          const Offset(6, 4),
          const Offset(18, 4),
          const Offset(18, 20.5),
          const Offset(12, 16),
          const Offset(6, 20.5),
        ], close: true);
      case GruhaIcons.fileText:
        poly([
          const Offset(6, 3.5),
          const Offset(14.5, 3.5),
          const Offset(18.5, 7.5),
          const Offset(18.5, 20.5),
          const Offset(6, 20.5),
        ], close: true);
        poly([
          const Offset(14.5, 3.5),
          const Offset(14.5, 7.5),
          const Offset(18.5, 7.5),
        ]);
        line(9, 12, 15.5, 12);
        line(9, 15.8, 15.5, 15.8);
      case GruhaIcons.upload:
        line(12, 15.5, 12, 4.5);
        poly([
          const Offset(7.5, 9),
          const Offset(12, 4.5),
          const Offset(16.5, 9),
        ]);
        poly([
          const Offset(4, 15.5),
          const Offset(4, 19.5),
          const Offset(20, 19.5),
          const Offset(20, 15.5),
        ]);
      case GruhaIcons.image:
        rrect(3.5, 4.5, 17, 15, 2);
        canvas.drawCircle(const Offset(8.5, 9.5), 1.5, stroke);
        poly([
          const Offset(4, 17.5),
          const Offset(9.5, 12.2),
          const Offset(13.5, 16),
          const Offset(16.2, 13.5),
          const Offset(20, 17.5),
        ]);
      case GruhaIcons.camera:
        poly([
          const Offset(3.5, 8.5),
          const Offset(7, 8.5),
          const Offset(9, 5.5),
          const Offset(15, 5.5),
          const Offset(17, 8.5),
          const Offset(20.5, 8.5),
          const Offset(20.5, 19),
          const Offset(3.5, 19),
        ], close: true);
        canvas.drawCircle(const Offset(12, 13.5), 3.3, stroke);
      case GruhaIcons.bed:
        line(3, 6, 3, 19);
        line(21, 11, 21, 19);
        line(3, 15.5, 21, 15.5);
        rrect(5.5, 10, 5, 3.2, 1);
        line(11.5, 11, 21, 11);
      case GruhaIcons.bath:
        line(3, 12, 21, 12);
        poly([
          const Offset(4.5, 12),
          const Offset(4.5, 16.5),
          const Offset(6.5, 18.5),
          const Offset(17.5, 18.5),
          const Offset(19.5, 16.5),
          const Offset(19.5, 12),
        ]);
        line(6.5, 12, 6.5, 6);
        canvas.drawArc(
          const Rect.fromLTWH(6.5, 4.5, 4, 3),
          math.pi,
          math.pi,
          false,
          stroke,
        );
      case GruhaIcons.maximize:
        poly([const Offset(4, 9), const Offset(4, 4), const Offset(9, 4)]);
        poly([const Offset(15, 4), const Offset(20, 4), const Offset(20, 9)]);
        poly([const Offset(20, 15), const Offset(20, 20), const Offset(15, 20)]);
        poly([const Offset(9, 20), const Offset(4, 20), const Offset(4, 15)]);
      case GruhaIcons.car:
        poly([
          const Offset(3.5, 13),
          const Offset(6, 7),
          const Offset(18, 7),
          const Offset(20.5, 13),
          const Offset(20.5, 18),
          const Offset(3.5, 18),
        ], close: true);
        canvas.drawCircle(const Offset(7.5, 15.2), 1.2, fill);
        canvas.drawCircle(const Offset(16.5, 15.2), 1.2, fill);
        line(3.5, 13, 20.5, 13);
      case GruhaIcons.bike:
        canvas.drawCircle(const Offset(6.2, 16.5), 3.3, stroke);
        canvas.drawCircle(const Offset(17.8, 16.5), 3.3, stroke);
        poly([
          const Offset(6.2, 16.5),
          const Offset(10.5, 10.5),
          const Offset(15.5, 10.5),
          const Offset(17.8, 16.5),
        ]);
        line(9, 10.5, 12.2, 16.5);
        line(14.5, 7.5, 17, 7.5);
      case GruhaIcons.navigation:
        poly([
          const Offset(3.5, 11.5),
          const Offset(20.5, 3.5),
          const Offset(12.5, 20.5),
          const Offset(10.5, 13.5),
        ], close: true);
      case GruhaIcons.externalLink:
        poly([
          const Offset(14, 4),
          const Offset(20, 4),
          const Offset(20, 10),
        ]);
        line(10.5, 13.5, 20, 4);
        poly([
          const Offset(18, 13.5),
          const Offset(18, 19.5),
          const Offset(4.5, 19.5),
          const Offset(4.5, 6),
          const Offset(10.5, 6),
        ]);
      case GruhaIcons.sun:
        canvas.drawCircle(const Offset(12, 12), 4.2, stroke);
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          line(
            12 + math.cos(a) * 6.8,
            12 + math.sin(a) * 6.8,
            12 + math.cos(a) * 9.2,
            12 + math.sin(a) * 9.2,
          );
        }
      case GruhaIcons.moon:
        final p = Path()
          ..moveTo(19.5, 14.5)
          ..arcToPoint(
            const Offset(9.5, 4.5),
            radius: const Radius.circular(8.2),
            clockwise: false,
          )
          ..arcToPoint(
            const Offset(19.5, 14.5),
            radius: const Radius.circular(6.5),
            clockwise: true,
          )
          ..close();
        canvas.drawPath(p, stroke);
      case GruhaIcons.monitor:
        rrect(3, 4.5, 18, 12, 2);
        line(8.5, 20, 15.5, 20);
        line(12, 16.5, 12, 20);
      case GruhaIcons.helpCircle:
        canvas.drawCircle(const Offset(12, 12), 9, stroke);
        final p = Path()
          ..moveTo(9.3, 9.2)
          ..quadraticBezierTo(9.5, 6.8, 12, 6.8)
          ..quadraticBezierTo(14.7, 6.8, 14.7, 9.1)
          ..quadraticBezierTo(14.7, 10.9, 12, 12)
          ..lineTo(12, 13.5);
        canvas.drawPath(p, stroke);
        canvas.drawCircle(const Offset(12, 16.7), 0.9, fill);
      case GruhaIcons.briefcase:
        rrect(3.5, 7.5, 17, 12.5, 2);
        poly([
          const Offset(8.5, 7.5),
          const Offset(8.5, 4.5),
          const Offset(15.5, 4.5),
          const Offset(15.5, 7.5),
        ]);
        line(3.5, 12.5, 20.5, 12.5);
      case GruhaIcons.users:
        canvas.drawCircle(const Offset(9.2, 8.2), 3.3, stroke);
        final p1 = Path()
          ..moveTo(3, 19.5)
          ..quadraticBezierTo(3, 14, 9.2, 14)
          ..quadraticBezierTo(15.4, 14, 15.4, 19.5);
        canvas.drawPath(p1, stroke);
        canvas.drawCircle(const Offset(16.6, 8.8), 2.5, stroke);
        final p2 = Path()
          ..moveTo(16.8, 14.2)
          ..quadraticBezierTo(21, 14.6, 21, 19.5);
        canvas.drawPath(p2, stroke);
      case GruhaIcons.wallet:
        rrect(3, 6, 18, 13, 2);
        rrect(14.5, 10.5, 6.5, 4, 1);
        canvas.drawCircle(const Offset(17.2, 12.5), 0.75, fill);
      case GruhaIcons.award:
        canvas.drawCircle(const Offset(12, 9), 5.5, stroke);
        poly([
          const Offset(8.8, 13.6),
          const Offset(7.5, 21),
          const Offset(12, 18.2),
          const Offset(16.5, 21),
          const Offset(15.2, 13.6),
        ]);
      case GruhaIcons.qrCode:
        rrect(3.5, 3.5, 6.5, 6.5, 1);
        rrect(14, 3.5, 6.5, 6.5, 1);
        rrect(3.5, 14, 6.5, 6.5, 1);
        canvas.drawRect(const Rect.fromLTWH(14, 14, 2.5, 2.5), fill);
        canvas.drawRect(const Rect.fromLTWH(18, 14, 2.5, 2.5), fill);
        canvas.drawRect(const Rect.fromLTWH(14, 18, 2.5, 2.5), fill);
        canvas.drawRect(const Rect.fromLTWH(18, 18, 2.5, 2.5), fill);
      case GruhaIcons.key:
        canvas.drawCircle(const Offset(8, 14), 4, stroke);
        line(11, 11, 20, 4);
        line(17.5, 6, 20.5, 9);
        line(15, 8.5, 17, 10.5);
      case GruhaIcons.globe:
        canvas.drawCircle(const Offset(12, 12), 9, stroke);
        line(3.3, 12, 20.7, 12);
        canvas.drawOval(
          const Rect.fromLTWH(8.2, 3.2, 7.6, 17.6),
          stroke,
        );
      case GruhaIcons.bookOpen:
        poly([
          const Offset(2.5, 5.5),
          const Offset(9, 5.5),
          const Offset(12, 7.5),
          const Offset(12, 19.5),
          const Offset(9, 17.5),
          const Offset(2.5, 17.5),
        ], close: true);
        poly([
          const Offset(21.5, 5.5),
          const Offset(15, 5.5),
          const Offset(12, 7.5),
          const Offset(12, 19.5),
          const Offset(15, 17.5),
          const Offset(21.5, 17.5),
        ], close: true);
      case GruhaIcons.barChart:
        line(4, 20, 20, 20);
        rrect(6, 12, 2.6, 8, 0.5);
        rrect(10.7, 6, 2.6, 14, 0.5);
        rrect(15.4, 9.5, 2.6, 10.5, 0.5);
      case GruhaIcons.checkSquare:
        rrect(4, 4, 16, 16, 2.5);
        poly([
          const Offset(8, 12.2),
          const Offset(10.8, 15),
          const Offset(16.2, 9.2),
        ]);
      case GruhaIcons.moreVertical:
        canvas.drawCircle(const Offset(12, 5.5), 1.3, fill);
        canvas.drawCircle(const Offset(12, 12), 1.3, fill);
        canvas.drawCircle(const Offset(12, 18.5), 1.3, fill);
      case GruhaIcons.utensils:
        line(7, 3.5, 7, 20.5);
        line(4.5, 3.5, 4.5, 9);
        line(9.5, 3.5, 9.5, 9);
        canvas.drawArc(
          const Rect.fromLTWH(4.5, 7, 5, 4),
          0,
          math.pi,
          false,
          stroke,
        );
        line(17, 11.5, 17, 20.5);
        final sp = Path()
          ..moveTo(17, 3.5)
          ..quadraticBezierTo(20, 5.5, 19.5, 9.5)
          ..quadraticBezierTo(18.5, 11.5, 17, 11.5)
          ..quadraticBezierTo(15.5, 11.5, 14.5, 9.5)
          ..quadraticBezierTo(14, 5.5, 17, 3.5)
          ..close();
        canvas.drawPath(sp, stroke);
      case GruhaIcons.wifi:
        canvas.drawArc(
          const Rect.fromLTWH(2.5, 6.5, 19, 14),
          -math.pi * 0.78,
          math.pi * 0.56,
          false,
          stroke,
        );
        canvas.drawArc(
          const Rect.fromLTWH(6.5, 10.5, 11, 9),
          -math.pi * 0.78,
          math.pi * 0.56,
          false,
          stroke,
        );
        canvas.drawCircle(const Offset(12, 18), 1.2, fill);
      case GruhaIcons.droplets:
        final p = Path()
          ..moveTo(12, 3.5)
          ..cubicTo(12, 3.5, 6, 10.5, 6, 14.5)
          ..arcToPoint(
            const Offset(18, 14.5),
            radius: const Radius.circular(6),
            clockwise: false,
          )
          ..cubicTo(18, 10.5, 12, 3.5, 12, 3.5)
          ..close();
        canvas.drawPath(p, stroke);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GruhaIconPainter old) =>
      old.icon != icon || old.color != color || old.strokeWidth != strokeWidth;
}


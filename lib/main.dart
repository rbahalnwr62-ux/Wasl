import 'dart:math' as math;
import 'package:flutter/material.dart';

void main() => runApp(const SudanLifeApp());

const sand = Color(0xFFE8C994);
const deepGreen = Color(0xFF174B3A);
const nileBlue = Color(0xFF258DA8);

class SudanLifeApp extends StatelessWidget {
  const SudanLifeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'السودان الواقعي',
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(seedColor: deepGreen, brightness: Brightness.dark),
        scaffoldBackgroundColor: const Color(0xFF101A18),
        useMaterial3: true,
      ),
      home: const GameScreen(),
    );
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  Offset player = const Offset(.48, .60);
  Offset car = const Offset(.70, .48);
  String mode = 'walk';
  String mission = 'استكشف ضفاف النيل';
  int coins = 120;
  double day = .72;

  void move(double dx, double dy) {
    setState(() {
      final speed = mode == 'drive' ? .035 : .018;
      final next = player + Offset(dx * speed, dy * speed);
      player = Offset(next.dx.clamp(.06, .94).toDouble(), next.dy.clamp(.12, .92).toDouble());
      if ((player - const Offset(.50, .34)).distance < .10) {
        mission = 'وصلت إلى ضفاف النيل — أحسنت!';
        coins += 10;
      }
    });
  }

  void interact() {
    setState(() {
      if ((player - car).distance < .18 || mode == 'drive') {
        mode = mode == 'drive' ? 'walk' : 'drive';
        mission = mode == 'drive' ? 'قد سيارتك واستكشف المدينة' : 'ترجل وتابع الاستكشاف';
      } else {
        mission = 'اقترب من السيارة للتفاعل معها';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: SudanWorldPainter(player: player, car: car, day: day))),
            Positioned(
              top: 12, left: 14, right: 14,
              child: Row(children: [
                _glass(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('السودان الواقعي', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                  Text(mode == 'drive' ? 'وضع القيادة' : 'وضع الاستكشاف', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                ])),
                const Spacer(),
                _glass(Row(children: [const Icon(Icons.monetization_on, color: Color(0xFFFFD166), size: 18), const SizedBox(width: 5), Text('$coins')]))
              ]),
            ),
            Positioned(top: 83, right: 14, child: _glass(Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.flag, color: Color(0xFFFFD166), size: 17),
              const SizedBox(width: 6),
              SizedBox(width: 190, child: Text(mission, textAlign: TextAlign.right, style: const TextStyle(fontSize: 12))),
            ]))),
            Positioned(left: 18, bottom: 22, child: _controls()),
            Positioned(right: 18, bottom: 34, child: Column(children: [
              _actionButton(Icons.directions_car, mode == 'drive' ? 'ترجل' : 'قيادة', interact),
              const SizedBox(height: 12),
              _actionButton(Icons.wb_sunny_outlined, 'الوقت', () => setState(() => day = (day + .22) % 1)),
            ])),
            Positioned(left: 14, top: 142, child: _glass(const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('الخرطوم • السودان', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              Text('عالم تجريبي مفتوح', style: TextStyle(color: Colors.white60, fontSize: 10)),
            ]))),
          ],
        ),
      ),
    );
  }

  Widget _glass(Widget child) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
    decoration: BoxDecoration(color: const Color(0xD91A2925), borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white.withValues(alpha: .14))),
    child: child,
  );

  Widget _actionButton(IconData icon, String label, VoidCallback onTap) => Material(
    color: const Color(0xE6203931), borderRadius: BorderRadius.circular(18),
    child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(18),
      child: SizedBox(width: 66, height: 66, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, color: const Color(0xFFFFD166), size: 25), const SizedBox(height: 3),
        Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
      ]))),
  );

  Widget _controls() => Column(children: [
    _pad(Icons.keyboard_arrow_up, 0, -1),
    Row(children: [_pad(Icons.keyboard_arrow_left, -1, 0), const SizedBox(width: 8), _pad(Icons.keyboard_arrow_down, 0, 1), const SizedBox(width: 8), _pad(Icons.keyboard_arrow_right, 1, 0)]),
  ]);

  Widget _pad(IconData icon, double dx, double dy) => GestureDetector(
    onTap: () => move(dx, dy),
    onLongPress: () => move(dx, dy),
    child: Container(width: 48, height: 46, margin: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: const Color(0xD91A2925), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white24)),
      child: Icon(icon, color: Colors.white, size: 28)),
  );
}

class SudanWorldPainter extends CustomPainter {
  final Offset player;
  final Offset car;
  final double day;
  SudanWorldPainter({required this.player, required this.car, required this.day});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final sky = Color.lerp(const Color(0xFF172C35), const Color(0xFF7DB7C2), day)!;
    canvas.drawRect(Offset.zero & size, Paint()..color = sky);
    final ground = Paint()..color = const Color(0xFFC5A16D);
    canvas.drawRect(Rect.fromLTWH(0, h*.28, w, h*.72), ground);
    _river(canvas, w, h);
    _road(canvas, w, h);
    final rng = math.Random(19);
    for (int i=0; i<30; i++) {
      final x = rng.nextDouble()*w, y = h*(.35+rng.nextDouble()*.58);
      if (x>w*.65 && y<h*.57) continue;
      _building(canvas, Offset(x,y), 22+rng.nextDouble()*24, 18+rng.nextDouble()*22, i.isEven);
    }
    _palm(canvas, Offset(w*.12,h*.48), 1.0);
    _palm(canvas, Offset(w*.83,h*.35), .8);
    _palm(canvas, Offset(w*.90,h*.75), .7);
    _car(canvas, Offset(car.dx*w, car.dy*h));
    _person(canvas, Offset(player.dx*w, player.dy*h));
    final sun = Paint()..color = const Color(0xFFFFD98B).withValues(alpha: .9);
    canvas.drawCircle(Offset(w*.82,h*.19), 25, sun);
    final shade = Paint()..color = Colors.black.withValues(alpha: .10);
    canvas.drawRect(Rect.fromLTWH(0,h*.28,w,5), shade);
  }

  void _river(Canvas c, double w, double h) {
    final p = Path()..moveTo(0,h*.22)..cubicTo(w*.22,h*.34,w*.30,h*.18,w*.53,h*.27)..cubicTo(w*.73,h*.35,w*.83,h*.19,w,h*.25)..lineTo(w,h*.39)..cubicTo(w*.75,h*.34,w*.65,h*.47,w*.45,h*.37)..cubicTo(w*.25,h*.30,w*.16,h*.43,0,h*.36)..close();
    c.drawPath(p, Paint()..color = nileBlue);
    final shine = Paint()..color = Colors.white.withValues(alpha: .18)..strokeWidth=2;
    for(int i=0;i<12;i++){ final x=i*w/12; c.drawLine(Offset(x,h*.29),Offset(x+25,h*.30),shine); }
  }

  void _road(Canvas c,double w,double h) {
    final p=Path()..moveTo(w*.35,h)..lineTo(w*.43,h*.42)..lineTo(w*.55,h*.42)..lineTo(w*.68,h)..close();
    c.drawPath(p,Paint()..color=const Color(0xFF655C4E));
    final dash=Paint()..color=const Color(0xFFE8D7AC)..strokeWidth=3;
    for(int i=0;i<5;i++){ final y=h*(.52+i*.12); c.drawLine(Offset(w*(.49-i*.012),y),Offset(w*(.50-i*.012),y+18),dash); }
  }

  void _building(Canvas c,Offset p,double width,double height,bool light) {
    c.drawOval(Rect.fromCenter(center: Offset(p.dx,p.dy+height*.38),width:width*1.5,height:8),Paint()..color=Colors.black.withValues(alpha:.15));
    c.drawRect(Rect.fromLTWH(p.dx-width/2,p.dy-height,width,height),Paint()..color=light?const Color(0xFFE8D7B7):const Color(0xFFB88D60));
    c.drawRect(Rect.fromLTWH(p.dx-width/2,p.dy-height,width,5),Paint()..color=const Color(0xFF8E6849));
    c.drawRect(Rect.fromLTWH(p.dx-4,p.dy-13,8,13),Paint()..color=const Color(0xFF594737));
    c.drawRect(Rect.fromLTWH(p.dx-width*.32,p.dy-height*.72,7,8),Paint()..color=const Color(0xFF6B9A9A));
  }

  void _palm(Canvas c,Offset p,double s) {
    final trunk=Paint()..color=const Color(0xFF765238)..strokeWidth=5*s..strokeCap=StrokeCap.round;
    c.drawLine(p, p+Offset(0,-38*s),trunk);
    final leaf=Paint()..color=const Color(0xFF376B43)..strokeWidth=4*s..strokeCap=StrokeCap.round;
    for(int i=0;i<7;i++){final a=i*math.pi/3.5; c.drawLine(p+Offset(0,-38*s),p+Offset(math.cos(a)*25*s,-38*s+math.sin(a)*16*s),leaf);}
  }

  void _car(Canvas c,Offset p) {
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center:p,width:34,height:20),const Radius.circular(6)),Paint()..color=const Color(0xFFB94D3D));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center:p+const Offset(0,-2),width:18,height:13),const Radius.circular(4)),Paint()..color=const Color(0xFF9BC7CE));
    final wheel=Paint()..color=const Color(0xFF202322);
    for(final dx in [-11.0,11.0]){c.drawCircle(p+Offset(dx,-9),3,wheel);c.drawCircle(p+Offset(dx,9),3,wheel);}
  }

  void _person(Canvas c,Offset p) {
    c.drawOval(Rect.fromCenter(center:p+const Offset(0,12),width:20,height:7),Paint()..color=Colors.black.withValues(alpha:.22));
    c.drawCircle(p+const Offset(0,-10),6,Paint()..color=const Color(0xFF6D4532));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center:p+const Offset(0,2),width:13,height:22),const Radius.circular(5)),Paint()..color=const Color(0xFFF1E8D5));
  }

  @override
  bool shouldRepaint(covariant SudanWorldPainter old) => old.player!=player || old.car!=car || old.day!=day;
}

// APK build workflow trigger.

import 'dart:math' as m;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

void main() => runApp(const BopApp());

class BopApp extends StatelessWidget {
  const BopApp({super.key});
  @override
  Widget build(BuildContext c) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          colorSchemeSeed: const Color(0xFF8AA4F0),
          scaffoldBackgroundColor: const Color(0xFF17191D),
        ),
        home: const Editor(),
      );
}

class KF {
  double t, r;
  KF(this.t, this.r);
}

class Bone {
  String name;
  int p;
  double len, base, bop, w;
  bool head;
  List<KF> kf = [];
  Bone(this.name, this.p, this.len, this.base,
      {this.bop = 0, this.w = 18, this.head = false});

  double at(double t) {
    if (kf.isEmpty) return 0;
    if (t <= kf.first.t) return kf.first.r;
    if (t >= kf.last.t) return kf.last.r;
    int i = 0;
    while (kf[i + 1].t < t) {
      i++;
    }
    final a = kf[i], b = kf[i + 1];
    var u = (t - a.t) / (b.t - a.t);
    u = u * u * (3 - 2 * u);
    return a.r + (b.r - a.r) * u;
  }

  void put(double t, double r) {
    final i = kf.indexWhere((k) => (k.t - t).abs() < .04);
    if (i < 0) {
      kf.add(KF(t, r));
      kf.sort((a, b) => a.t.compareTo(b.t));
    } else {
      kf[i].r = r;
    }
  }
}

class Fx {
  String type;
  double t, d;
  Fx(this.type, this.t, this.d);
}

const fxNames = {
  'shake': 'Shake',
  'shakeh': 'Shake horizontal',
  'shakev': 'Shake vertical',
  'rumble': 'Rumble',
  'twist': 'Twist',
  'punchin': 'Zoom punch in',
  'punchout': 'Zoom punch out',
  'flash': 'Flash',
  'glitch': 'Glitch',
  'whip': 'Transition whip',
  'spin': 'Transition spin',
  'zoomthru': 'Transition zoom',
  'fade': 'Transition fondu',
  'wipe': 'Transition wipe',
  'iris': 'Transition iris',
};
const fxDur = {
  'shake': .35, 'shakeh': .35, 'shakev': .35, 'rumble': .6, 'twist': .4,
  'punchin': .3, 'punchout': .3, 'flash': .25, 'glitch': .4, 'whip': .5,
  'spin': .8, 'zoomthru': .7, 'fade': .6, 'wipe': .6, 'iris': .8,
};

double nrm(double a) => ((a + 180) % 360 + 360) % 360 - 180;

class Editor extends StatefulWidget {
  const Editor({super.key});
  @override
  State<Editor> createState() => _E();
}

class _E extends State<Editor> with SingleTickerProviderStateMixin {
  final bones = <Bone>[
    Bone('hanche', -1, 0, 0),
    Bone('torse', 0, 150, 0, bop: 4, w: 34),
    Bone('tête', 1, 70, 0, bop: 10, head: true),
    Bone('bras G', 1, 120, -120, bop: 25),
    Bone('bras D', 1, 120, 120, bop: -25),
    Bone('jambe G', 0, 150, -175, w: 22),
    Bone('jambe D', 0, 150, 175, w: 22),
  ];
  final fx = <Fx>[];
  int sel = 1;
  double t = 0, dur = 8, bpm = 120, shake = .6, punch = .12;
  bool playing = false, struct = true;
  List<Offset> pos = [];
  List<double> ang = [];
  Size sz = Size.zero;
  late final Ticker tk;
  Duration? lp;

  @override
  void initState() {
    super.initState();
    tk = createTicker((d) {
      final dt = lp == null ? 0.0 : (d - lp!).inMicroseconds / 1e6;
      lp = d;
      if (!playing) return;
      setState(() {
        t += dt;
        if (t >= dur) t = 0;
      });
    })
      ..start();
  }

  @override
  void dispose() {
    tk.dispose();
    super.dispose();
  }

  double get pulse => playing ? m.exp(-(t % (60 / bpm)) * 9) : 0;

  double rn(int k) {
    final x = m.sin((t * 60).floor() * 12.9898 + k * 78.233) * 43758.5453;
    return x - x.floor() - .5;
  }

  void solve(double p) {
    pos = [];
    ang = [];
    for (final b in bones) {
      final pa = b.p < 0 ? 0.0 : ang[b.p];
      final a = pa + b.base + b.at(t) + b.bop * p;
      final r = a * m.pi / 180;
      final s = b.p < 0 ? Offset.zero : pos[b.p];
      pos.add(s + Offset(m.sin(r), -m.cos(r)) * b.len);
      ang.add(a);
    }
  }

  Offset get c0 => Offset(sz.width / 2, sz.height * .6);

  void pick(Offset q) {
    if (playing) return;
    var best = 36.0;
    for (var i = 1; i < bones.length; i++) {
      final d = (pos[i] - (q - c0)).distance;
      if (d < best) {
        best = d;
        sel = i;
      }
    }
    setState(() {});
  }

  void drag(Offset q) {
    if (playing || sel == 0) return;
    final b = bones[sel];
    final v = (q - c0) - pos[b.p];
    final w = m.atan2(v.dx, -v.dy) * 180 / m.pi;
    final pa = ang[b.p];
    setState(() {
      if (struct) {
        b.len = v.distance.clamp(20.0, 320.0);
        b.base = nrm(w - pa - b.at(t));
      } else {
        b.put(t, nrm(w - pa - b.base));
      }
    });
  }

  void add() => setState(() {
        bones.add(Bone('os ${bones.length}', sel, 80, 0));
        sel = bones.length - 1;
      });

  void del() {
    if (sel == 0 || bones.any((b) => b.p == sel)) return;
    setState(() {
      bones.removeAt(sel);
      for (final b in bones) {
        if (b.p > sel) b.p--;
      }
      sel = sel - 1;
    });
  }

  void fxAdd(String ty) => setState(() => fx.add(Fx(ty, t, fxDur[ty] ?? .4)));

  void fxDel() => setState(() => fx.removeWhere((a) => t >= a.t - .05 && t <= a.t + a.d));

  void kfAdd() => setState(() => bones[sel].put(t, bones[sel].at(t)));

  void kfDel() => setState(() => bones[sel].kf.removeWhere((k) => (k.t - t).abs() < .15));

  Widget sl(String l, double v, double a, double b, void Function(double) f) =>
      Row(children: [
        SizedBox(width: 84, child: Text(l)),
        Expanded(
            child: Slider(
                value: v.clamp(a, b), min: a, max: b, onChanged: (x) => setState(() => f(x)))),
      ]);

  @override
  Widget build(BuildContext context) {
    solve(pulse);
    final b = bones[sel];
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: LayoutBuilder(builder: (c, bc) {
              sz = Size(bc.maxWidth, bc.maxHeight);
              return GestureDetector(
                onPanStart: (d) => pick(d.localPosition),
                onPanUpdate: (d) => drag(d.localPosition),
                child: CustomPaint(size: sz, painter: P(this)),
              );
            }),
          ),
          SizedBox(height: 40, child: CustomPaint(painter: TP(this), size: Size.infinite)),
          Slider(value: t.clamp(0, dur), max: dur, onChanged: (v) => setState(() {
                t = v;
                playing = false;
              })),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              IconButton(
                  icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                  onPressed: () => setState(() => playing = !playing)),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Structure')),
                  ButtonSegment(value: false, label: Text('Pose')),
                ],
                selected: {struct},
                onSelectionChanged: (s) => setState(() => struct = s.first),
              ),
              IconButton(tooltip: 'Ajouter un os', icon: const Icon(Icons.add), onPressed: add),
              IconButton(tooltip: 'Supprimer l’os', icon: const Icon(Icons.remove), onPressed: del),
              PopupMenuButton<String>(
                tooltip: 'Effet ou transition ici',
                icon: const Icon(Icons.auto_awesome),
                onSelected: fxAdd,
                itemBuilder: (c) => fxNames.entries
                    .map((e) => PopupMenuItem(value: e.key, child: Text(e.value)))
                    .toList(),
              ),
              IconButton(tooltip: 'Supprimer l’effet', icon: const Icon(Icons.layers_clear), onPressed: fxDel),
              IconButton(tooltip: 'Keyframe ici', icon: const Icon(Icons.diamond_outlined), onPressed: kfAdd),
              IconButton(tooltip: 'Supprimer keyframe', icon: const Icon(Icons.heart_broken_outlined), onPressed: kfDel),
            ]),
          ),
          SizedBox(
            height: 150,
            child: ListView(padding: const EdgeInsets.symmetric(horizontal: 12), children: [
              Text(b.name),
              sl('Longueur', b.len, 20, 320, (x) => b.len = x),
              sl('Épaisseur', b.w, 6, 60, (x) => b.w = x),
              sl('Bop (°)', b.bop, -60, 60, (x) => b.bop = x),
              sl('BPM', bpm, 60, 200, (x) => bpm = x),
              sl('Shake', shake, 0, 2, (x) => shake = x),
              sl('Zoom punch', punch, 0, .5, (x) => punch = x),
            ]),
          ),
        ]),
      ),
    );
  }
}

class P extends CustomPainter {
  final _E s;
  P(this.s);

  void body(Canvas cv, Color? tint, Offset o) {
    cv.save();
    cv.translate(o.dx, o.dy);
    final f = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (var i = 1; i < s.bones.length; i++) {
      final b = s.bones[i];
      final a = s.pos[b.p], e = s.pos[i];
      final col = tint ??
          (i == s.sel && !s.playing ? const Color(0xFF8AA4F0) : const Color(0xFFE4E6EA));
      f
        ..color = col
        ..strokeWidth = b.w;
      cv.drawLine(a, e, f);
      if (b.head) cv.drawCircle(Offset.lerp(a, e, .5)!, b.len * .5, Paint()..color = col);
    }
    if (!s.playing && tint == null) {
      for (final p in s.pos) {
        cv.drawCircle(p, 6, Paint()..color = const Color(0xFF17191D));
      }
    }
    cv.restore();
  }

  @override
  void paint(Canvas cv, Size z) {
    final p = s.pulse;
    double dx = 0, dy = 0, rot = 0, zm = 1, flash = 0, fade = 0, glitch = 0, ou = 0;
    String? over;
    if (s.playing) {
      dx = s.rn(1) * p * s.shake * 30;
      dy = s.rn(2) * p * s.shake * 30;
      zm = 1 + p * s.punch;
      for (final a in s.fx) {
        if (s.t < a.t || s.t > a.t + a.d) continue;
        final u = (s.t - a.t) / a.d, e = 1 - u;
        final k = u < .5 ? u * 2 : (1 - u) * 2;
        switch (a.type) {
          case 'shake':
            dx += s.rn(1) * e * 70;
            dy += s.rn(2) * e * 70;
          case 'shakeh':
            dx += s.rn(1) * e * 110;
          case 'shakev':
            dy += s.rn(2) * e * 110;
          case 'rumble':
            dx += m.sin(s.t * 90) * e * 30;
            dy += m.cos(s.t * 70) * e * 30;
          case 'twist':
            rot += s.rn(3) * e * .3;
          case 'punchin':
            zm *= 1 + e * .4;
          case 'punchout':
            zm *= 1 - e * .3;
          case 'flash':
            flash = m.max(flash, e);
          case 'glitch':
            glitch = m.max(glitch, e);
            dx += s.rn(4) * e * 20;
          case 'whip':
            dx += (u < .5 ? -1 : 1) * k * k * z.width * 1.1;
          case 'spin':
            rot += u * u * (3 - 2 * u) * 2 * m.pi;
            zm *= 1 + m.sin(m.pi * u) * .7;
          case 'zoomthru':
            zm *= 1 + k * k * k * 2.5;
            flash = m.max(flash, k * k * k);
          case 'fade':
            fade = m.max(fade, k);
          case 'wipe':
          case 'iris':
            over = a.type;
            ou = u;
        }
      }
    }
    cv.save();
    cv.translate(z.width / 2 + dx, z.height / 2 + dy);
    cv.rotate(rot);
    cv.scale(m.max(zm, .1));
    cv.translate(s.c0.dx - z.width / 2, s.c0.dy - z.height / 2);
    if (glitch > 0) {
      body(cv, const Color(0x99FF3355), Offset(glitch * 25, 0));
      body(cv, const Color(0x9933DDFF), Offset(-glitch * 25, 0));
    }
    body(cv, null, Offset.zero);
    cv.restore();
    if (flash > 0) {
      cv.drawRect(Offset.zero & z, Paint()..color = Colors.white.withOpacity(flash.clamp(0, 1)));
    }
    if (fade > 0) {
      cv.drawRect(Offset.zero & z, Paint()..color = Colors.black.withOpacity(fade.clamp(0, 1)));
    }
    if (over == 'wipe') {
      var l = 0.0, r = z.width;
      if (ou < .5) {
        r = ou * 2 * z.width;
      } else {
        l = (ou - .5) * 2 * z.width;
      }
      cv.drawRect(Rect.fromLTRB(l, 0, r, z.height), Paint()..color = const Color(0xFF8AA4F0));
    } else if (over == 'iris') {
      final rad = (1 - 2 * ou).abs() * z.longestSide * .8;
      final path = Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & z),
        Path()..addOval(Rect.fromCircle(center: Offset(z.width / 2, z.height / 2), radius: rad)),
      );
      cv.drawPath(path, Paint()..color = Colors.black);
    }
  }

  @override
  bool shouldRepaint(covariant P o) => true;
}

class TP extends CustomPainter {
  final _E s;
  TP(this.s);
  @override
  void paint(Canvas cv, Size z) {
    double x(double t) => t / s.dur * z.width;
    final l = Paint()..color = const Color(0xFF6B717C);
    final bp = 60 / s.bpm;
    for (var k = 0.0; k < s.dur; k += bp) {
      cv.drawLine(Offset(x(k), z.height * .72), Offset(x(k), z.height), l);
    }
    final fp = Paint()..color = const Color(0xFFE4E6EA);
    for (final a in s.fx) {
      cv.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x(a.t), 0, m.max(4, x(a.d)), 8), const Radius.circular(2)),
          fp);
    }
    final d = Paint()..color = const Color(0xFF8AA4F0);
    for (final k in s.bones[s.sel].kf) {
      cv.save();
      cv.translate(x(k.t), z.height * .45);
      cv.rotate(.785);
      cv.drawRect(const Rect.fromLTWH(-5, -5, 10, 10), d);
      cv.restore();
    }
    cv.drawRect(Rect.fromLTWH(x(s.t) - 1, 0, 2, z.height), Paint()..color = const Color(0xFFE4E6EA));
  }

  @override
  bool shouldRepaint(covariant TP o) => true;
}

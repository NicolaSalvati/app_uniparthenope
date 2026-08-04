import 'dart:io';
import 'dart:math' show pi;
import 'dart:ui' as ui;

import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/utilityFunctions/date_parsing.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Design system fedele al prototipo HTML "version2 design" (frame 390x844).
///
/// Token 1:1 con il CSS del prototipo:
///   --ink #16283D  --ink-soft #5F7288  --ink-faint #93A2B4
///   --blue #4A8FBE --blue-deep #1B4D72 --blue-pale #E3F1FA --blue-mid #BEE2F6
///   --green #35785A --green-pale #E3F2EA --green-mid #A8D6C1
///   --coral #D2564B --coral-pale #FBE7E5
///   --canvas #F5FAFD --card #FFFFFF --line #E4ECF3
/// Blu unico della home (stesso valore di `kHomeBlue` in home.dart): serve
/// qui alla card della matricola e all'avviso "copiata".
const Color kStudentBlue = Color(0xFF2A4C6F);

const double studentFrameWidth = 390;
const double studentFrameHeight = 844;

// Come AppColors in main.dart: getter invece di `static const`, cosi'
// dipendono da AppTheme.isDark. Stessa sintassi di chiamata di prima
// (`kGreenMid`, non `kGreenMid()`), nessun punto d'uso da toccare.
Color get kGreenMid =>
    AppTheme.isDark ? const Color(0xFF2E5C46) : const Color(0xFFA8D6C1);
Color get kCoralPale =>
    AppTheme.isDark ? const Color(0xFF3A241F) : const Color(0xFFF5E1DC);

// Rosso "pericolo" (uscita dall'account, azioni distruttive): un rosso vero
// e sobrio. Il colore di errore in modalita' scura vira all'arancione e su
// un'azione seria come il logout risultava sgradevole, quasi allegro.
Color get kDangerColor =>
    AppTheme.isDark ? const Color(0xFFC0524C) : const Color(0xFFA8352E);
Color get kDangerPale =>
    AppTheme.isDark ? const Color(0xFF241413) : const Color(0xFFF7E7E5);

// Token del mockup "pergamena e oro" (all-screen.html)
Color get kGold => AppColors.primaryDarkColor;
Color get kGoldSoft => AppColors.primaryMidColor;
Color get kGoldPale => AppColors.primaryPaleColor;
Color get kSage => AppColors.greenColor;
Color get kSageSoft => AppColors.greenPale;
Color get kCoral => AppColors.errorColor;
Color get kCoralSoft => kCoralPale;
Color get kParchment => AppColors.canvasColor;
Color get kLodeGreen =>
    AppTheme.isDark ? const Color(0xFF7FCB9E) : const Color(0xFF2E5F45);

/// `--shadow: 0 1px 2px rgba(22,40,61,.05), 0 14px 30px -16px rgba(22,40,61,.30)`
/// In dark mode un'ombra scura sotto una card scura e' invisibile: la
/// variante scura e' un glow chiaro molto tenue, l'elevazione percepita si
/// affida di piu' al bordo (`AppColors.lineColor`, gia' presente sulle
/// `StudentCard`).
List<BoxShadow> get studentShadow => AppTheme.isDark
    ? const [
        BoxShadow(color: Color(0x14FFFFFF), blurRadius: 2, offset: Offset(0, 1)),
        BoxShadow(
          color: Color(0x1FFFFFFF),
          blurRadius: 30,
          spreadRadius: -18,
          offset: Offset(0, 14),
        ),
      ]
    : const [
        BoxShadow(color: Color(0x0D173F60), blurRadius: 2, offset: Offset(0, 1)),
        BoxShadow(
          color: Color(0x4D173F60),
          blurRadius: 30,
          spreadRadius: -16,
          offset: Offset(0, 14),
        ),
      ];

/// `--shadow-sm: 0 1px 2px rgba(22,40,61,.04), 0 6px 14px -10px rgba(22,40,61,.22)`
List<BoxShadow> get studentShadowSm => AppTheme.isDark
    ? const [
        BoxShadow(color: Color(0x0FFFFFFF), blurRadius: 2, offset: Offset(0, 1)),
        BoxShadow(
          color: Color(0x17FFFFFF),
          blurRadius: 14,
          spreadRadius: -11,
          offset: Offset(0, 6),
        ),
      ]
    : const [
        BoxShadow(color: Color(0x0A173F60), blurRadius: 2, offset: Offset(0, 1)),
        BoxShadow(
          color: Color(0x38173F60),
          blurRadius: 14,
          spreadRadius: -10,
          offset: Offset(0, 6),
        ),
      ];

/// `linear-gradient(168deg, #12405F 0%, var(--blue-deep) 45%, var(--blue) 100%)`
LinearGradient get studentHeroGradient => LinearGradient(
      begin: const Alignment(-0.14, -1),
      end: const Alignment(0.14, 1),
      colors: [AppColors.primaryDarkColor, AppColors.primaryColor],
    );

/// Font "Fraunces" del prototipo: serif per i numeri e i titoli.
const String kDisplayFont = 'serif';

TextStyle displayStyle({
  double size = 16.5,
  FontWeight weight = FontWeight.w700,
  Color? color,
  double? height,
  double? letterSpacing,
}) =>
    TextStyle(
      fontFamily: kDisplayFont,
      fontSize: size,
      fontWeight: weight,
      color: color ?? AppColors.inkColor,
      height: height,
      letterSpacing: letterSpacing,
    );

// ---------------------------------------------------------------------------
// Frame
// ---------------------------------------------------------------------------


/// Converte le date dell'API/Esse3 (ISO, dd/MM/yyyy, dd-MM-yyyy, yyyy/MM/dd)
/// in DateTime; restituisce null se il valore non e' interpretabile.
/// Alias storico: l'implementazione vive in `utilityFunctions/date_parsing.dart`
/// cosi' provider, service e UI usano lo stesso identico parser.
DateTime? parseStudentDate(Object? valore) => parseEsse3Date(valore);

class StudentFrame extends StatefulWidget {
  final Widget child;
  final Widget? bottomNavigationBar;
  final Color? backgroundColor;

  /// Con `false` la pagina NON si accorcia all'apertura della tastiera: il
  /// layout resta fermo e la tastiera ci passa sopra (serve al login, dove
  /// il foglio non deve saltare in alto mentre si digita).
  final bool resizeToAvoidBottomInset;

  const StudentFrame({
    super.key,
    required this.child,
    this.bottomNavigationBar,
    this.backgroundColor,
    this.resizeToAvoidBottomInset = true,
  });

  @override
  State<StudentFrame> createState() => _StudentFrameState();
}

class _StudentFrameState extends State<StudentFrame> {
  @override
  Widget build(BuildContext context) {
    final contenuto = SizedBox.expand(child: widget.child);

    return Scaffold(
      backgroundColor: widget.backgroundColor ?? AppColors.canvasColor,
      resizeToAvoidBottomInset: widget.resizeToAvoidBottomInset,
      extendBody: true,
      // Il contenuto passa INTATTO sotto la barra: il vetro (nativo su iOS,
      // replicato altrove) deve avere qualcosa da rifrangere.
      body: contenuto,
      bottomNavigationBar: widget.bottomNavigationBar,
    );
  }
}

/// Padding inferiore per i contenuti scrollabili: nel CSS `.content` ha
/// `padding: 22px 20px 104px` per non finire sotto la navbar flottante.
const EdgeInsets studentContentPadding = EdgeInsets.fromLTRB(20, 22, 20, 118);

// ---------------------------------------------------------------------------
// Hero (`.hero`, `.hero-glow`, `.hero-skyline`, `.eyebrow`, `.hero h1`)
// ---------------------------------------------------------------------------

class StudentHero extends StatelessWidget {
  final String eyebrow;
  final String title;
  final double height;
  final bool back;
  final Widget? trailing;
  final Widget? child;

  /// Spazio sotto il titolo: nel prototipo `.hero-space` vale 32px e serve a
  /// far scendere il `.dock` sopra il bordo del gradiente.
  final double bottomSpace;

  /// Spazio tra la riga superiore (back / foto) e il blocco saluto + titolo.
  final double titleGap;

  /// Spazio sopra la riga superiore (sotto la status bar).
  final double topSpace;

  /// Azione personalizzata del bottone indietro.
  final VoidCallback? onBack;

  /// Profilo di edifici in filigrana sul fondo dell'header. Si puo'
  /// spegnere quando l'header deve restare una superficie blu pulita.
  final bool skyline;

  /// Tinta unita al posto del gradiente di default. Quando e' valorizzata
  /// sparisce anche l'alone luminoso: la fascia resta una superficie piatta.
  final Color? background;

  /// Corpo del titolo (nome). Nella home vale 21: stessa misura dei titoli
  /// di sezione, cosi' la gerarchia della schermata resta coerente.
  final double titleSize;

  /// Spazio fra il saluto e il nome.
  final double eyebrowGap;

  /// Margine orizzontale del contenuto dentro la fascia.
  final double horizontalPadding;

  /// Spazio riservato a destra per la foto che galleggia (evita che un nome
  /// lungo ci finisca sotto).
  final double trailingReserve;

  const StudentHero({
    super.key,
    required this.eyebrow,
    required this.title,
    this.height = 176,
    this.back = true,
    this.trailing,
    this.child,
    this.bottomSpace = 32,
    this.titleGap = 12,
    this.topSpace = 6,
    this.onBack,
    this.skyline = true,
    this.background,
    this.titleSize = 25,
    this.eyebrowGap = 4,
    this.horizontalPadding = 22,
    this.trailingReserve = 74,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: height),
      decoration: background != null
          ? BoxDecoration(color: background)
          : BoxDecoration(gradient: studentHeroGradient),
      child: Stack(
        children: [
          if (background == null)
            const Positioned(right: -60, top: -100, child: _HeroGlow()),
          if (skyline)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 106,
              child: Opacity(
                opacity: .11,
                child: CustomPaint(painter: StudentSkylinePainter()),
              ),
            ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                  horizontalPadding, topSpace, horizontalPadding, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (back || trailing != null)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (back) StudentBackButton(onTap: onBack),
                        const Spacer(),
                        if (trailing != null) trailing!,
                      ],
                    ),
                  SizedBox(height: titleGap),
                  // Se c'e' una foto in 'trailing', riserviamo lo spazio a
                  // destra: la foto non occupa altezza nel flusso (galleggia
                  // via Transform.translate), quindi senza questo margine un
                  // saluto/nome lungo ci finirebbe sotto (sovrapposizione
                  // vista nella home con nomi completi lunghi).
                  Padding(
                    padding: EdgeInsets.only(
                        right: trailing != null ? trailingReserve : 0),
                    child: Text(
                      eyebrow.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        letterSpacing: 1.7,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryMidColor,
                      ),
                    ),
                  ),
                  SizedBox(height: eyebrowGap),
                  Padding(
                    padding: EdgeInsets.only(
                        right: trailing != null ? trailingReserve : 0),
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: displayStyle(
                        size: titleSize,
                        weight: FontWeight.w600,
                        color: Colors.white,
                        height: 1.15,
                      ),
                    ),
                  ),
                  if (child != null) ...[const SizedBox(height: 12), child!],
                  SizedBox(height: bottomSpace),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroGlow extends StatelessWidget {
  const _HeroGlow();

  @override
  Widget build(BuildContext context) => Container(
        width: 230,
        height: 230,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [Color(0x59BEE2F6), Color(0x00BEE2F6)],
            stops: [0.0, 0.7],
          ),
        ),
      );
}

/// `.back` — cerchio 34px translucido con freccia.
class StudentBackButton extends StatelessWidget {
  final VoidCallback? onTap;
  const StudentBackButton({super.key, this.onTap});

  /// Ritorno garantito: se non c'e' nulla da chiudere si torna alla home.
  static void indietro(BuildContext context) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushNamedAndRemoveUntil('/homePage', (r) => false);
    }
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap ?? () => StudentBackButton.indietro(context),
        // 44x44: area di tocco minima raccomandata (prima era 34, troppo
        // piccola — "non sempre si riesce a cliccare bene").
        child: Container(
          width: 44,
          height: 44,
          margin: const EdgeInsets.only(top: 4),
          alignment: Alignment.center,
          child: Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: .16),
              border: Border.all(color: Colors.white.withValues(alpha: .22)),
            ),
            child: const Icon(Icons.arrow_back_ios_new_rounded,
                size: 15, color: Colors.white),
          ),
        ),
      );
}

/// Skyline di Napoli del prototipo: stessa polilinea dell'SVG `.hero-skyline`,
/// disegnata in stroke bianco su viewBox 390x106.
class StudentSkylinePainter extends CustomPainter {
  const StudentSkylinePainter();

  static const List<List<double>> _points = [
    [0, 106],
    [0, 62],
    [20, 62],
    [20, 46],
    [40, 46],
    [40, 62],
    [60, 62],
    [60, 26],
    [62, 26],
    [62, 62],
    [90, 62],
    [90, 79],
    [120, 79],
    [120, 36],
    [150, 36],
    [150, 79],
    [180, 79],
    [180, 53],
    [182, 53],
    [182, 79],
    [210, 79],
    [210, 16],
    [212, 16],
    [212, 79],
    [250, 79],
    [250, 62],
    [280, 62],
    [280, 40],
    [310, 40],
    [310, 62],
    [340, 62],
    [340, 75],
    [370, 75],
    [370, 48],
    [390, 48],
    [390, 106],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final sx = size.width / 390.0;
    final sy = size.height / 106.0;
    final path = Path();
    for (var i = 0; i < _points.length; i++) {
      final p = _points[i];
      final dx = p[0] * sx;
      final dy = p[1] * sy;
      if (i == 0) {
        path.moveTo(dx, dy);
      } else {
        path.lineTo(dx, dy);
      }
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Onda della Student Card (`.t-wave`): curve identiche all'SVG del prototipo.
class StudentWavePainter extends CustomPainter {
  final Color? fill;
  final Color? stroke;
  const StudentWavePainter({
    this.fill,
    this.stroke,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fillColor = fill ?? AppColors.canvasColor;
    final strokeColor = stroke ?? AppColors.primaryMidColor;
    final sx = size.width / 390.0;
    final sy = size.height / 62.0;
    Offset p(double x, double y) => Offset(x * sx, y * sy);

    final wave = Path()
      ..moveTo(p(0, 30).dx, p(0, 30).dy)
      ..cubicTo(p(60, 2).dx, p(60, 2).dy, p(100, 2).dx, p(100, 2).dy,
          p(140, 30).dx, p(140, 30).dy)
      ..cubicTo(p(175, 52).dx, p(175, 52).dy, p(215, 52).dx, p(215, 52).dy,
          p(250, 26).dx, p(250, 26).dy)
      ..cubicTo(p(290, -2).dx, p(290, -2).dy, p(335, 0).dx, p(335, 0).dy,
          p(390, 22).dx, p(390, 22).dy);

    final filled = Path.from(wave)
      ..lineTo(p(390, 62).dx, p(390, 62).dy)
      ..lineTo(p(0, 62).dx, p(0, 62).dy)
      ..close();

    canvas.drawPath(filled, Paint()..color = fillColor);
    canvas.drawPath(
      wave,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = strokeColor,
    );
  }

  @override
  bool shouldRepaint(covariant StudentWavePainter oldDelegate) =>
      oldDelegate.fill != fill || oldDelegate.stroke != stroke;
}

/// `.seal` / `.t-seal` / `.sv-seal`: cerchio con il sigillo dell'Ateneo
/// (coccarda), tinto del colore richiesto — prima era una semplice "P"
/// testuale, un placeholder rimasto dal primo abbozzo del redesign.
class StudentSeal extends StatelessWidget {
  final double size;
  final Color color;
  const StudentSeal({super.key, this.size = 70, this.color = Colors.white});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: color == Colors.white
                ? AppColors.primaryMidColor.withValues(alpha: .75)
                : color,
            width: 1.5,
          ),
        ),
        child: SvgPicture.asset(
          'assets/icon/coccarda.svg',
          width: size * .5,
          height: size * .5,
          colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        ),
      );
}

// ---------------------------------------------------------------------------
// Card, dock, list
// ---------------------------------------------------------------------------

/// `.dock`: card bianca che risale di 24px sopra l'hero.
class StudentDock extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  /// Di quanto la card risale sopra la fascia blu. Nella home vale 30, cosi'
  /// la card resta a cavallo: circa meta' sul blu e meta' sul chiaro.
  final double lift;

  const StudentDock(
      {super.key,
      required this.child,
      this.padding = EdgeInsets.zero,
      this.lift = 24});

  @override
  Widget build(BuildContext context) => Transform.translate(
        offset: Offset(0, -lift),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            width: double.infinity,
            padding: padding,
            decoration: BoxDecoration(
              color: AppColors.canvasColor,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.lineColor),
              boxShadow: studentShadow,
            ),
            child: child,
          ),
        ),
      );
}

/// `.card` — bianco, bordo `--line`, radius 18, shadow-sm.
class StudentCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final double radius;
  final Color? borderColor;
  final List<BoxShadow>? shadow;

  const StudentCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.radius = 18,
    this.borderColor,
    this.shadow,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: color ?? AppColors.canvasColor,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: borderColor ?? AppColors.lineColor),
          boxShadow: shadow ?? studentShadowSm,
        ),
        child: child,
      );
}

/// `.list` — contenitore bianco con righe divise da 1px `--line`.
class StudentListCard extends StatelessWidget {
  final List<Widget> children;
  const StudentListCard({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(
            Divider(height: 1, thickness: 1, color: AppColors.lineColor));
      }
      rows.add(children[i]);
    }
    return Container(
      decoration: BoxDecoration(
        color: AppColors.canvasColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.lineColor),
        boxShadow: studentShadowSm,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: rows),
    );
  }
}

/// `.row` — badge + testo + trailing.
class StudentRow extends StatelessWidget {
  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const StudentRow({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              leading,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.3,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkColor,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty)
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.inkSoft,
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 10), trailing!],
            ],
          ),
        ),
      );
}

/// `.badge` — quadrato 38px con voto/idoneità.
class StudentBadge extends StatelessWidget {
  final String text;
  final Color? background;
  final Color? foreground;
  final bool dashed;
  final double fontSize;

  const StudentBadge(
    this.text, {
    super.key,
    this.background,
    this.foreground,
    this.dashed = false,
    this.fontSize = 13,
  });

  factory StudentBadge.grade(double? voto, {bool lode = false}) {
    if (lode) {
      return StudentBadge('30L',
          background: const Color(0xFF22543D), fontSize: 11);
    }
    if (voto == null) {
      return StudentBadge('—',
          background: AppColors.canvasColor,
          foreground: AppColors.primaryDarkColor,
          dashed: true,
          fontSize: 9);
    }
    return StudentBadge(voto.toInt().toString());
  }

  /// Badge per gli esami con sola idoneita'.
  factory StudentBadge.idoneita() => StudentBadge('–',
      background: AppColors.lineColor,
      foreground: AppColors.inkFaint,
      fontSize: 15);

  @override
  Widget build(BuildContext context) => Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: background ?? AppColors.greenColor,
          borderRadius: BorderRadius.circular(12),
          border: dashed
              ? Border.all(color: AppColors.primaryMidColor, width: 1.5)
              : null,
        ),
        child: Text(
          text,
          style: displayStyle(
              size: fontSize,
              weight: FontWeight.w700,
              color: foreground ?? Colors.white),
        ),
      );
}

/// `.pill`
class StudentPill extends StatelessWidget {
  final String text;
  final bool green;
  final bool coral;
  final IconData? icon;

  const StudentPill(this.text,
      {super.key, this.green = false, this.coral = false, this.icon});

  @override
  Widget build(BuildContext context) {
    final bg = coral
        ? kCoralPale
        : green
            ? AppColors.greenPale
            : AppColors.primaryPaleColor;
    final fg = coral
        ? AppColors.errorColor
        : green
            ? AppColors.greenColor
            : AppColors.primaryColor;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 10, color: fg),
            const SizedBox(width: 5),
          ],
          Text(text,
              style: TextStyle(
                  fontSize: 10, fontWeight: FontWeight.w700, color: fg)),
        ],
      ),
    );
  }
}

/// `.sect` — titolo Fraunces + link maiuscolo.
class StudentSectionTitle extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const StudentSectionTitle(this.title,
      {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(title,
                  style: displayStyle(size: 16.5, weight: FontWeight.w600)),
            ),
            if (action != null)
              // NON un `Flexible`/`Expanded`: avendo lo stesso flex (1) del
              // titolo sopra, divideva la riga a meta' e il link finiva
              // allineato al centro dello schermo invece che a destra. Un
              // `ConstrainedBox` senza flex resta agganciato al bordo destro
              // (lo spazio libero lo assorbe tutto l'`Expanded` del titolo)
              // e limita comunque la larghezza massima in caso di stringhe
              // molto lunghe.
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: GestureDetector(
                  onTap: onAction,
                  child: Text(
                    action!.toUpperCase(),
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 11,
                      letterSpacing: .55,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDarkColor,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}

/// `.ring` — anello conic-gradient con valore al centro.
class StudentRing extends StatelessWidget {
  final double percent; // 0..1
  final String value;
  final String label;
  final Color? color;

  /// Colore finale dell'arco: quando c'e', l'anello sfuma da [color] a
  /// [colorEnd] invece di restare in tinta unita.
  final Color? colorEnd;
  final double size;

  /// Es. "/108": mostrato più piccolo, in coda a [value], invece di
  /// infilarlo dentro [label] (che resta la sola didascalia, es. "CFU").
  final String? suffix;

  const StudentRing({
    super.key,
    required this.percent,
    required this.value,
    required this.label,
    this.color,
    this.colorEnd,
    this.size = 78,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(
            percent.clamp(0.0, 1.0),
            color ?? AppColors.greenColor,
            colorEnd,
          ),
          child: Center(
            child: Container(
              width: size * .77,
              height: size * .77,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: AppColors.canvasColor, shape: BoxShape.circle),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(value,
                          style:
                              displayStyle(size: 19, weight: FontWeight.w700)),
                      if (suffix != null) ...[
                        const SizedBox(width: 1),
                        Text(suffix!,
                            style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.inkFaint)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    label.toUpperCase(),
                    style: TextStyle(
                      fontSize: 8,
                      letterSpacing: .7,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

/// Anello vero (tratto, non più una "torta" piena mascherata da un cerchio
/// bianco sopra): estremità arrotondate e sfumatura sul tratto percorso,
/// come i progress ring delle app più curate.
class _RingPainter extends CustomPainter {
  final double percent;
  final Color color;
  final Color? colorEnd;
  const _RingPainter(this.percent, this.color, [this.colorEnd]);

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.width * .1;
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = color.withValues(alpha: .14);
    canvas.drawArc(rect, 0, 2 * pi, false, track);

    if (percent <= 0) return;
    final progress = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: -pi / 2,
        endAngle: -pi / 2 + 2 * pi * percent,
        colors: colorEnd == null
            ? [color.withValues(alpha: .55), color]
            : [color, colorEnd!],
      ).createShader(rect);
    canvas.drawArc(rect, -pi / 2, 2 * pi * percent, false, progress);
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.percent != percent ||
      oldDelegate.color != color ||
      oldDelegate.colorEnd != colorEnd;
}

/// `.kv` — chiave a sinistra, valore Fraunces a destra.
class StudentKv extends StatelessWidget {
  final String label;
  final String value;
  final String? suffix;
  final bool divider;

  const StudentKv(this.label, this.value,
      {super.key, this.suffix, this.divider = true});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          border: divider
              ? Border(bottom: BorderSide(color: AppColors.lineColor))
              : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(label,
                  style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkSoft)),
            ),
            Text(value,
                style: displayStyle(size: 14.5, weight: FontWeight.w700)),
            if (suffix != null)
              Text(suffix!,
                  style: displayStyle(
                      size: 9.5,
                      weight: FontWeight.w600,
                      color: AppColors.inkFaint)),
          ],
        ),
      );
}

/// `.seg` — segmented control a due o più voci.
class StudentSegmented extends StatelessWidget {
  final List<String> items;
  final int selected;
  final ValueChanged<int>? onChanged;
  const StudentSegmented(
      {super.key, required this.items, required this.selected, this.onChanged});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.canvasColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.lineColor),
          boxShadow: studentShadowSm,
        ),
        child: Row(
          children: List.generate(items.length, (i) {
            final active = i == selected;
            return Expanded(
              child: GestureDetector(
                onTap: onChanged == null ? null : () => onChanged!(i),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active
                        ? AppColors.primaryDarkColor
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    items[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: active ? Colors.white : AppColors.inkSoft,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      );
}

/// `.tabs` — chip rettangolari con bordo.
class StudentTabs extends StatelessWidget {
  final List<String> items;
  final int selected;
  final ValueChanged<int>? onChanged;
  const StudentTabs(
      {super.key, required this.items, required this.selected, this.onChanged});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(items.length, (i) {
            final active = i == selected;
            return Padding(
              padding: EdgeInsets.only(right: i == items.length - 1 ? 0 : 7),
              child: GestureDetector(
                onTap: onChanged == null ? null : () => onChanged!(i),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  decoration: BoxDecoration(
                    color: active
                        ? AppColors.primaryDarkColor
                        : AppColors.canvasColor,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                        color: active
                            ? AppColors.primaryDarkColor
                            : AppColors.lineColor),
                  ),
                  child: Text(
                    items[i],
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: active ? Colors.white : AppColors.inkSoft,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      );
}

/// Notifica flottante stilizzata (icona + pillola arrotondata), al posto
/// dello SnackBar Material di default (rettangolare, senza icona, banale).
void showStudentToast(
  BuildContext context,
  String message, {
  IconData icon = Icons.check_circle_rounded,
  bool warning = false,
}) {
  final colore = warning ? AppColors.inkSoft : AppColors.greenColor;
  // Con StudentFrame(extendBody: true) lo Scaffold non riserva spazio per
  // la navbar: un margine fisso finiva scalato in modo diverso da
  // dispositivo a dispositivo (su alcuni sembrava "a meta' schermo").
  // Calcoliamo l'offset dal vero ingombro della navbar (88, vedi
  // BottomNavBarComponent.barHeight) + l'inset di sicurezza del device.
  final bottomInset = MediaQuery.of(context).padding.bottom;
  final marginBottom = 88 + bottomInset + 14;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        duration: const Duration(seconds: 2),
        margin: EdgeInsets.fromLTRB(20, 0, 20, marginBottom),
        padding: EdgeInsets.zero,
        content: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.primaryDarkColor,
            borderRadius: BorderRadius.circular(18),
            boxShadow: studentShadow,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colore.withValues(alpha: .22),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 16, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  message,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
}

/// `.note` — callout azzurro con icona.
class StudentNote extends StatelessWidget {
  final String text;
  final String? bold;
  final IconData icon;
  const StudentNote(this.text,
      {super.key, this.bold, this.icon = Icons.info_outline_rounded});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.primaryPaleColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 16, color: AppColors.primaryColor),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    if (bold != null)
                      TextSpan(
                        text: '$bold ',
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.inkColor),
                      ),
                    TextSpan(text: text),
                  ],
                ),
                style: TextStyle(
                    fontSize: 11, height: 1.5, color: AppColors.inkSoft),
              ),
            ),
          ],
        ),
      );
}

/// `.qa-item` — scorciatoia quadrata della home.
class StudentQuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool green;

  /// Pastiglia piena: fondo blu pieno e icona bianca invece del fondo
  /// pallido con icona scura.
  final bool filled;

  /// Tinta della pastiglia piena; senza, si usa il blu dell'app.
  final Color? tint;

  const StudentQuickAction(
      {super.key,
      required this.icon,
      required this.label,
      this.onTap,
      this.green = false,
      this.filled = false,
      this.tint});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
          decoration: BoxDecoration(
            color: AppColors.canvasColor,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: AppColors.lineColor),
            boxShadow: studentShadowSm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  // Tinta unita, nessuna sfumatura: il blu dell'app e
                  // basta.
                  color: filled
                      ? (tint ??
                          (green
                              ? AppColors.greenColor
                              : AppColors.primaryColor))
                      : (green
                          ? AppColors.greenPale
                          : AppColors.primaryPaleColor),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon,
                    size: 18,
                    color: filled
                        ? Colors.white
                        : (green
                            ? AppColors.greenColor
                            : AppColors.primaryDarkColor)),
              ),
              const SizedBox(height: 7),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: TextStyle(
                    fontSize: 9.5,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkColor),
              ),
            ],
          ),
        ),
      );
}

/// `.id-strip` — tre celle separate da linee verticali (dock della home).
class StudentIdStrip extends StatelessWidget {
  final List<List<String>> cells; // [label, value]
  const StudentIdStrip({super.key, required this.cells});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        child: Row(
          children: [
            for (var i = 0; i < cells.length; i++) ...[
              Expanded(
                child: Column(
                  children: [
                    Text(
                      cells[i][0].toUpperCase(),
                      style: TextStyle(
                        fontSize: 9.5,
                        letterSpacing: .8,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkSoft,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      cells[i][1],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: displayStyle(size: 17, weight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              if (i != cells.length - 1)
                Container(width: 1, height: 34, color: AppColors.lineColor),
            ],
          ],
        ),
      );
}

/// Card informazioni "K2 - matricola in evidenza": la matricola occupa la
/// meta' sinistra, poi un solo filetto verticale e a destra anno accademico
/// e anno di corso. La matricola si copia toccandola, ma il tocco non si
/// vede: nessuna vaschetta, nessuna icona, solo un velo azzurrino mentre il
/// dito e' premuto e un avviso che conferma la copia.
class StudentIdHighlight extends StatelessWidget {
  final String idLabel;
  final String idValue;
  final String aaLabel;
  final String aaValue;
  final String yearLabel;
  final String yearValue;

  /// Testo dell'avviso mostrato dopo la copia.
  final String copiedMessage;

  const StudentIdHighlight({
    super.key,
    required this.idLabel,
    required this.idValue,
    required this.aaLabel,
    required this.aaValue,
    required this.yearLabel,
    required this.yearValue,
    required this.copiedMessage,
  });

  void _copia(BuildContext context) {
    // Niente da copiare se la matricola non e' ancora arrivata dall'API.
    if (idValue.trim().isEmpty || idValue.trim() == '—') return;

    Clipboard.setData(ClipboardData(text: idValue.trim()));
    HapticFeedback.selectionClick();

    final messaggi = ScaffoldMessenger.of(context);
    messaggi.hideCurrentSnackBar();
    messaggi.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: kStudentBlue,
        elevation: 6,
        duration: const Duration(seconds: 2),
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 18),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                copiedMessage,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _etichetta(String testo) => Text(
        testo.toUpperCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 9,
          letterSpacing: 1.1,
          height: 1.2,
          fontWeight: FontWeight.w700,
          // Azzurro, non grigio: sul bianco resta discreto senza sporcare.
          color: Color(0xFF7C9BBB),
        ),
      );

  Widget _valore(String testo) => Text(
        testo,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: displayStyle(
          size: 17,
          weight: FontWeight.w600,
          color: kStudentBlue,
          height: 1.15,
        ),
      );

  Widget _cella(String etichetta, String valore) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _etichetta(etichetta),
          const SizedBox(height: 5),
          _valore(valore),
        ],
      );

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(10, 11, 16, 11),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _copia(context),
                  borderRadius: BorderRadius.circular(10),
                  // Il tocco resta invisibile a riposo: si accende solo un
                  // velo azzurrino mentre il dito e' giu'.
                  splashColor: const Color(0xFFF2F7FB),
                  highlightColor: const Color(0xFFF2F7FB),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 3, 8, 3),
                    child: _cella(idLabel, idValue),
                  ),
                ),
              ),
            ),
            Container(
              width: 1,
              height: 34,
              margin: const EdgeInsets.symmetric(horizontal: 14),
              color: const Color(0xFFE3EBF3),
            ),
            _cella(aaLabel, aaValue),
            const SizedBox(width: 18),
            _cella(yearLabel, yearValue),
          ],
        ),
      );
}

/// `.next-card` — layout "A1 Blocco data": colonna blu con la data a
/// sinistra, dettagli in righe etichettate a destra su fondo bianco.
class StudentNextCard extends StatelessWidget {
  /// Riga piccola sopra il titolo (es. lo stato della prenotazione).
  final String eyebrow;
  final String title;
  final String day;
  final String month;

  /// Orario mostrato sotto la data, dentro la colonna blu.
  final String? time;

  /// Righe "etichetta / valore" a destra.
  final List<List<String>> rows;

  final VoidCallback? onTap;

  /// Tinta della colonna della data; senza, si usa il blu dell'app.
  final Color? accent;

  const StudentNextCard({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.day,
    required this.month,
    this.time,
    this.rows = const [],
    this.onTap,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final Color blu = accent ?? AppColors.primaryColor;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.canvasColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.lineColor),
          boxShadow: studentShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Colonna della data: l'unica superficie colorata della card.
              Container(
                width: 78,
                color: blu,
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(day,
                        style: displayStyle(
                            size: 27,
                            weight: FontWeight.w700,
                            color: Colors.white,
                            height: 1)),
                    const SizedBox(height: 3),
                    Text(
                      month.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 9.5,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    if ((time ?? '').isNotEmpty) ...[
                      const SizedBox(height: 7),
                      Container(
                        width: 46,
                        padding: const EdgeInsets.only(top: 6),
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(
                                color: Colors.white.withValues(alpha: .3)),
                          ),
                        ),
                        child: Text(
                          time!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(15, 14, 12, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        eyebrow.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9.5,
                          letterSpacing: 1.3,
                          fontWeight: FontWeight.w800,
                          color: blu,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                          color: AppColors.inkColor,
                        ),
                      ),
                      if (rows.isNotEmpty) const SizedBox(height: 9),
                      // Etichetta a sinistra, valore in grassetto a destra:
                      // nessun dato puo' sovrapporsi a un altro.
                      for (final riga in rows)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 64,
                                child: Text(
                                  riga.first,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    height: 1.45,
                                    color: AppColors.inkSoft,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  riga.last,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    height: 1.45,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.inkColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (onTap != null)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Center(
                    child: Icon(Icons.chevron_right_rounded,
                        size: 20, color: blu),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// `.switch` — toggle verde del selettore carriera.
class StudentSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  const StudentSwitch({super.key, required this.value, this.onChanged});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 38,
          height: 22,
          padding: const EdgeInsets.all(2),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(
            color: value ? AppColors.greenColor : AppColors.lineColor,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: .25),
                    blurRadius: 3,
                    offset: const Offset(0, 1)),
              ],
            ),
          ),
        ),
      );
}

// ---------------------------------------------------------------------------
// Avatar / stati
// ---------------------------------------------------------------------------

ImageProvider<Object> studentProfileProvider(String? value) {
  if (value == null || value.trim().isEmpty) {
    return const AssetImage('assets/user_profile_default.jpg');
  }
  if (kIsWeb) return NetworkImage(value);
  return FileImage(File(value));
}

class StudentProfileAvatar extends StatelessWidget {
  final String? image;
  final double radius;
  final bool yellowRing;

  /// Con `false` sparisce l'anello bianco (e la sua ombra): la foto resta un
  /// cerchio netto, come nella testata della home.
  final bool ring;

  const StudentProfileAvatar({
    super.key,
    this.image,
    this.radius = 26,
    this.yellowRing = false,
    this.ring = true,
  });

  @override
  Widget build(BuildContext context) {
    final foto = CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFFCFE6F5),
      backgroundImage: studentProfileProvider(image),
    );

    if (!ring) return foto;

    return Container(
      padding: EdgeInsets.all(yellowRing ? 3 : 2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: yellowRing ? .85 : .7),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: .2),
              blurRadius: 16,
              offset: const Offset(0, 6)),
        ],
      ),
      child: foto,
    );
  }
}

/// Cerchio icona con sfondo sfumato e ombra colorata coerente (badge voti,
/// stati vuoti/errore, dialog): stessa identità visiva ovunque compaia
/// un'icona rotonda, invece di icone piatte isolate.
class StudentIconBadge extends StatelessWidget {
  final IconData icon;
  final Color base;
  final Color dark;
  final double size;
  final double iconSize;
  const StudentIconBadge({
    super.key,
    required this.icon,
    required this.base,
    required this.dark,
    this.size = 44,
    this.iconSize = 22,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [base, dark],
          ),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
                color: dark.withValues(alpha: .32),
                blurRadius: 10,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Icon(icon, size: iconSize, color: Colors.white),
      );
}

class StudentEmpty extends StatelessWidget {
  final String text;
  final String? title;
  final IconData icon;
  const StudentEmpty(this.text,
      {super.key, this.title, this.icon = Icons.calendar_today_rounded});

  @override
  Widget build(BuildContext context) => StudentCard(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Center(
            child: Column(
              children: [
                StudentIconBadge(
                  icon: icon,
                  base: AppColors.primaryColor,
                  dark: AppColors.primaryDarkColor,
                  size: 46,
                  iconSize: 22,
                ),
                const SizedBox(height: 12),
                if (title != null) ...[
                  Text(title!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.inkColor)),
                  const SizedBox(height: 4),
                ],
                Text(text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12, height: 1.4, color: AppColors.inkSoft)),
              ],
            ),
          ),
        ),
      );
}

/// Stato di errore esplicito (richiesta fallita), distinto da "vuoto" e da
/// "in caricamento": senza questo le tre situazioni erano indistinguibili
/// (dato null → sempre spinner, anche se la richiesta era gia' fallita).
class StudentErrorState extends StatelessWidget {
  final String text;
  final VoidCallback? onRetry;
  const StudentErrorState(this.text, {super.key, this.onRetry});

  @override
  Widget build(BuildContext context) => StudentCard(
        borderColor: kCoralPale,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Column(
            children: [
              StudentIconBadge(
                icon: Icons.cloud_off_rounded,
                base: const Color(0xFFE07A6C),
                dark: AppColors.errorColor,
                size: 44,
                iconSize: 21,
              ),
              const SizedBox(height: 12),
              Text(text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkSoft)),
              if (onRetry != null) ...[
                const SizedBox(height: 14),
                GestureDetector(
                  onTap: onRetry,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                    decoration: BoxDecoration(
                      color: AppColors.primaryPaleColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(AppLocalizations.of(context).translate('retry'),
                        style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDarkColor)),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
}

/// Dialog di errore per un'azione fallita (prenotazione, cancellazione...):
/// icona rotonda sfumata, messaggio, azione primaria + secondaria testuale.
/// Diverso da [CustomAlertDialog] (piu' generico/legacy): questo e' pensato
/// per azioni con un retry sensato, non solo un "OK" di presa visione.
class StudentErrorDialog extends StatelessWidget {
  final String title;
  final String message;
  final String primaryLabel;
  final VoidCallback? onPrimary;
  final String secondaryLabel;

  const StudentErrorDialog({
    super.key,
    required this.title,
    required this.message,
    this.primaryLabel = 'Riprova',
    this.onPrimary,
    this.secondaryLabel = 'Chiudi',
  });

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String message,
    String primaryLabel = 'Riprova',
    VoidCallback? onPrimary,
    String secondaryLabel = 'Chiudi',
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => StudentErrorDialog(
        title: title,
        message: message,
        primaryLabel: primaryLabel,
        onPrimary: onPrimary,
        secondaryLabel: secondaryLabel,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 18),
          decoration: BoxDecoration(
            color: AppColors.canvasColor,
            borderRadius: BorderRadius.circular(24),
            boxShadow: studentShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              StudentIconBadge(
                icon: Icons.close_rounded,
                base: const Color(0xFFE07A6C),
                dark: AppColors.errorColor,
                size: 52,
                iconSize: 26,
              ),
              const SizedBox(height: 14),
              Text(title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkColor)),
              const SizedBox(height: 6),
              Text(message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 13, height: 1.45, color: AppColors.inkSoft)),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryDarkColor,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    Navigator.of(context).pop();
                    onPrimary?.call();
                  },
                  child: Text(primaryLabel,
                      style: const TextStyle(
                          fontSize: 14.5, fontWeight: FontWeight.w700)),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(secondaryLabel,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkSoft)),
              ),
            ],
          ),
        ),
      );
}

/// Loader marcato Uniparthenope: sigillo dell'ateneo fermo al centro, anello
/// con gradiente del brand che ruota attorno — non il cerchietto Material
/// generico di prima.
/// Schermata di caricamento a pieno schermo con il loader marcato
/// dell'ateneo: sostituisce i popup generici "spinner + due righe di testo"
/// nei punti di attesa lunga (login, cambio carriera, logout) con qualcosa
/// di coerente col resto dell'app invece di un dialog Material anonimo.
class StudentBrandedLoading extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Color? background;
  const StudentBrandedLoading({
    super.key,
    required this.title,
    this.subtitle,
    this.background,
  });

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOut,
        builder: (context, t, child) => Opacity(
          opacity: t,
          child: Transform.scale(scale: .96 + .04 * t, child: child),
        ),
        child: Container(
          color: background ?? AppColors.canvasColor,
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const StudentLoading(size: 96),
              const SizedBox(height: 26),
              Text(title,
                  textAlign: TextAlign.center,
                  style: displayStyle(
                      size: 17,
                      weight: FontWeight.w700,
                      color: AppColors.primaryDarkColor)),
              if ((subtitle ?? '').isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(subtitle!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.inkSoft)),
              ],
            ],
          ),
        ),
      );
}

/// Gate di caricamento tra due schermate: mostra [StudentBrandedLoading]
/// per almeno [minDuration] poi sostituisce se stesso con [nextRoute].
/// Usato dopo il login/la scelta della carriera, cosi' la Home non appare
/// mai a meta' popolata mentre i dati arrivano ancora.
/// Schermata di attesa che precede l'ingresso in una sezione dell'app.
///
/// Oltre a mostrare il logo animato, e' il punto in cui vengono scaricati in
/// anticipo i dati della sezione che sta per aprirsi (vedi [precarico]): lo
/// studente aspetta una volta sola, qui, e da quel momento le schermate si
/// aprono senza rotelle.
class StudentLoadingGate extends StatefulWidget {
  final String title;
  final String? subtitle;
  final String nextRoute;

  /// Permanenza minima, per non far lampeggiare l'animazione.
  final Duration minDuration;

  /// Lavoro da avviare mentre la schermata e' a video, tipicamente il
  /// precarico di appelli e prenotazioni. Un suo errore non impedisce il
  /// passaggio alla schermata successiva.
  final Future<void> Function(BuildContext context)? precarico;

  /// Tetto massimo di attesa del [precarico]: scaduto questo tempo si entra
  /// comunque e il precarico continua in sottofondo, cosi' una rete lenta
  /// non trattiene mai lo studente su questa schermata.
  final Duration attesaMassima;

  const StudentLoadingGate({
    super.key,
    required this.title,
    this.subtitle,
    required this.nextRoute,
    this.minDuration = const Duration(milliseconds: 650),
    this.precarico,
    this.attesaMassima = const Duration(seconds: 3),
  });

  @override
  State<StudentLoadingGate> createState() => _StudentLoadingGateState();
}

class _StudentLoadingGateState extends State<StudentLoadingGate> {
  @override
  void initState() {
    super.initState();
    _attendiEProsegui();
  }

  /// Attende la durata minima dell'animazione e il precarico, che corrono in
  /// parallelo, poi passa alla schermata successiva.
  Future<void> _attendiEProsegui() async {
    final durataMinima = Future<void>.delayed(widget.minDuration);
    final dati = (widget.precarico?.call(context) ?? Future<void>.value())
        .catchError((_) {});

    await durataMinima;
    await dati.timeout(widget.attesaMassima, onTimeout: () {});

    if (!mounted) return;
    Navigator.pushReplacementNamed(context, widget.nextRoute);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.canvasColor,
        body: StudentBrandedLoading(title: widget.title, subtitle: widget.subtitle),
      );
}

class StudentLoading extends StatefulWidget {
  final double size;
  const StudentLoading({super.key, this.size = 56});

  @override
  State<StudentLoading> createState() => _StudentLoadingState();
}

class _StudentLoadingState extends State<StudentLoading>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              RotationTransition(
                turns: _controller,
                child: CustomPaint(
                  size: Size.square(widget.size),
                  painter: const _BrandRingPainter(),
                ),
              ),
              Padding(
                // Margine interno piu' sottile del precedente (.22): il
                // sigillo dell'ateneo ha molto bianco intorno al tratto,
                // quindi con lo stesso ingombro si vede piu' grande e
                // leggibile dentro l'anello.
                padding: EdgeInsets.all(widget.size * .13),
                child: AppTheme.isDark
                    // Il sigillo e' un PNG a tratto blu su fondo
                    // trasparente: al buio sparirebbe. Questa matrice
                    // riscrive ogni pixel in bianco conservandone la
                    // trasparenza, cosi' il tratto resta nitido senza
                    // bisogno di una seconda immagine.
                    ? ColorFiltered(
                        colorFilter: const ColorFilter.matrix(<double>[
                          0, 0, 0, 0, 255,
                          0, 0, 0, 0, 255,
                          0, 0, 0, 0, 255,
                          0, 0, 0, 1, 0,
                        ]),
                        child: Image.asset('assets/logo_loading.png',
                            fit: BoxFit.contain),
                      )
                    : Image.asset('assets/logo_loading.png',
                        fit: BoxFit.contain),
              ),
            ],
          ),
        ),
      );
}

class _BrandRingPainter extends CustomPainter {
  const _BrandRingPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      // Filo dell'anello leggermente piu' sottile (era .06): il sigillo
      // adesso occupa piu' spazio e l'anello deve restare una cornice, non
      // competere con il logo.
      ..strokeWidth = size.width * .055
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: pi * 1.6,
        colors: [
          AppColors.primaryColor.withValues(alpha: 0),
          AppColors.primaryMidColor,
          AppColors.primaryDarkColor,
        ],
      ).createShader(rect);
    canvas.drawArc(
        rect.deflate(paint.strokeWidth / 2), -pi / 2, pi * 1.6, false, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Sfondo "vetro" usato dalla navbar: blur + saturazione come nel CSS
/// `backdrop-filter: blur(22px) saturate(180%)`.
/// Vetro in stile "liquid glass" (iOS 18): blur forte + una sfumatura
/// speculare in alto che simula il riflesso di luce sul vetro vero, non
/// solo uno sfondo bianco semitrasparente sfocato.
class StudentGlass extends StatelessWidget {
  final Widget child;
  final double radius;
  const StudentGlass({super.key, required this.child, this.radius = 30});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 34, sigmaY: 34),
          child: Stack(
            children: [
              child,
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(radius),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: .50),
                          Colors.white.withValues(alpha: .05),
                          Colors.white.withValues(alpha: 0),
                        ],
                        stops: const [0, .2, .55],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

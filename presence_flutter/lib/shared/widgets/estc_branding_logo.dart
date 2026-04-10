import 'package:flutter/material.dart';

/// Logo ESTC (fond clair recommandé ; sur bandeau foncé : [onDarkBackground] ajoute un fond blanc).
class EstcBrandingLogo extends StatelessWidget {
  const EstcBrandingLogo({
    super.key,
    this.height = 44,
    this.maxWidth = 280,
    this.onDarkBackground = false,
    this.alignment = Alignment.center,
  });

  final double height;
  final double maxWidth;
  final bool onDarkBackground;
  final Alignment alignment;

  static const String assetPath = 'assets/images/logo_estc.png';

  @override
  Widget build(BuildContext context) {
    Widget img = Image.asset(
      assetPath,
      height: height,
      fit: BoxFit.contain,
      alignment: alignment,
      filterQuality: FilterQuality.high,
      errorBuilder: (context, error, stack) => SizedBox(
        height: height,
        child: Icon(Icons.hide_image_outlined, size: height * 0.4, color: Colors.black38),
      ),
    );

    img = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: img,
    );

    if (onDarkBackground) {
      img = Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: img,
      );
    }

    return img;
  }
}

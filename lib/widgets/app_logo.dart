import 'package:flutter/material.dart';

/// The "Keep.Svn" wordmark with three selectable visual styles.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    required this.style,
    required this.isDark,
    this.fontSize = 26,
  });

  final String style;
  final bool isDark;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    switch (style) {
      case 'black':
        return Text(
          'Keep.Svn',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            height: 1.1,
            letterSpacing: -0.03,
            color: isDark ? Colors.white : Colors.black,
          ),
        );
      case 'monochrome':
        return Text(
          'Keep.Svn',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w300,
            height: 1.1,
            letterSpacing: 0.01,
            color: isDark ? Colors.white70 : Colors.black54,
          ),
        );
      case 'chrome':
      default:
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (Rect bounds) => LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? <Color>[
                    Colors.white54,
                    Colors.white,
                    Colors.white70,
                  ]
                : <Color>[
                    const Color(0xFF8E8E93),
                    const Color(0xFFFFFFFF),
                    const Color(0xFFB8B8BD),
                  ],
          ).createShader(bounds),
          child: Text(
            'Keep.Svn',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              height: 1.1,
              letterSpacing: -0.03,
              color: Colors.white,
              shadows: <Shadow>[
                Shadow(
                  color: isDark ? Colors.black54 : Colors.black26,
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
          ),
        );
    }
  }
}

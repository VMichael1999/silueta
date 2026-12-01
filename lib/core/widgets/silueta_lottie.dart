import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:silueta/core/assets/silueta_assets.dart';

/// Envoltorio seguro de Lottie 2D con:
/// - Respeto automático de `MediaQuery.disableAnimations` (`prefers-reduced-motion`).
/// - Respaldo en WebP animado o widget vectorial (`fallback`) si el JSON no está disponible.
class SiluetaLottie extends StatelessWidget {
  const SiluetaLottie({
    super.key,
    required this.assetPath,
    required this.fallback,
    this.repeat = true,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
  });

  final String assetPath;
  final Widget fallback;
  final bool repeat;
  final double? width;
  final double? height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return ValueListenableBuilder<bool>(
      valueListenable: SiluetaAssets.usarArteRealista,
      builder: (context, useReal, _) {
        if (!useReal || disableAnim) {
          return fallback;
        }
        return Lottie.asset(
          assetPath,
          width: width,
          height: height,
          fit: fit,
          repeat: repeat,
          animate: !disableAnim,
          errorBuilder: (_, __, ___) => fallback,
        );
      },
    );
  }
}

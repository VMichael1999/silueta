import 'package:flutter/material.dart';
import 'package:silueta/core/tema/colores.dart';
import 'package:silueta/core/tema/tipografia.dart';
import 'package:silueta/core/widgets/boton_primario.dart';
import 'package:silueta/core/widgets/silueta_icono.dart';

/// `.vacio` — estado vacío con icono de 60×60 px en `ink3`, título en versalita y botón opcional.
class EstadoVacio extends StatelessWidget {
  const EstadoVacio({
    super.key,
    required this.icono,
    required this.titulo,
    required this.descripcion,
    this.textoBoton,
    this.onBotonTap,
  });

  final String icono;
  final String titulo;
  final String descripcion;
  final String? textoBoton;
  final VoidCallback? onBotonTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 72),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SiluetaIcono(
            icono,
            size: 60,
            color: SiluetaColores.ink3,
          ),
          const SizedBox(height: 22),
          Text(
            titulo.toUpperCase(),
            textAlign: TextAlign.center,
            style: SiluetaTipografia.archivo(
              size: 18,
              weight: FontWeight.w600,
              color: SiluetaColores.ink,
              letterSpacing: -18 * 0.02,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            descripcion,
            textAlign: TextAlign.center,
            style: SiluetaTipografia.archivo(
              size: 13.5,
              color: SiluetaColores.ink2,
              height: 1.5,
            ),
          ),
          if (textoBoton != null && onBotonTap != null) ...[
            const SizedBox(height: 26),
            BotonPrimario(
              texto: textoBoton!,
              onPressed: onBotonTap,
            ),
          ],
        ],
      ),
    );
  }
}

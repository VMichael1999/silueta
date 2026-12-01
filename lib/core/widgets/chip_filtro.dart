import 'package:flutter/material.dart';
import 'package:silueta/core/tema/colores.dart';
import 'package:silueta/core/tema/dimensiones.dart';
import 'package:silueta/core/tema/tipografia.dart';

/// `.chip` — píldora de filtro de familia o de selección de altura/peso (`height: 34`).
class ChipFiltro extends StatelessWidget {
  const ChipFiltro({
    super.key,
    required this.etiqueta,
    required this.seleccionado,
    required this.onTap,
  });

  final String etiqueta;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: seleccionado,
      label: etiqueta,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: SiluetaDimensiones.minTouchTarget,
          ),
          child: Center(
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: seleccionado ? SiluetaColores.ink : Colors.transparent,
                borderRadius: SiluetaDimensiones.brPildora,
                border: seleccionado
                    ? null
                    : Border.all(color: SiluetaColores.line, width: 1),
              ),
              alignment: Alignment.center,
              child: Text(
                etiqueta.toUpperCase(),
                style: SiluetaTipografia.archivo(
                  size: 10,
                  weight: FontWeight.w600,
                  color: seleccionado ? SiluetaColores.bg : SiluetaColores.ink2,
                  letterSpacing: 10 * 0.16,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:silueta/core/tema/colores.dart';
import 'package:silueta/core/tema/dimensiones.dart';
import 'package:silueta/core/tema/tipografia.dart';
import 'package:silueta/core/widgets/silueta_icono.dart';

/// `.opt` — tarjeta de opción seleccionable (dirección, envío, método de pago o devolución),
/// radio `r3` (22 px), icono circular 42×42 y `.tick` circular 20×20.
class FilaOpcion extends StatelessWidget {
  const FilaOpcion({
    super.key,
    required this.icono,
    required this.titulo,
    required this.subtitulo,
    this.seleccionado = false,
    this.mostrarChevron = false,
    required this.onTap,
  });

  final String icono;
  final String titulo;
  final String subtitulo;
  final bool seleccionado;
  final bool mostrarChevron;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        selected: seleccionado,
        label: '$titulo, $subtitulo',
        child: InkWell(
          borderRadius: SiluetaDimensiones.br3,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: SiluetaColores.surf,
              borderRadius: SiluetaDimensiones.br3,
              border: Border.all(
                color: seleccionado ? SiluetaColores.ink : SiluetaColores.line,
                width: seleccionado ? 1.6 : 1.0,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: const BoxDecoration(
                    color: SiluetaColores.surf2,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: SiluetaIcono(
                    icono,
                    size: 20,
                    color: SiluetaColores.ink2,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        titulo,
                        style: SiluetaTipografia.archivo(
                          size: 14,
                          weight: FontWeight.w500,
                          color: SiluetaColores.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitulo,
                        style: SiluetaTipografia.archivo(
                          size: 11.5,
                          color: SiluetaColores.ink2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                if (mostrarChevron)
                  const SiluetaIcono(
                    'i-chev',
                    size: 16,
                    color: SiluetaColores.ink3,
                  )
                else
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: seleccionado
                          ? SiluetaColores.ink
                          : Colors.transparent,
                      shape: BoxShape.circle,
                      border: seleccionado
                          ? null
                          : Border.all(color: SiluetaColores.line, width: 1.4),
                    ),
                    alignment: Alignment.center,
                    child: seleccionado
                        ? const SiluetaIcono(
                            'i-check',
                            size: 12,
                            strokeWidth: 3.0,
                            color: SiluetaColores.bg,
                          )
                        : null,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:silueta/core/tema/colores.dart';
import 'package:silueta/core/tema/dimensiones.dart';
import 'package:silueta/core/tema/tipografia.dart';
import 'package:silueta/core/widgets/silueta_icono.dart';

/// `.btn.linea` — botón con fondo transparente y borde interior `1px line` en píldora.
class BotonLinea extends StatelessWidget {
  const BotonLinea({
    super.key,
    required this.texto,
    required this.onPressed,
    this.icono,
    this.chico = false,
  });

  final String texto;
  final VoidCallback? onPressed;
  final String? icono;
  final bool chico;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: texto,
      child: Material(
        color: Colors.transparent,
        shape: const StadiumBorder(
          side: BorderSide(color: SiluetaColores.line, width: 1),
        ),
        child: InkWell(
          customBorder: SiluetaDimensiones.pildoraShape,
          onTap: onPressed,
          child: Container(
            height: 54,
            width: chico ? null : double.infinity,
            padding: EdgeInsets.symmetric(horizontal: chico ? 22 : 18),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: chico ? MainAxisSize.min : MainAxisSize.max,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icono != null) ...[
                  SiluetaIcono(
                    icono!,
                    size: 17,
                    strokeWidth: 2.0,
                    color: SiluetaColores.ink,
                  ),
                  const SizedBox(width: 9),
                ],
                Flexible(
                  child: Text(
                    texto.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SiluetaTipografia.boton(color: SiluetaColores.ink),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

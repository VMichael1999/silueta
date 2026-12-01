import 'package:flutter/material.dart';
import 'package:silueta/core/tema/colores.dart';
import 'package:silueta/core/tema/dimensiones.dart';
import 'package:silueta/core/tema/tipografia.dart';
import 'package:silueta/core/widgets/silueta_icono.dart';

/// `.btn.soft` — botón secundario en píldora con fondo `surf2` y borde interior `1px line`.
class BotonSuave extends StatelessWidget {
  const BotonSuave({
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
        color: SiluetaColores.surf2,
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

/// `.rnd` — botón circular de icono de 40×40 px (con área táctil >= 44 px),
/// estado activo `.rnd.on` (cobalto) y contador opcional `.rnd.bdg em`.
class BotonRedondoIcono extends StatelessWidget {
  const BotonRedondoIcono({
    super.key,
    required this.icono,
    required this.onPressed,
    this.semanticLabel,
    this.activo = false,
    this.contador = 0,
    this.fondo,
  });

  final String icono;
  final VoidCallback? onPressed;
  final String? semanticLabel;
  final bool activo;
  final int contador;
  final Color? fondo;

  @override
  Widget build(BuildContext context) {
    final bg = fondo ?? (activo ? SiluetaColores.acs : SiluetaColores.surf2);
    final border = activo ? SiluetaColores.acl : SiluetaColores.line;
    final fg = activo ? SiluetaColores.ac2 : SiluetaColores.ink;

    return Semantics(
      button: true,
      label: semanticLabel ?? icono,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: SiluetaDimensiones.minTouchTarget,
            minHeight: SiluetaDimensiones.minTouchTarget,
          ),
          child: Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: bg,
                    shape: BoxShape.circle,
                    border: Border.all(color: border, width: 1),
                  ),
                  alignment: Alignment.center,
                  child: SiluetaIcono(
                    icono,
                    size: 20,
                    color: fg,
                    relleno: activo,
                  ),
                ),
                if (contador > 0)
                  Positioned(
                    top: -5,
                    right: -5,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: SiluetaColores.ac,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: SiluetaColores.bg, width: 2),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$contador',
                        style: SiluetaTipografia.archivo(
                          size: 10.5,
                          weight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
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

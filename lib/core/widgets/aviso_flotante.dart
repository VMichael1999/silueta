import 'dart:async';
import 'package:flutter/material.dart';
import 'package:silueta/core/tema/colores.dart';
import 'package:silueta/core/tema/dimensiones.dart';
import 'package:silueta/core/tema/tipografia.dart';

/// `.toast` — avisos flotantes a 116 px del borde inferior durante 2.4 s.
/// Cuando hay una hoja inferior abierta (`.sheet.on~.toast`), se mueve arriba (`top: 108 px`)
/// para no tapar el botón principal de la hoja.
abstract final class AvisoFlotante {
  static final ValueNotifier<String?> mensajeActual =
      ValueNotifier<String?>(null);
  static final ValueNotifier<bool> hojaInferiorAbierta =
      ValueNotifier<bool>(false);
  static Timer? _timer;

  static void mostrar(
    BuildContext context,
    String mensaje, {
    Duration duracion = const Duration(milliseconds: 2400),
  }) {
    _timer?.cancel();
    mensajeActual.value = mensaje;
    _timer = Timer(duracion, () {
      mensajeActual.value = null;
    });
  }

  static void limpiar() {
    _timer?.cancel();
    mensajeActual.value = null;
  }
}

/// Overlay reactivo de `.toast` que se monta en el contenedor raíz de la app.
class AvisoFlotanteOverlay extends StatelessWidget {
  const AvisoFlotanteOverlay({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        ValueListenableBuilder<String?>(
          valueListenable: AvisoFlotante.mensajeActual,
          builder: (context, msg, _) {
            return ValueListenableBuilder<bool>(
              valueListenable: AvisoFlotante.hojaInferiorAbierta,
              builder: (context, hojaAbierta, __) {
                final visible = msg != null && msg.isNotEmpty;
                return Positioned(
                  left: 20,
                  right: 20,
                  top: hojaAbierta ? 108 : null,
                  bottom: hojaAbierta ? null : 116,
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 200),
                      opacity: visible ? 1.0 : 0.0,
                      child: visible
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 13,
                              ),
                              decoration: BoxDecoration(
                                color: SiluetaColores.surf3,
                                borderRadius: SiluetaDimensiones.br2,
                                border: Border.all(
                                  color: SiluetaColores.line,
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                msg,
                                style: SiluetaTipografia.archivo(
                                  size: 13,
                                  color: SiluetaColores.ink,
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

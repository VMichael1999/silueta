import 'package:flutter/material.dart';
import 'package:silueta/core/tema/colores.dart';
import 'package:silueta/core/tema/tipografia.dart';

/// `.ceja` y `.ceja.ac` — la versalita con `.3em` de interletra, firma tipográfica de Silueta.
class EtiquetaCeja extends StatelessWidget {
  const EtiquetaCeja(
    this.texto, {
    super.key,
    this.cobalto = false,
  });

  final String texto;
  final bool cobalto;

  @override
  Widget build(BuildContext context) {
    return Text(
      texto.toUpperCase(),
      style: SiluetaTipografia.ceja(
        color: cobalto ? SiluetaColores.ac2 : SiluetaColores.ink2,
      ),
    );
  }
}

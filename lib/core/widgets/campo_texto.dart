import 'package:flutter/material.dart';
import 'package:silueta/core/tema/colores.dart';
import 'package:silueta/core/tema/dimensiones.dart';
import 'package:silueta/core/tema/tipografia.dart';
import 'package:silueta/core/widgets/silueta_icono.dart';

/// `.ff` — campo tipo caja (`52 px` alto, radio `r2 = 16 px`) con etiqueta encima en versalita (`9.5 px`, `.2em`).
class CampoTexto extends StatefulWidget {
  const CampoTexto({
    super.key,
    this.etiqueta,
    required this.icono,
    this.controller,
    this.valorInicial,
    this.placeholder,
    this.esContrasena = false,
    this.teclado = TextInputType.text,
    this.onChanged,
    this.accionDerecha,
  });

  final String? etiqueta;
  final String icono;
  final TextEditingController? controller;
  final String? valorInicial;
  final String? placeholder;
  final bool esContrasena;
  final TextInputType teclado;
  final ValueChanged<String>? onChanged;
  final Widget? accionDerecha;

  @override
  State<CampoTexto> createState() => _CampoTextoState();
}

class _CampoTextoState extends State<CampoTexto> {
  late final TextEditingController _ctrl;
  late bool _propioCtrl;
  bool _oculto = true;
  bool _enfocado = false;

  @override
  void initState() {
    super.initState();
    _propioCtrl = widget.controller == null;
    _ctrl = widget.controller ??
        TextEditingController(text: widget.valorInicial ?? '');
  }

  @override
  void dispose() {
    if (_propioCtrl) {
      _ctrl.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.etiqueta != null) ...[
            Text(
              widget.etiqueta!.toUpperCase(),
              style: SiluetaTipografia.archivo(
                size: 9.5,
                weight: FontWeight.w600,
                color: SiluetaColores.ink3,
                letterSpacing: 9.5 * 0.20,
              ),
            ),
            const SizedBox(height: 8),
          ],
          Focus(
            onFocusChange: (f) => setState(() => _enfocado = f),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 52,
              padding: const EdgeInsets.only(left: 16, right: 6),
              decoration: BoxDecoration(
                color: _enfocado ? SiluetaColores.surf3 : SiluetaColores.surf2,
                borderRadius: SiluetaDimensiones.br2,
                border: Border.all(
                  color: _enfocado ? SiluetaColores.ac : SiluetaColores.line,
                  width: _enfocado ? 1.6 : 1.0,
                ),
              ),
              child: Row(
                children: [
                  SiluetaIcono(
                    widget.icono,
                    size: 18,
                    color: SiluetaColores.ink3,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      obscureText: widget.esContrasena && _oculto,
                      keyboardType: widget.teclado,
                      onChanged: widget.onChanged,
                      style: SiluetaTipografia.archivo(
                        size: 15,
                        color: SiluetaColores.ink,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: widget.placeholder,
                        hintStyle: SiluetaTipografia.archivo(
                          size: 15,
                          color: SiluetaColores.ink3,
                        ),
                      ),
                    ),
                  ),
                  if (widget.esContrasena)
                    Semantics(
                      button: true,
                      label: 'Ver contraseña',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _oculto = !_oculto),
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Center(
                            child: SiluetaIcono(
                              _oculto ? 'i-eye' : 'i-eyeoff',
                              size: 18,
                              color: SiluetaColores.ink3,
                            ),
                          ),
                        ),
                      ),
                    )
                  else if (widget.accionDerecha != null)
                    widget.accionDerecha!,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

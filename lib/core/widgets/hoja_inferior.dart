import 'package:flutter/material.dart';
import 'package:silueta/core/tema/colores.dart';
import 'package:silueta/core/tema/dimensiones.dart';
import 'package:silueta/core/tema/tipografia.dart';
import 'package:silueta/core/widgets/aviso_flotante.dart';
import 'package:silueta/core/widgets/boton_primario.dart';
import 'package:silueta/core/widgets/boton_suave.dart';
import 'package:silueta/core/widgets/campo_texto.dart';
import 'package:silueta/core/widgets/fila_lista.dart';
import 'package:silueta/core/widgets/fila_opcion.dart';
import 'package:silueta/features/catalogo/domain/entities/prenda.dart';

/// `.sheet` — Hojas inferiores de Silueta (`r4 = 30px` superior, tirador `.grab` 38×4 px,
/// título en versalita `18px`, aspa circular `.rnd`).
abstract final class HojaInferior {
  static Future<T?> mostrar<T>({
    required BuildContext context,
    required String titulo,
    required Widget Function(BuildContext sheetContext) builder,
    bool mostrarAspa = true,
  }) async {
    AvisoFlotante.hojaInferiorAbierta.value = true;
    try {
      return await showModalBottomSheet<T>(
        context: context,
        isScrollControlled: true,
        backgroundColor: SiluetaColores.surf,
        barrierColor: const Color(0xAD050506), // rgba(5,5,6,.68)
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(SiluetaDimensiones.r4),
          ),
          side: BorderSide(color: SiluetaColores.line, width: 1),
        ),
        builder: (sheetCtx) {
          final bottomInset = MediaQuery.viewInsetsOf(sheetCtx).bottom;
          return SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 10, 20, 28 + bottomInset),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: const BoxDecoration(
                          color: SiluetaColores.line,
                          borderRadius: SiluetaDimensiones.brPildora,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            titulo.toUpperCase(),
                            style: SiluetaTipografia.archivo(
                              size: 18,
                              weight: FontWeight.w600,
                              color: SiluetaColores.ink,
                              letterSpacing: -18 * 0.02,
                            ),
                          ),
                        ),
                        if (mostrarAspa)
                          BotonRedondoIcono(
                            icono: 'i-close',
                            semanticLabel: 'Cerrar',
                            onPressed: () => Navigator.of(sheetCtx).pop(),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    builder(sheetCtx),
                  ],
                ),
              ),
            ),
          );
        },
      );
    } finally {
      AvisoFlotante.hojaInferiorAbierta.value = false;
    }
  }

  /// 1 · Hoja "Guía de tallas" (`hojaTallas` en `silueta-prototipo.html`).
  static Future<void> mostrarGuiaTallas(
    BuildContext context, {
    required Prenda prenda,
  }) {
    const guia = [
      ('XS', '82–86', '66–70', '88–92'),
      ('S', '88–92', '72–76', '94–98'),
      ('M', '94–98', '78–82', '100–104'),
      ('L', '100–106', '84–90', '106–112'),
      ('XL', '108–114', '92–98', '114–120'),
    ];
    return mostrar<void>(
      context: context,
      titulo: 'Guía de tallas',
      builder: (_) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RichText(
            text: TextSpan(
              style: SiluetaTipografia.archivo(
                size: 13.5,
                color: SiluetaColores.ink2,
                height: 1.65,
              ),
              children: [
                const TextSpan(
                  text:
                      'Medidas del cuerpo en centímetros, no de la prenda. Por tus medidas te sugerimos la ',
                ),
                TextSpan(
                  text: prenda.tallaSugerida,
                  style: SiluetaTipografia.archivo(
                    size: 13.5,
                    weight: FontWeight.w600,
                    color: SiluetaColores.ac2,
                  ),
                ),
                const TextSpan(text: '.'),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              for (final h in const ['Talla', 'Pecho', 'Cintura', 'Cadera'])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      h.toUpperCase(),
                      style: SiluetaTipografia.archivo(
                        size: 9,
                        weight: FontWeight.w600,
                        color: SiluetaColores.ink3,
                        letterSpacing: 9 * 0.16,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          for (final fila in guia)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 11),
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: SiluetaColores.line2, width: 1),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      fila.$1,
                      style: SiluetaTipografia.archivo(
                        size: 13,
                        weight: fila.$1 == prenda.tallaSugerida
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: fila.$1 == prenda.tallaSugerida
                            ? SiluetaColores.ac2
                            : SiluetaColores.ink,
                      ),
                    ),
                  ),
                  for (final col in [fila.$2, fila.$3, fila.$4])
                    Expanded(
                      child: Text(
                        col,
                        style: SiluetaTipografia.archivo(
                          size: 13,
                          color: fila.$1 == prenda.tallaSugerida
                              ? SiluetaColores.ac2
                              : SiluetaColores.ink2,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 18),
          Text(
            'Entre dos tallas, sube una si prefieres holgado. ${prenda.nombre} calza ${prenda.consejoCalce}.',
            style: SiluetaTipografia.lbl(height: 1.6),
          ),
        ],
      ),
    );
  }

  /// 2 · Hoja "Envío y devoluciones" (`hojaEnvio` en `silueta-prototipo.html`).
  static Future<void> mostrarEnvioYDevoluciones(BuildContext context) {
    const items = [
      ('Estándar', r'3 a 5 días · $9.00'),
      ('Exprés', r'Mañana · $22.00'),
      ('Gratis', r'Desde $150.00 de compra'),
      ('Devolución', '30 días, sin costo'),
      ('Cambio de talla', 'Te mandamos la otra y recogemos esta'),
    ];
    return mostrar<void>(
      context: context,
      titulo: 'Envío y devoluciones',
      builder: (_) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GrupoCajaLista(
            padding: EdgeInsets.zero,
            fondoCaja: SiluetaColores.surf2,
            filas: [
              for (final item in items)
                FilaLista(
                  titulo: item.$1,
                  tag: item.$2,
                ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Si la prenda no te queda como se veía en el probador, la devolución corre por nuestra cuenta.',
            style: SiluetaTipografia.lbl(height: 1.6),
          ),
        ],
      ),
    );
  }

  /// 3 · Hoja "Devolver o cambiar" (`hojaDevolver` en `silueta-prototipo.html`).
  static Future<String?> mostrarDevolverOCambiar(BuildContext context) {
    const opciones = [
      ('Cambiar la talla', 'Te mandamos otra talla y recogemos esta'),
      ('Cambiar el color', 'Mismo modelo, otro color'),
      ('Devolver y que me devuelvan', 'El reembolso llega en 5 días hábiles'),
    ];
    return mostrar<String>(
      context: context,
      titulo: 'Devolver o cambiar',
      builder: (sheetCtx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Elige qué quieres hacer y pasamos a recogerlo donde nos digas.',
            style: SiluetaTipografia.archivo(
              size: 13.5,
              color: SiluetaColores.ink2,
              height: 1.65,
            ),
          ),
          const SizedBox(height: 18),
          for (final op in opciones)
            FilaOpcion(
              icono: 'i-volver',
              titulo: op.$1,
              subtitulo: op.$2,
              mostrarChevron: true,
              onTap: () {
                Navigator.of(sheetCtx).pop(op.$1);
                AvisoFlotante.mostrar(
                  context,
                  '${op.$1}: solicitud registrada',
                );
              },
            ),
        ],
      ),
    );
  }

  /// 4 · Hoja "Guardar el look" (`hojaGuardar` en `silueta-prototipo.html`).
  static Future<String?> mostrarGuardarLook(
    BuildContext context, {
    String valorInicial = 'Look del 26 de noviembre',
  }) {
    final ctrl = TextEditingController(text: valorInicial);
    return mostrar<String>(
      context: context,
      titulo: 'Guardar el look',
      builder: (sheetCtx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Lo encuentras en Looks y lo vuelves a pedir completo de un toque.',
            style: SiluetaTipografia.archivo(
              size: 13.5,
              color: SiluetaColores.ink2,
              height: 1.65,
            ),
          ),
          const SizedBox(height: 18),
          CampoTexto(
            etiqueta: 'Ponle nombre',
            icono: 'i-editar',
            controller: ctrl,
          ),
          const SizedBox(height: 6),
          BotonPrimario(
            texto: 'Guardar',
            onPressed: () {
              final nombre =
                  ctrl.text.trim().isEmpty ? 'Mi look' : ctrl.text.trim();
              Navigator.of(sheetCtx).pop(nombre);
            },
          ),
        ],
      ),
    );
  }

  /// 5 · Hoja "Direcciones" (`hojaLista('Direcciones', DIRS, ...)`).
  static Future<void> mostrarDirecciones(BuildContext context) {
    const dirs = [
      ('Casa', '1420 Rosewood Ave, apto 5B', 'i-pin'),
      ('Oficina', '88 Harbour St, piso 9', 'i-caja'),
    ];
    return mostrar<void>(
      context: context,
      titulo: 'Direcciones',
      builder: (sheetCtx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final d in dirs)
            FilaOpcion(
              icono: d.$3,
              titulo: d.$1,
              subtitulo: d.$2,
              mostrarChevron: true,
              onTap: () {
                Navigator.of(sheetCtx).pop();
                AvisoFlotante.mostrar(
                  context,
                  '${d.$1}: dirección seleccionada',
                );
              },
            ),
          const SizedBox(height: 4),
          Text(
            'Toca una para dejarla como predeterminada.',
            style: SiluetaTipografia.lbl(),
          ),
        ],
      ),
    );
  }

  /// 6 · Hoja "Métodos de pago" (`hojaLista('Métodos de pago', PAGOS, ...)`).
  static Future<void> mostrarMetodosPago(BuildContext context) {
    const pagos = [
      ('Visa ·· 4417', 'Vence 08/29', 'i-tarjeta'),
      ('Mastercard ·· 9032', 'Vence 02/28', 'i-tarjeta'),
      ('Apple Pay', 'Toca y paga', 'i-apple'),
    ];
    return mostrar<void>(
      context: context,
      titulo: 'Métodos de pago',
      builder: (sheetCtx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final m in pagos)
            FilaOpcion(
              icono: m.$3,
              titulo: m.$1,
              subtitulo: m.$2,
              mostrarChevron: true,
              onTap: () {
                Navigator.of(sheetCtx).pop();
                AvisoFlotante.mostrar(
                  context,
                  '${m.$1}: método seleccionado',
                );
              },
            ),
          const SizedBox(height: 4),
          Text(
            'Prototipo: los datos son de demostración.',
            style: SiluetaTipografia.lbl(),
          ),
        ],
      ),
    );
  }

  /// 7 y 8 · Hoja de confirmación destructiva (`confirmar({titulo, texto, ok, accion})`).
  static Future<bool> confirmar({
    required BuildContext context,
    required String titulo,
    required String texto,
    required String textoOk,
  }) async {
    final res = await mostrar<bool>(
      context: context,
      titulo: titulo,
      mostrarAspa: false,
      builder: (sheetCtx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            texto,
            style: SiluetaTipografia.archivo(
              size: 13.5,
              color: SiluetaColores.ink2,
              height: 1.65,
            ),
          ),
          const SizedBox(height: 18),
          BotonPrimario(
            texto: textoOk,
            onPressed: () => Navigator.of(sheetCtx).pop(true),
          ),
          const SizedBox(height: 10),
          BotonSuave(
            texto: 'Cancelar',
            onPressed: () => Navigator.of(sheetCtx).pop(false),
          ),
        ],
      ),
    );
    return res ?? false;
  }
}

import 'dart:typed_data';
import 'package:equatable/equatable.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';

/// Resultado de una generación del probador virtual (`ResultadoProbado` en sección 6).
/// Incluye [warning] y [sentPrompt] provenientes de `TryOnResult` para mostrar al usuario
/// cualquier advertencia si el proveedor tuvo que ceder algo al generar la imagen.
class ResultadoProbado extends Equatable {
  const ResultadoProbado({
    required this.id,
    this.imagen,
    this.url,
    required this.look,
    required this.generado,
    this.warning,
    this.sentPrompt,
    this.desdeCache = false,
    this.esRespaldoSinConexion = false,
  });

  final String id;
  final Uint8List? imagen;
  final String? url;
  final Look look;
  final DateTime generado;
  final String? warning;
  final String? sentPrompt;
  final bool desdeCache;
  final bool esRespaldoSinConexion;

  @override
  List<Object?> get props => [
        id,
        imagen?.length,
        url,
        look,
        generado,
        warning,
        sentPrompt,
        desdeCache,
        esRespaldoSinConexion,
      ];
}

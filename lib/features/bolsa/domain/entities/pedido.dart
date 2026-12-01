import 'package:equatable/equatable.dart';
import 'package:silueta/features/bolsa/domain/entities/linea_bolsa.dart';

/// Pedido confirmado o histórico (`Pedido` en sección 6).
class Pedido extends Equatable {
  const Pedido({
    required this.id,
    required this.lineas,
    required this.total,
    required this.etapa,
    required this.direccion,
    required this.envio,
    required this.fecha,
    this.fechaEtiqueta = '26 nov 2026',
  });

  static const List<String> nombresEtapas = [
    'Confirmado',
    'Preparando',
    'En camino',
    'Entregado',
  ];

  static Pedido demoEntregado() => Pedido(
        id: 'SL-7398',
        lineas: const [
          LineaBolsa(
            prendaId: 'paño',
            talla: 'M',
            colorIndice: 0,
            cantidad: 1,
          ),
        ],
        total: 249.0,
        etapa: 3,
        direccion: '1420 Rosewood Ave, apto 5B',
        envio: 'Estándar',
        fecha: DateTime(2026, 11, 14),
        fechaEtiqueta: '14 nov 2026',
      );

  final String id;
  final List<LineaBolsa> lineas;
  final double total;
  final int etapa;
  final String direccion;
  final String envio;
  final DateTime fecha;
  final String fechaEtiqueta;

  int get totalPrendas =>
      lineas.fold<int>(0, (acc, item) => acc + item.cantidad);

  String get nombreEtapa =>
      nombresEtapas[etapa.clamp(0, nombresEtapas.length - 1)];

  Pedido copyWith({
    String? id,
    List<LineaBolsa>? lineas,
    double? total,
    int? etapa,
    String? direccion,
    String? envio,
    DateTime? fecha,
    String? fechaEtiqueta,
  }) {
    return Pedido(
      id: id ?? this.id,
      lineas: lineas ?? this.lineas,
      total: total ?? this.total,
      etapa: etapa ?? this.etapa,
      direccion: direccion ?? this.direccion,
      envio: envio ?? this.envio,
      fecha: fecha ?? this.fecha,
      fechaEtiqueta: fechaEtiqueta ?? this.fechaEtiqueta,
    );
  }

  @override
  List<Object?> get props => [
        id,
        lineas,
        total,
        etapa,
        direccion,
        envio,
        fecha,
        fechaEtiqueta,
      ];
}

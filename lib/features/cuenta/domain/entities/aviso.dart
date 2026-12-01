import 'package:equatable/equatable.dart';

/// Notificación o aviso de la pantalla `/avisos` (`AVISOS` en `silueta-prototipo.html`).
class Aviso extends Equatable {
  const Aviso({
    required this.id,
    required this.icono,
    required this.nuevo,
    required this.titulo,
    required this.descripcion,
    required this.cuando,
  });

  final String id;
  final String icono;
  final bool nuevo;
  final String titulo;
  final String descripcion;
  final String cuando;

  Aviso copyWith({bool? nuevo}) {
    return Aviso(
      id: id,
      icono: icono,
      nuevo: nuevo ?? this.nuevo,
      titulo: titulo,
      descripcion: descripcion,
      cuando: cuando,
    );
  }

  @override
  List<Object?> get props => [id, icono, nuevo, titulo, descripcion, cuando];
}

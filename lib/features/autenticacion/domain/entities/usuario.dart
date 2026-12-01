import 'package:equatable/equatable.dart';

/// Usuario de Silueta (por defecto en demostración: Michael Dev — michaeldev@gmail.com).
class Usuario extends Equatable {
  const Usuario({
    required this.id,
    required this.nombre,
    required this.correo,
  });

  static const Usuario demoMichaelDev = Usuario(
    id: 'usr_michael_dev',
    nombre: 'Michael Dev',
    correo: 'michaeldev@gmail.com',
  );

  final String id;
  final String nombre;
  final String correo;

  String get iniciales {
    final partes = nombre.trim().split(RegExp(r'\s+'));
    if (partes.length >= 2) {
      return '${partes[0][0]}${partes[1][0]}'.toUpperCase();
    }
    return nombre.length >= 2
        ? nombre.substring(0, 2).toUpperCase()
        : 'MD';
  }

  @override
  List<Object?> get props => [id, nombre, correo];
}

import 'package:dartz/dartz.dart';
import 'package:silueta/core/database/silueta_store.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/features/autenticacion/domain/entities/usuario.dart';
import 'package:silueta/features/autenticacion/domain/repositories/autenticacion_repository.dart';

class AutenticacionRepositoryImpl implements AutenticacionRepository {
  AutenticacionRepositoryImpl(this._store);

  final SiluetaStore _store;

  @override
  Future<Either<Failure, Usuario>> iniciarSesion({
    required String correo,
    required String contrasena,
  }) async {
    final limpio = correo.trim();
    if (limpio.isEmpty || !limpio.contains('@')) {
      return const Left(ValidationFailure('Ingresa un correo válido'));
    }
    if (contrasena.isEmpty) {
      return const Left(ValidationFailure('Ingresa tu contraseña'));
    }
    final usuario = Usuario(
      id: 'usr_michael_dev',
      nombre: 'Michael Dev',
      correo: limpio,
    );
    _store.usuarioActual = usuario;
    await _store.guardarTokenSesion('tok_silueta_demo_${DateTime.now().millisecondsSinceEpoch}');
    return Right(usuario);
  }

  @override
  Future<Either<Failure, Usuario>> crearCuenta({
    required String nombre,
    required String correo,
    required String contrasena,
  }) async {
    final nom = nombre.trim().isEmpty ? 'Michael Dev' : nombre.trim();
    final mail = correo.trim().isEmpty ? 'michaeldev@gmail.com' : correo.trim();
    if (!mail.contains('@')) {
      return const Left(ValidationFailure('Ingresa un correo válido'));
    }
    if (contrasena.isNotEmpty && contrasena.length < 8) {
      return const Left(
        ValidationFailure('La contraseña debe tener mínimo 8 caracteres'),
      );
    }
    final usuario = Usuario(
      id: 'usr_michael_dev',
      nombre: nom,
      correo: mail,
    );
    _store.usuarioActual = usuario;
    await _store.guardarTokenSesion('tok_silueta_demo_${DateTime.now().millisecondsSinceEpoch}');
    return Right(usuario);
  }

  @override
  Future<Either<Failure, Unit>> cerrarSesion() async {
    await _store.limpiarSesionSegura();
    return const Right(unit);
  }
}

import 'package:dartz/dartz.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/features/autenticacion/domain/entities/usuario.dart';

abstract class AutenticacionRepository {
  Future<Either<Failure, Usuario>> iniciarSesion({
    required String correo,
    required String contrasena,
  });

  Future<Either<Failure, Usuario>> crearCuenta({
    required String nombre,
    required String correo,
    required String contrasena,
  });

  Future<Either<Failure, Unit>> cerrarSesion();
}

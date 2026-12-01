import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/autenticacion/domain/entities/usuario.dart';
import 'package:silueta/features/autenticacion/domain/repositories/autenticacion_repository.dart';

class CrearCuentaParams extends Equatable {
  const CrearCuentaParams({
    required this.nombre,
    required this.correo,
    required this.contrasena,
  });

  final String nombre;
  final String correo;
  final String contrasena;

  @override
  List<Object?> get props => [nombre, correo, contrasena];
}

class CrearCuenta implements UseCase<Usuario, CrearCuentaParams> {
  const CrearCuenta(this._repository);

  final AutenticacionRepository _repository;

  @override
  Future<Either<Failure, Usuario>> call(CrearCuentaParams params) {
    return _repository.crearCuenta(
      nombre: params.nombre,
      correo: params.correo,
      contrasena: params.contrasena,
    );
  }
}

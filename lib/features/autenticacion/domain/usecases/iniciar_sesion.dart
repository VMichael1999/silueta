import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/autenticacion/domain/entities/usuario.dart';
import 'package:silueta/features/autenticacion/domain/repositories/autenticacion_repository.dart';

class IniciarSesionParams extends Equatable {
  const IniciarSesionParams({
    required this.correo,
    required this.contrasena,
  });

  final String correo;
  final String contrasena;

  @override
  List<Object?> get props => [correo, contrasena];
}

class IniciarSesion implements UseCase<Usuario, IniciarSesionParams> {
  const IniciarSesion(this._repository);

  final AutenticacionRepository _repository;

  @override
  Future<Either<Failure, Usuario>> call(IniciarSesionParams params) {
    return _repository.iniciarSesion(
      correo: params.correo,
      contrasena: params.contrasena,
    );
  }
}

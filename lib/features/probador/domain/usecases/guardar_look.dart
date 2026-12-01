import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';
import 'package:silueta/features/probador/domain/repositories/probador_repository.dart';

class GuardarLookParams extends Equatable {
  const GuardarLookParams({
    required this.nombre,
    required this.look,
  });

  final String nombre;
  final Look look;

  @override
  List<Object?> get props => [nombre, look];
}

class GuardarLook implements UseCase<LookGuardado, GuardarLookParams> {
  const GuardarLook(this._repository);

  final ProbadorRepository _repository;

  @override
  Future<Either<Failure, LookGuardado>> call(GuardarLookParams params) {
    return _repository.guardarLook(
      nombre: params.nombre,
      look: params.look,
    );
  }
}

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/features/catalogo/domain/entities/prenda.dart';
import 'package:silueta/features/modelo/domain/entities/modelo.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';
import 'package:silueta/features/probador/domain/entities/ranura.dart';
import 'package:silueta/features/probador/domain/entities/resultado_probado.dart';

abstract class ProbadorRepository {
  Future<Either<Failure, ResultadoProbado>> probar({
    required Modelo modelo,
    required Look lookActual,
    required Prenda prenda,
    required int colorIndice,
    required String talla,
    CancelToken? cancelar,
    void Function(int paso)? onPasoProgreso,
  });

  Look obtenerLookActual();
  List<LookGuardado> obtenerLooksGuardados();

  Future<Either<Failure, Look>> ponerLook(Look nuevoLook);
  Future<Either<Failure, Look>> quitarPrenda(Ranura ranura);
  Future<Either<Failure, LookGuardado>> guardarLook({
    required String nombre,
    required Look look,
  });
  Future<Either<Failure, List<LookGuardado>>> borrarLook(String lookId);
}

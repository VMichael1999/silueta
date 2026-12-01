import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:equatable/equatable.dart';
import 'package:silueta/features/catalogo/domain/entities/prenda.dart';
import 'package:silueta/features/probador/domain/entities/ranura.dart';

/// Prenda colocada en una ranura del look actual (`S.look[ranura]`).
class PrendaPuesta extends Equatable {
  const PrendaPuesta({
    required this.prendaId,
    required this.tipo,
    required this.talla,
    required this.colorIndice,
    required this.colorHex,
  });

  final String prendaId;
  final String tipo;
  final String talla;
  final int colorIndice;
  final String colorHex;

  Ranura get ranura => ranuraDe[tipo] ?? Ranura.top;

  @override
  List<Object?> get props => [prendaId, tipo, talla, colorIndice, colorHex];
}

/// Estado completo de las prendas que viste la figura.
/// Regla de desplazamiento idéntica a la del prototipo:
/// - Una prenda nueva reemplaza a la que ocupaba su ranura.
/// - Un `entero` (vestido) quita `top` y `bottom`.
/// - Un `top` o un `bottom` quita el `entero`.
class Look extends Equatable {
  const Look({
    required this.capas,
  });

  const Look.vacio() : capas = const {};

  /// Look inicial de demostración en el probador (`S.look` en `silueta-prototipo.html`).
  static const Look inicialDemo = Look(
    capas: {
      Ranura.top: PrendaPuesta(
        prendaId: 'ceniza',
        tipo: 'camiseta',
        talla: 'M',
        colorIndice: 0,
        colorHex: '#E8E2D8',
      ),
      Ranura.bottom: PrendaPuesta(
        prendaId: 'denim',
        tipo: 'jean',
        talla: '32',
        colorIndice: 0,
        colorHex: '#3A5272',
      ),
      Ranura.pies: PrendaPuesta(
        prendaId: 'lona',
        tipo: 'zapatilla',
        talla: '41',
        colorIndice: 0,
        colorHex: '#F2EFE9',
      ),
    },
  );

  /// Conjunto neutro sobre el cual se muestra una prenda suelta en tarjetas del catálogo y en la bolsa (`NEUTRO` + `lookCat`).
  static Look paraTarjetaCatalogo(Prenda prenda, {int colorIndice = 0}) {
    final ran = ranuraDe[prenda.tipo] ?? Ranura.top;
    final mapa = <Ranura, PrendaPuesta>{
      Ranura.top: const PrendaPuesta(
        prendaId: '_neutro_top',
        tipo: 'camiseta',
        talla: 'M',
        colorIndice: 0,
        colorHex: '#D9D4CB',
      ),
      Ranura.bottom: const PrendaPuesta(
        prendaId: '_neutro_bottom',
        tipo: 'pantalon',
        talla: '32',
        colorIndice: 0,
        colorHex: '#2A2A30',
      ),
    };
    if (ran == Ranura.entero) {
      mapa.remove(Ranura.top);
      mapa.remove(Ranura.bottom);
    }
    mapa[ran] = PrendaPuesta(
      prendaId: prenda.id,
      tipo: prenda.tipo,
      talla: prenda.tallaSugerida,
      colorIndice: colorIndice,
      colorHex: prenda.colorHexEn(colorIndice),
    );
    return Look(capas: Map.unmodifiable(mapa));
  }

  final Map<Ranura, PrendaPuesta> capas;

  int get cantidadPrendas => capas.length;

  /// Aplica la regla determinista de desplazamiento de ranuras al colocar una prenda.
  Look conPrenda(PrendaPuesta nueva) {
    final ran = ranuraDe[nueva.tipo] ?? Ranura.top;
    final siguiente = Map<Ranura, PrendaPuesta>.from(capas);
    if (ran == Ranura.entero) {
      siguiente.remove(Ranura.top);
      siguiente.remove(Ranura.bottom);
    } else if (ran == Ranura.top || ran == Ranura.bottom) {
      siguiente.remove(Ranura.entero);
    }
    siguiente[ran] = nueva;
    return Look(capas: Map.unmodifiable(siguiente));
  }

  /// Quita la prenda que ocupa [ranura].
  Look sinRanura(Ranura ranura) {
    final siguiente = Map<Ranura, PrendaPuesta>.from(capas)..remove(ranura);
    return Look(capas: Map.unmodifiable(siguiente));
  }

  /// Hash determinista del look actual para la llave de caché en drift.
  String get firmaHash {
    final entradas = ordenCapasPintado
        .where(capas.containsKey)
        .map((r) {
          final p = capas[r]!;
          return '${r.clave}:${p.prendaId}:${p.tipo}:${p.colorIndice}:${p.colorHex}:${p.talla}';
        })
        .join('|');
    return sha256.convert(utf8.encode(entradas)).toString().substring(0, 16);
  }

  Map<String, String> aMapaSimple() {
    return {
      for (final entry in capas.entries)
        entry.key.clave: '${entry.value.prendaId}:${entry.value.colorHex}',
    };
  }

  @override
  List<Object?> get props => [capas];
}

/// Combinación guardada con nombre por el usuario (`S.looks`).
class LookGuardado extends Equatable {
  const LookGuardado({
    required this.id,
    required this.nombre,
    required this.look,
  });

  final String id;
  final String nombre;
  final Look look;

  @override
  List<Object?> get props => [id, nombre, look];
}

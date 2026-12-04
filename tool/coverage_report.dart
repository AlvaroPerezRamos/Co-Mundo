// Universidad de La Laguna
// Escuela Superior de Ingeniería y Tecnología
// Grado en Ingeniería Informática
// Asignatura: Sistemas Inteligentes
// Proyecto: Co-Mundo (grupo 4)
//
// Autores: Alejandro Feo Martín, Keran Miranda González, Álvaro Pérez Ramos
// Fecha: 2026-12-04
// Versión: 1.0.0
// Descripción: Resume en Markdown la cobertura de `coverage/lcov.info` para el CI.

/// Resume en Markdown la cobertura de `coverage/lcov.info` para el CI.
///
/// Uso, tras `flutter test --coverage`:
///
/// ```sh
/// dart run tool/coverage_report.dart [archivos cambiados…]
/// ```
///
/// Los archivos cambiados (rutas `lib/…`) son opcionales; si se dan, el
/// informe empieza con su cobertura. El resultado sale por la salida estándar.
library;

import 'dart:io';

/// Marca invisible del comentario del CI en las PR.
const String reportMarker = '<!-- co-mundo-coverage -->';

/// Archivos generados que no cuentan para la cobertura.
const List<String> excludedPathPrefixes = ['lib/l10n/app_localizations'];

/// Líneas ejecutables y líneas cubiertas de un archivo.
final class FileCoverage {
  /// Crea la cobertura de [path].
  const FileCoverage({required this.path, required this.linesFound, required this.linesHit});

  /// Ruta relativa al proyecto, con `/` (por ejemplo, `lib/app.dart`).
  final String path;

  /// Líneas ejecutables.
  final int linesFound;

  /// Líneas ejecutables que han pasado por algún test.
  final int linesHit;

  /// Porcentaje cubierto, de 0 a 100. Un archivo sin líneas ejecutables cuenta como cubierto.
  double get percent => linesFound == 0 ? 100 : linesHit * 100 / linesFound;
}

/// Lee los registros `SF`, `LF` y `LH` de un informe lcov.
List<FileCoverage> parseLcov(List<String> lcovLines) {
  final coverages = <FileCoverage>[];
  String? currentPath;
  var linesFound = 0;
  var linesHit = 0;
  for (final line in lcovLines) {
    if (line.startsWith('SF:')) {
      currentPath = normalizedPath(line.substring(3));
      linesFound = 0;
      linesHit = 0;
    } else if (line.startsWith('LF:')) {
      linesFound = int.parse(line.substring(3));
    } else if (line.startsWith('LH:')) {
      linesHit = int.parse(line.substring(3));
    } else if (line == 'end_of_record' && currentPath != null) {
      coverages.add(FileCoverage(path: currentPath, linesFound: linesFound, linesHit: linesHit));
      currentPath = null;
    }
  }
  return coverages;
}

/// Pasa una ruta de lcov (absoluta o con `\` en Windows) a `lib/…`.
String normalizedPath(String rawPath) {
  final slashedPath = rawPath.replaceAll(r'\', '/');
  final libIndex = slashedPath.lastIndexOf('lib/');
  return libIndex < 0 ? slashedPath : slashedPath.substring(libIndex);
}

/// `72,4 %`, con coma decimal como el resto del proyecto.
String formatPercent(double percent) => '${percent.toStringAsFixed(1).replaceAll('.', ',')} %';

/// Tabla Markdown de [coverages], de menor a mayor cobertura.
String coverageTable(Iterable<FileCoverage> coverages) {
  final sortedCoverages = coverages.toList()..sort((first, second) => first.percent.compareTo(second.percent));
  final tableBuffer = StringBuffer()
    ..writeln('| Archivo | Cobertura | Líneas |')
    ..writeln('| --- | ---: | ---: |');
  for (final coverage in sortedCoverages) {
    tableBuffer.writeln(
      '| `${coverage.path}` | ${formatPercent(coverage.percent)} | ${coverage.linesHit}/${coverage.linesFound} |',
    );
  }
  return tableBuffer.toString();
}

/// Capa de la arquitectura a la que pertenece [path]: `lib/state/x.dart` → `state`.
///
/// Los archivos sueltos de `lib/` (`main.dart`, `app.dart`) van a «raíz».
String layerOf(String path) {
  final pathParts = path.split('/');
  return pathParts.length > 2 ? pathParts[1] : 'raíz';
}

/// Tabla Markdown con la cobertura de cada capa, en el orden de la arquitectura.
///
/// Explica el total mejor que un único número: la lógica (`core`,
/// `application`, `state`) se prueba con dobles, mientras que `infrastructure`
/// (plugins del móvil) y `presentation` (pantallas) se prueban a mano en el
/// dispositivo.
String layerTable(Iterable<FileCoverage> coverages) {
  const layerOrder = ['core', 'domain', 'application', 'state', 'infrastructure', 'presentation', 'raíz'];
  final linesByLayer = <String, ({int found, int hit})>{};
  for (final coverage in coverages) {
    final layer = layerOf(coverage.path);
    final previous = linesByLayer[layer] ?? (found: 0, hit: 0);
    linesByLayer[layer] = (found: previous.found + coverage.linesFound, hit: previous.hit + coverage.linesHit);
  }
  int orderOf(String layer) => layerOrder.contains(layer) ? layerOrder.indexOf(layer) : layerOrder.length;
  final tableBuffer = StringBuffer()
    ..writeln('| Capa | Cobertura | Líneas |')
    ..writeln('| --- | ---: | ---: |');
  for (final layer in linesByLayer.keys.toList()..sort((first, second) => orderOf(first).compareTo(orderOf(second)))) {
    final lines = linesByLayer[layer]!;
    final percent = lines.found == 0 ? 100.0 : lines.hit * 100 / lines.found;
    tableBuffer.writeln('| `$layer` | ${formatPercent(percent)} | ${lines.hit}/${lines.found} |');
  }
  return tableBuffer.toString();
}

/// Archivos `.dart` de `lib/` que no son generados.
List<String> sourceFiles() =>
    Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .map((file) => normalizedPath(file.path))
        .where((path) => path.endsWith('.dart') && !isExcluded(path))
        .toList()
      ..sort();

/// Si [path] es un archivo generado que no cuenta.
bool isExcluded(String path) => excludedPathPrefixes.any(path.startsWith);

void main(List<String> changedFiles) {
  final lcovFile = File('coverage/lcov.info');
  if (!lcovFile.existsSync()) {
    stderr.writeln('No existe coverage/lcov.info: ejecuta antes «flutter test --coverage».');
    exitCode = 1;
    return;
  }

  final coverages = parseLcov(lcovFile.readAsLinesSync()).where((coverage) => !isExcluded(coverage.path)).toList();
  final coverageByPath = {for (final coverage in coverages) coverage.path: coverage};
  final totalFound = coverages.fold<int>(0, (sum, coverage) => sum + coverage.linesFound);
  final totalHit = coverages.fold<int>(0, (sum, coverage) => sum + coverage.linesHit);
  final totalPercent = totalFound == 0 ? 100.0 : totalHit * 100 / totalFound;

  // `flutter test --coverage` solo mide los archivos que algún test importa;
  // los demás no aparecen en lcov y se listan aparte para no inflar el total.
  final untestedFiles = sourceFiles().where((path) => !coverageByPath.containsKey(path)).toList();

  final report = StringBuffer()
    ..writeln(reportMarker)
    ..writeln('## Cobertura de tests')
    ..writeln()
    ..writeln(
      '**Total: ${formatPercent(totalPercent)}** ($totalHit de $totalFound líneas, '
      '${coverages.length} archivos cargados por los tests)',
    )
    ..writeln()
    ..writeln(layerTable(coverages));

  final changedSourceFiles = changedFiles.map(normalizedPath).where((path) => !isExcluded(path)).toList();
  if (changedSourceFiles.isNotEmpty) {
    final changedCoverages = changedSourceFiles.map((path) => coverageByPath[path]).whereType<FileCoverage>();
    final changedUntested = changedSourceFiles.where((path) => !coverageByPath.containsKey(path));
    report
      ..writeln('### Archivos de `lib/` cambiados en esta PR')
      ..writeln();
    if (changedCoverages.isNotEmpty) report.writeln(coverageTable(changedCoverages));
    if (changedUntested.isNotEmpty) {
      report.writeln('Sin ningún test que los cargue: ${changedUntested.map((path) => '`$path`').join(', ')}.');
    }
    report.writeln();
  }

  report
    ..writeln('<details><summary>Todos los archivos (${coverages.length})</summary>')
    ..writeln()
    ..writeln(coverageTable(coverages))
    ..writeln('</details>')
    ..writeln();
  if (untestedFiles.isNotEmpty) {
    report
      ..writeln('<details><summary>Archivos que ningún test carga (${untestedFiles.length})</summary>')
      ..writeln()
      ..writeln('Suelen ser contratos y constantes sin código ejecutable; no cuentan en el total.')
      ..writeln()
      ..writeln(untestedFiles.map((path) => '- `$path`').join('\n'))
      ..writeln()
      ..writeln('</details>');
  }
  stdout.write(report);
}

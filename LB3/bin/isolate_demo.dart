import 'package:fleet_service/heavy.dart';

/// Показує, що дає винесення важкого обчислення в окремий ізолят.
///
/// Запуск: `dart run bin/isolate_demo.dart`.
Future<void> main() async {
  final inMain = await primesInMain();
  print(
    'У головному ізоляті: ${inMain.primes} простих, ${inMain.ms} мс, '
    'тиків таймера: ${inMain.ticks}',
  );

  final isolate = await primesInIsolate();
  print(
    'В Isolate.run: ${isolate.primes} простих, ${isolate.ms} мс, '
    'тиків таймера: ${isolate.ticks}',
  );

  final global = await globalInIsolate();
  print(
    '\nГлобальна змінна: в ізоляті ${global.inside}, '
    'у головному ${global.outside}',
  );
}

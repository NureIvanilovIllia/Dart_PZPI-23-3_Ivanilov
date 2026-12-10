import 'dart:async';

import 'async_repository.dart';
import 'service.dart';

/// Тривалість однієї імітованої операції.
const operationDelay = Duration(milliseconds: 500);

/// Кількість операцій у порівнянні послідовного й одночасного виконання.
const operationCount = 3;

/// Операція, яка за [operationDelay] повертає [number] або падає з помилкою.
Future<int> _operation(int number, {bool fails = false}) async {
  await Future<void>.delayed(operationDelay);
  if (fails) throw StateError('операція $number завершилась помилкою');
  return number;
}

/// Показує, як змінюється вивід, коли `await` забуто.
Future<void> forgottenAwait(AsyncRepository<Service> repo, Service item) async {
  await repo.save(item);
  print('З await: save завершився, потім рядок “Збережено”');

  // ignore: unawaited_futures
  repo.save(item).then((_) => print('Без await: save завершився'));
  print('Без await: рядок “Збережено”');

  await Future<void>.delayed(saveDelay * 2);
}

/// Вимірює час [operationCount] операцій: спершу послідовно, потім одночасно.
Future<({int sequentialMs, int concurrentMs})> compareTiming() async {
  final watch = Stopwatch()..start();
  for (var i = 0; i < operationCount; i++) {
    await _operation(i);
  }
  final sequentialMs = watch.elapsedMilliseconds;

  watch.reset();
  await Future.wait([for (var i = 0; i < operationCount; i++) _operation(i)]);
  return (sequentialMs: sequentialMs, concurrentMs: watch.elapsedMilliseconds);
}

/// Обробляє помилку однієї з трьох операцій двома способами.
Future<void> waitErrors() async {
  try {
    await Future.wait([
      _operation(1),
      _operation(2, fails: true),
      _operation(3),
    ]);
  } on StateError catch (e) {
    print('Future.wait: лише помилка “${e.message}”');
  }

  try {
    await [_operation(1), _operation(2, fails: true), _operation(3)].wait;
  } on ParallelWaitError<List<int?>, List<AsyncError?>> catch (e) {
    print('.wait: значення ${e.values}');
    print('.wait: помилки ${e.errors.map((error) => error?.error).toList()}');
  }
}

/// Показує, що `try/catch` навколо виклику без `await` помилку не ловить.
///
/// Помилка, яку ніхто не чекає, потрапляє в обробник зони.
Future<void> uncaughtError() async {
  await runZonedGuarded(() async {
    try {
      // ignore: unawaited_futures
      _operation(1, fails: true);
      print('try: виклик завершився без винятку');
    } on StateError catch (e) {
      print('catch: $e');
    }
    await Future<void>.delayed(operationDelay * 2);
  }, (error, _) => print('Обробник зони: $error'));
}

/// Споживає потік сховища через `await for`.
Future<void> consumeAll(AsyncRepository<Service> repo) async {
  await for (final item in repo.watchAll()) {
    print('Отримано: ${item.id}');
  }
}

/// Доводить лінивість генератора `async*`.
///
/// Поки на потік ніхто не підписався, його тіло не виконується.
Future<void> lazyGenerator(AsyncRepository<Service> repo) async {
  final stream = repo.watchAll();
  print('Потік створено, підписки ще немає');
  await Future<void>.delayed(operationDelay);
  print('Підписуюсь через first');
  print('Перший елемент: ${(await stream.first).id}');
}

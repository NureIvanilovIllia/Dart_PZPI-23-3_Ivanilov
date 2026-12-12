import 'dart:async';

import 'async_repository.dart';
import 'plate.dart';
import 'service.dart';
import 'service_log.dart';

/// Тривалість однієї імітованої операції.
const operationDelay = Duration(milliseconds: 500);

/// Вартість, вище якої роботу вважаємо дорогою в конвеєрі подій.
const expensiveCost = 1500.0;

/// Скільки подій бере конвеєр.
const pipelineCount = 3;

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

/// Додає три події до підписки й показує, що вони не губляться.
///
/// Одноразовий потік тримає події в буфері, доки не з’явиться слухач.
Future<void> bufferedEvents(List<Service> services) async {
  final log = ServiceLog();
  services.take(3).forEach(log.add);
  print('Три події додано до підписки');

  final subscription = log.stream.listen((s) => print('Подія: ${s.id}'));
  await Future<void>.delayed(Duration.zero);
  await subscription.cancel();
  await log.close();
  print('Підписку скасовано');
}

/// Надсилає в [log] запис, помилку й ще один запис, потім закриває журнал.
Future<void> _emitWithError(ServiceLog log, List<Service> services) async {
  log
    ..add(services[0])
    ..addError(StateError('збій у потоці'))
    ..add(services[1]);
  await log.close();
}

/// Читає [stream] через `await for`: помилка перериває цикл.
Future<void> _readAwaitFor(Stream<Service> stream) async {
  try {
    await for (final s in stream) {
      print('await for: ${s.plate}');
    }
  } on StateError catch (e) {
    print('await for: помилка “${e.message}”, цикл перервано');
  }
}

/// Читає [stream] через `listen` із `cancelOnError: false`.
Future<void> _readListen(Stream<Service> stream) async {
  final done = Completer<void>();
  final subscription = stream.listen(
    (s) => print('listen: ${s.plate}'),
    onError: (Object e) => print('listen: помилка “$e”, підписка жива'),
    onDone: done.complete,
    cancelOnError: false,
  );
  await done.future;
  await subscription.cancel();
}

/// Порівнює `await for` і `listen` на потоці з помилкою посередині.
Future<void> errorInStream(List<Service> services) async {
  final first = ServiceLog();
  final reading = _readAwaitFor(first.stream);
  await _emitWithError(first, services);
  await reading;

  final second = ServiceLog();
  final listening = _readListen(second.stream);
  await _emitWithError(second, services);
  await listening;
}

/// Підписується двічі на одноразовий і на широкомовний потік.
Future<void> subscribeTwice() async {
  final single = ServiceLog();
  final first = single.stream.listen((_) {});
  try {
    single.stream.listen((_) {});
  } on StateError catch (e) {
    print('Одноразовий потік: ${e.message}');
  }
  await first.cancel();
  await single.close();

  final broadcast = ServiceLog(broadcast: true);
  final a = broadcast.stream.listen((_) {});
  final b = broadcast.stream.listen((_) {});
  print('Широкомовний потік: дві підписки створено');
  await a.cancel();
  await b.cancel();
  await broadcast.close();
}

/// Конвеєр над потоком подій: `where`, `map`, `take`.
///
/// Підписку скасовує `take`, коли набрано [pipelineCount] подій.
Future<void> pipeline(List<Service> services) async {
  final log = ServiceLog();
  final reading = log.stream
      .where((s) => s.cost > expensiveCost)
      .map((s) => '${s.plate.masked} – ${s.work.name}, ${s.cost}')
      .take(pipelineCount)
      .forEach(print);
  services.forEach(log.add);
  await reading;
  await log.close();
}

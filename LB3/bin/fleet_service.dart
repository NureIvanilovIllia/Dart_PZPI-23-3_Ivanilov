import 'package:fleet_service/async_repository.dart';
import 'package:fleet_service/data.dart';
import 'package:fleet_service/experiments.dart';
import 'package:fleet_service/service.dart';

/// Розбирає журнал і по черзі показує асинхронні можливості Dart.
Future<void> main() async {
  final services = [for (final line in rawRecords) ?Service.tryParse(line)]
      .where((s) => s.isValid)
      .toList();
  print('Записів, що пройшли перевірку: ${services.length}');

  final repo = AsyncRepository<Service>();
  await Future.wait(services.map(repo.save));

  final id = services.first.id;
  print('Завантажено: ${await repo.load(id)}');
  print('Видалено: ${await repo.delete(id)}');
  print('Після видалення: ${await repo.load(id)}');

  print('\nЗабутий await:');
  await forgottenAwait(repo, services.first);

  final timing = await compareTiming();
  print('\nТри операції по 500 мс:');
  print('Послідовно: ${timing.sequentialMs} мс');
  print('Одночасно: ${timing.concurrentMs} мс');

  print('\nПомилка в одній з трьох операцій:');
  await waitErrors();

  print('\nTry/catch без await:');
  await uncaughtError();

  print('\nПотік сховища через await for:');
  await consumeAll(repo);

  print('\nЛінивість генератора:');
  await lazyGenerator(repo);

  print('\nПодії до підписки:');
  await bufferedEvents(services);

  print('\nПомилка посеред потоку:');
  await errorInStream(services);

  print('\nДві підписки:');
  await subscribeTwice();

  print('\nКонвеєр над подіями:');
  await pipeline(services);
}

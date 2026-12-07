import 'package:fleet_service/async_repository.dart';
import 'package:fleet_service/data.dart';
import 'package:fleet_service/service.dart';

/// Розбирає журнал, наповнює асинхронне сховище й показує його операції.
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
}

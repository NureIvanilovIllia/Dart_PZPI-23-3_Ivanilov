import 'package:fleet_service/async_repository.dart';
import 'package:fleet_service/service.dart';
import 'package:fleet_service/service_log.dart';
import 'package:test/test.dart';

Service makeRecord(String work, String date) =>
    Service.fromCsv('AX1234BC;$work;100000;$date;1000.00;СТО Мотор');

void main() {
  final first = makeRecord('Діагностика', '2026-03-01');
  final second = makeRecord('Шиномонтаж', '2026-03-02');
  final third = makeRecord('Заміна масла', '2026-03-03');

  group('AsyncRepository', () {
    var repo = AsyncRepository<Service>();

    setUp(() {
      repo = AsyncRepository<Service>();
    });

    test('load повертає збережений запис', () async {
      await repo.save(first);
      expect(await repo.load(first.id), first);
    });

    test('load невідомого id повертає null', () async {
      await expectLater(repo.load('немає'), completion(isNull));
    });

    test('delete каже, чи був запис у сховищі', () async {
      await repo.save(first);
      expect(await repo.delete(first.id), isTrue);
      expect(await repo.delete(first.id), isFalse);
      expect(await repo.load(first.id), isNull);
    });

    test('watchAll видає записи в порядку збереження', () async {
      await repo.save(first);
      await repo.save(second);
      await repo.save(third);
      await expectLater(
        repo.watchAll(),
        emitsInOrder([first, second, third, emitsDone]),
      );
    });
  });

  group('ServiceLog', () {
    var log = ServiceLog();

    setUp(() {
      log = ServiceLog();
    });

    test('події надходять у порядку додавання', () async {
      final expectation = expectLater(
        log.stream,
        emitsInOrder([first, second, emitsDone]),
      );
      log
        ..add(first)
        ..add(second);
      await log.close();
      await expectation;
    });

    test('помилка посеред потоку приходить подією помилки', () async {
      final expectation = expectLater(
        log.stream,
        emitsInOrder([first, emitsError(isA<StateError>()), second]),
      );
      log
        ..add(first)
        ..addError(StateError('збій'))
        ..add(second);
      await expectation;
      await log.close();
    });

    test('одноразовий потік не приймає другу підписку', () async {
      final subscription = log.stream.listen((_) {});
      expect(() => log.stream.listen((_) {}), throwsStateError);
      await subscription.cancel();
    });

    test('широкомовний потік доставляє подію обом підписникам', () async {
      final broadcast = ServiceLog(broadcast: true);
      final a = broadcast.stream.first;
      final b = broadcast.stream.first;
      broadcast.add(first);
      expect(await Future.wait([a, b]), [first, first]);
      await broadcast.close();
    });
  });
}

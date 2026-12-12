# fleet_service

Лабораторна робота 3 з Dart, варіант 15 – технічне обслуговування автопарку. Модель з ЛР2 доповнена асинхронним шаром: сховище на `Future`, потоки подій на `Stream` і важке обчислення в окремому ізоляті. Джерело даних імітується затримками `Future.delayed`, файли й мережа з’являться в ЛР4.

## Запуск

```
dart pub get
dart run
dart run bin/isolate_demo.dart
dart test
dart analyze
dart format .
```

## Структура

- `bin/fleet_service.dart` – точка входу: розбирає журнал і по черзі показує `Future`, `Stream` та помилки в них;
- `bin/isolate_demo.dart` – друга точка входу, тільки для ізолятів. Важке обчислення триває секунди, тому воно не входить у кожен запуск основної програми;
- `lib/async_repository.dart` – асинхронне сховище `AsyncRepository<T>`: `load`, `save`, `delete`, потік `watchAll`;
- `lib/service_log.dart` – джерело подій `ServiceLog` на `StreamController`;
- `lib/experiments.dart` – експерименти з `Future` і `Stream` (забутий `await`, час, помилки, підписки, конвеєр);
- `lib/heavy.dart` – важке обчислення й заміри з `Isolate.run`;
- решта файлів у `lib/` без змін з ЛР2 (модель `Service`, `Work`, `Contractor`, синхронне `Repository<T>`);
- `test/service_test.dart` – тести з ЛР2, `test/async_test.dart` – тести асинхронного шару.

## Типи й рішення

- `AsyncRepository<T extends Identifiable>` – окремий клас, а не зміна `Repository` з ЛР2: інакше кожен виклик сховища в ЛР2 став би асинхронним. Кожна операція повертає `Future`, затримки винесено в константи `loadDelay`, `saveDelay`, `deleteDelay`, `watchDelay`;
- `watchAll` – генератор `async*`: сутності видаються по одній, а тіло не виконується, доки на потік ніхто не підписався. Цикл іде за копією `[..._items.values]`, бо між елементами є очікування, а за цей час сховище могло змінитися;
- `ServiceLog` ховає `StreamController` і віддає назовні лише `Stream<Service>`. За замовчуванням потік одноразовий і тримає події в буфері до першої підписки, тому три події, додані до `listen`, не губляться. З `broadcast: true` потік допускає кілька підписок, але події без слухача пропадають;
- кожне `listen` має явну точку скасування: `subscription.cancel()` або `take` у конвеєрі. Результат `listen` не ігнорується;
- результати з кількома числами лишились записами (record): `Measurement` у `heavy.dart`, `({int sequentialMs, int concurrentMs})` у `compareTiming`;
- ізолят застосовано тільки до `countPrimes` – єдиного справді важкого синхронного обчислення. Функції для `Isolate.run` оголошено на верхньому рівні без захоплення змінних, щоб їх можна було передати в інший ізолят.

## Лінти

В `analysis_options.yaml` до правил ЛР2 додано `unawaited_futures` і `discarded_futures`. У `lib/experiments.dart` два рядки `// ignore: unawaited_futures` навмисні: вони стоять там, де за методичкою показано забутий `await` і помилку без `await`.

## Залежності

Пакетів для роботи програми немає: `Future`, `Stream` і `Isolate` входять до стандартної бібліотеки (`dart:async`, `dart:isolate`). У `dev_dependencies` дві залежності:

- `lints` – набір правил `package:lints/recommended.yaml` для `dart analyze`;
- `test` – пакет для `dart test`: матчери `emitsInOrder`, `emitsError`, `emitsDone` і `expectLater` перевіряють порядок подій у потоці й помилки. Тести з `group` і `setUp` лишаються в одному офіційному пакеті.

Розглянуті й не взяті:

- `async` (`StreamQueue`, `StreamGroup`) – потрібні для складного об’єднання потоків, а тут один потік за раз;
- `rxdart` – підтримує subject-и й повтор останньої події, а вистачає звичайного `StreamController`;
- `fake_async` – віртуальний час для тестів. Затримки в коді по 100–300 мс, тести проходять за кілька секунд і з реальним часом.

## Використання `!`, `late`, `dynamic`, `as`

Оператор `!`, `late`, `dynamic` і явні приведення `as` у проєкті (разом із тестами) не використовуються. У тестах змінні `repo` і `log` одразу ініціалізуються й перезаписуються в `setUp`, тому `late` не потрібен.

## Дата

Як і в ЛР1 і ЛР2, перевірка “дата не з майбутнього” бере фіксовану `referenceDate` (07.11.2026), а не `DateTime.now()`.

## Вивід `dart analyze`

```
Analyzing LB3...
No issues found!
```

## Вивід `dart test`

```
+18: All tests passed!
```

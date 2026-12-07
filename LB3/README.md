# fleet_service

Лабораторна робота 3 з Dart, варіант 15 – технічне обслуговування автопарку. Модель з ЛР2 доповнюється асинхронним шаром: сховище на `Future`, потоки подій на `Stream` і важке обчислення в окремому ізоляті.

## Запуск

```
dart pub get
dart run
dart test
dart analyze
dart format .
```

## Структура

- `bin/fleet_service.dart` – точка входу, тільки викликає код з `lib/` і друкує результат;
- `lib/async_repository.dart` – асинхронне сховище `AsyncRepository<T>`;
- решта файлів у `lib/` без змін з ЛР2 (модель `Service`, `Work`, `Contractor`, синхронне `Repository<T>`).

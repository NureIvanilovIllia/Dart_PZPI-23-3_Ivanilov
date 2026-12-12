import 'dart:async';

import 'service.dart';

/// Журнал, який повідомляє про нові записи обслуговування через потік.
class ServiceLog {
  /// Створює журнал.
  ///
  /// За замовчуванням потік одноразовий; з [broadcast] він широкомовний і
  /// допускає кілька підписок.
  ServiceLog({bool broadcast = false})
    : _controller = broadcast
          ? StreamController<Service>.broadcast()
          : StreamController<Service>();

  final StreamController<Service> _controller;

  /// Потік записів.
  Stream<Service> get stream => _controller.stream;

  /// Повідомляє про новий запис [service].
  void add(Service service) => _controller.add(service);

  /// Повідомляє про помилку джерела.
  void addError(Object error) => _controller.addError(error);

  /// Закриває журнал; результат завершується, коли подія завершення
  /// доставлена або підписку скасовано.
  Future<void> close() => _controller.close();
}

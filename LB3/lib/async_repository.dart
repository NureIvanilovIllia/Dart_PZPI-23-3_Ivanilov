import 'repository.dart';

/// Затримка завантаження сутності, імітує звернення до віддаленого джерела.
const loadDelay = Duration(milliseconds: 300);

/// Затримка збереження сутності.
const saveDelay = Duration(milliseconds: 200);

/// Затримка видалення сутності.
const deleteDelay = Duration(milliseconds: 200);

/// Асинхронне сховище сутностей предметної області.
///
/// Кожна операція повертає [Future], тому виклик без `await` підсвічується
/// лінтами `unawaited_futures` і `discarded_futures`.
class AsyncRepository<T extends Identifiable> {
  final Map<String, T> _items = {};

  /// Повертає сутність за ідентифікатором [id] або `null`.
  Future<T?> load(String id) async {
    await Future<void>.delayed(loadDelay);
    return _items[id];
  }

  /// Зберігає [item]; сутність із таким самим `id` замінюється.
  Future<void> save(T item) async {
    await Future<void>.delayed(saveDelay);
    _items[item.id] = item;
  }

  /// Видаляє сутність за [id]; повертає `true`, якщо вона була в сховищі.
  Future<bool> delete(String id) async {
    await Future<void>.delayed(deleteDelay);
    return _items.remove(id) != null;
  }
}

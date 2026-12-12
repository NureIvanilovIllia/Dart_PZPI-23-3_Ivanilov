import 'dart:async';
import 'dart:isolate';

/// Верхня межа підрахунку простих чисел.
const primeLimit = 2000000;

/// Інтервал таймера, за яким видно, чи живий ізолят під час обчислення.
const tickInterval = Duration(milliseconds: 50);

/// Кількість простих чисел до [limit]: повний перебір дільників.
///
/// Обчислення синхронне й важке, тому в головному ізоляті воно блокує цикл
/// подій.
int countPrimes(int limit) {
  var count = 0;
  for (var n = 2; n <= limit; n++) {
    var isPrime = true;
    for (var d = 2; d * d <= n; d++) {
      if (n % d == 0) {
        isPrime = false;
        break;
      }
    }
    if (isPrime) count++;
  }
  return count;
}

/// Результат одного вимірювання: відповідь, час у мілісекундах і кількість
/// тиків таймера за цей час.
typedef Measurement = ({int primes, int ms, int ticks});

Future<int> _primesInMain() async => countPrimes(primeLimit);

Future<int> _primesInIsolate() => Isolate.run(() => countPrimes(primeLimit));

Future<Measurement> _measure(Future<int> Function() compute) async {
  var ticks = 0;
  final timer = Timer.periodic(tickInterval, (_) => ticks++);
  final watch = Stopwatch()..start();
  final primes = await compute();
  final ms = watch.elapsedMilliseconds;
  timer.cancel();
  return (primes: primes, ms: ms, ticks: ticks);
}

/// Рахує прості числа в головному ізоляті.
Future<Measurement> primesInMain() => _measure(_primesInMain);

/// Рахує прості числа в окремому ізоляті через [Isolate.run].
Future<Measurement> primesInIsolate() => _measure(_primesInIsolate);

int _counter = 0;

int _bump() {
  _counter++;
  return _counter;
}

/// Змінює глобальну змінну всередині [Isolate.run].
///
/// Кожен ізолят має власну пам’ять і власну копію глобальних змінних,
/// тому зміна в ізоляті не видна в головному.
Future<({int inside, int outside})> globalInIsolate() async {
  _counter = 10;
  final inside = await Isolate.run(_bump);
  return (inside: inside, outside: _counter);
}

/// Generation counter so a later search can ignore a slower earlier GET.
class SearchRequestGate {
  int _generation = 0;

  int get generation => _generation;

  int next() => ++_generation;

  bool isCurrent(int generation) => generation == _generation;
}

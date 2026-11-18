import 'dart:math';

enum Ingredient {
  satay('Satay'),
  kuahKacang('Kuah Kacang'),
  ais('Ais'),
  cendol('Cendol'),
  santan('Santan'),
  gulaMelaka('Gula Melaka'),
  nasi('Nasi'),
  sambal('Sambal'),
  ikanBilis('Ikan Bilis'),
  telur('Telur');

  const Ingredient(this.label);
  final String label;
}

enum Dish {
  satay('Satay', [Ingredient.satay, Ingredient.kuahKacang], 0),
  cendol('Cendol', [Ingredient.ais, Ingredient.cendol, Ingredient.santan, Ingredient.gulaMelaka], 3),
  nasiLemak('Nasi Lemak', [Ingredient.nasi, Ingredient.sambal, Ingredient.ikanBilis, Ingredient.telur], 6);

  const Dish(this.label, this.recipe, this.unlockAt);
  final String label;
  final List<Ingredient> recipe;

  /// Customers served before this dish starts appearing.
  final int unlockAt;
}

class Customer {
  Customer(this.dish, this.patience, this.look) : patienceLeft = patience;

  final Dish dish;
  final double patience;
  final int look;
  double patienceLeft;

  /// How many ingredients of the recipe are on this customer's plate.
  int progress = 0;

  Ingredient? get next => progress < dish.recipe.length ? dish.recipe[progress] : null;
}

sealed class PasarEvent {
  const PasarEvent(this.spot);
  final int spot;
}

class Added extends PasarEvent {
  const Added(super.spot, this.ingredient);
  final Ingredient ingredient;
}

class Wrong extends PasarEvent {
  const Wrong(super.spot);
}

class ServedOrder extends PasarEvent {
  const ServedOrder(super.spot, this.points, this.combo);
  final int points;
  final int combo;
}

class LeftAngry extends PasarEvent {
  const LeftAngry(super.spot);
}

/// The rules of Pasar Malam Rush, with no drawing code.
///
/// Customers line up at three spots along the counter. Pick a customer,
/// then tap their recipe's ingredients in order. A wrong ingredient costs
/// them patience; a customer whose patience runs out walks off and you get a
/// strike. Three strikes and the stall closes for the night.
class PasarMalam {
  PasarMalam({Random? rng}) : _rng = rng ?? Random() {
    newGame();
  }

  static const int spots = 3;
  static const int maxStrikes = 3;
  static const double wrongPenalty = 2;

  final Random _rng;
  final List<Customer?> counter = List.filled(spots, null);
  int? selected;
  int served = 0;
  int strikes = 0;
  int combo = 0;
  double _spawnTimer = 0;

  bool get over => strikes >= maxStrikes;
  List<Dish> get unlocked => Dish.values.where((d) => served >= d.unlockAt).toList();
  bool isUnlocked(Ingredient i) => unlocked.any((d) => d.recipe.contains(i));

  /// Seconds between new customers; the night gets busier.
  double get spawnInterval => max(2.2, 6.0 - served * 0.2);

  void newGame() {
    counter.fillRange(0, spots, null);
    selected = null;
    served = 0;
    strikes = 0;
    combo = 0;
    _spawnTimer = 0;
    spawn();
  }

  /// Puts a new customer at a free spot. Returns false if the counter is full.
  bool spawn({Dish? dish}) {
    final free = [for (var i = 0; i < spots; i++) if (counter[i] == null) i];
    if (free.isEmpty) return false;
    final spot = free[_rng.nextInt(free.length)];
    final options = unlocked;
    final d = dish ?? options[_rng.nextInt(options.length)];
    final rush = 1 - min(0.35, served * 0.02);
    counter[spot] = Customer(d, (d.recipe.length * 3.5 + 7) * rush, _rng.nextInt(1 << 20));
    selected ??= spot;
    return true;
  }

  void select(int spot) {
    if (counter[spot] != null) selected = spot;
  }

  /// The customer with the least patience left, for auto-selecting.
  int? get _mostUrgent {
    int? best;
    for (var i = 0; i < spots; i++) {
      final c = counter[i];
      if (c != null && (best == null || c.patienceLeft < counter[best]!.patienceLeft)) best = i;
    }
    return best;
  }

  PasarEvent? tap(Ingredient ing) {
    if (over) return null;
    if (selected == null || counter[selected!] == null) selected = _mostUrgent;
    final spot = selected;
    if (spot == null) return null;
    final c = counter[spot]!;
    if (c.next != ing) {
      c.patienceLeft -= wrongPenalty;
      combo = 0;
      return Wrong(spot);
    }
    c.progress++;
    if (c.next != null) return Added(spot, ing);

    combo++;
    served++;
    final points = 10 + 5 * c.dish.recipe.length + c.patienceLeft.ceil() + (combo - 1) * 2;
    counter[spot] = null;
    selected = _mostUrgent;
    return ServedOrder(spot, points, combo);
  }

  List<PasarEvent> step(double dt) {
    final events = <PasarEvent>[];
    if (over) return events;
    _spawnTimer += dt;
    if (_spawnTimer >= spawnInterval) {
      _spawnTimer = 0;
      spawn();
    }
    if (counter.every((c) => c == null)) {
      // Never leave the player with nobody to serve.
      spawn();
      _spawnTimer = 0;
    }
    for (var i = 0; i < spots; i++) {
      final c = counter[i];
      if (c == null) continue;
      c.patienceLeft -= dt;
      if (c.patienceLeft <= 0) {
        counter[i] = null;
        strikes++;
        combo = 0;
        events.add(LeftAngry(i));
        if (selected == i) selected = _mostUrgent;
        if (over) break;
      }
    }
    return events;
  }
}

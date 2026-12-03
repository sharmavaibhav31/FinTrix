/// Immutable monetary value stored strictly as integer paise (NFR-03).
/// No floating-point arithmetic is used in any calculation.
class Money implements Comparable<Money> {
  final int paise;

  const Money.fromPaise(this.paise);

  const Money.fromRupees(int rupees) : paise = rupees * 100;

  static const Money zero = Money.fromPaise(0);

  /// Parses a decimal string like "1234.56", "-50", or "1,23,456.7" into paise
  /// without using floating-point arithmetic.
  factory Money.parse(String input) {
    final cleaned = input.trim().replaceAll(',', '').replaceAll('₹', '').trim();
    if (cleaned.isEmpty) {
      throw FormatException('Empty money string', input);
    }

    final isNegative = cleaned.startsWith('-');
    final unsigned = (isNegative || cleaned.startsWith('+'))
        ? cleaned.substring(1)
        : cleaned;

    if (unsigned.isEmpty) {
      throw FormatException('Invalid money string', input);
    }

    final parts = unsigned.split('.');
    if (parts.length > 2) {
      throw FormatException('Multiple decimal points in money string', input);
    }

    final rupeesPart = parts[0].isEmpty ? 0 : int.parse(parts[0]);
    var paisePart = 0;
    if (parts.length == 2) {
      final frac = parts[1];
      if (frac.isNotEmpty) {
        if (frac.length == 1) {
          paisePart = int.parse(frac) * 10;
        } else if (frac.length == 2) {
          paisePart = int.parse(frac);
        } else {
          // Round half-up at the 3rd decimal digit using integer arithmetic only.
          paisePart = int.parse(frac.substring(0, 2));
          final thirdDigit = int.parse(frac[2]);
          if (thirdDigit >= 5) {
            paisePart += 1;
          }
        }
      }
    }

    final total = rupeesPart * 100 + paisePart;
    return Money.fromPaise(isNegative ? -total : total);
  }

  /// Converts a legacy double amount to integer paise using integer rounding.
  /// Only intended for migrating legacy FinTrix 1.x data.
  factory Money.fromLegacyDouble(double amount) {
    if (amount.isNaN || amount.isInfinite) {
      return Money.zero;
    }
    return Money.fromPaise((amount * 100).round());
  }

  bool get isZero => paise == 0;
  bool get isPositive => paise > 0;
  bool get isNegative => paise < 0;

  Money operator +(Money other) => Money.fromPaise(paise + other.paise);
  Money operator -(Money other) => Money.fromPaise(paise - other.paise);
  Money operator -() => Money.fromPaise(-paise);

  Money abs() => Money.fromPaise(paise.abs());
  Money clampZero() => paise < 0 ? Money.zero : this;

  /// Integer division rounded down (floor toward zero for positive amounts).
  Money divideByDays(int days) {
    if (days <= 0) {
      throw ArgumentError.value(days, 'days', 'Must be positive');
    }
    return Money.fromPaise(paise ~/ days);
  }

  /// Splits this [Money] across [weights] so that the returned parts sum
  /// strictly to [paise] (remainder paise distributed 1-by-1 from index 0).
  List<Money> allocateByWeights(List<int> weights) {
    if (weights.isEmpty) {
      throw ArgumentError.value(weights, 'weights', 'Must not be empty');
    }
    final totalWeight = weights.fold<int>(0, (sum, w) {
      if (w < 0) {
        throw ArgumentError.value(w, 'weights', 'Weights cannot be negative');
      }
      return sum + w;
    });
    if (totalWeight == 0) {
      throw ArgumentError.value(weights, 'weights', 'Sum of weights must be > 0');
    }

    final sign = paise < 0 ? -1 : 1;
    final absPaise = paise.abs();
    final shares = List<int>.filled(weights.length, 0);
    var allocated = 0;

    for (var i = 0; i < weights.length; i++) {
      final share = (absPaise * weights[i]) ~/ totalWeight;
      shares[i] = share;
      allocated += share;
    }

    var remainder = absPaise - allocated;
    var idx = 0;
    while (remainder > 0) {
      if (weights[idx] > 0) {
        shares[idx] += 1;
        remainder -= 1;
      }
      idx = (idx + 1) % weights.length;
    }

    return shares.map((s) => Money.fromPaise(s * sign)).toList();
  }

  /// Formats in Indian numbering system (lakh/crore grouping) with ₹ symbol.
  String formatIndian({bool showPaise = false, String symbol = '₹'}) {
    final neg = paise < 0;
    final absVal = paise.abs();
    final rupees = absVal ~/ 100;
    final remPaise = absVal % 100;

    final grouped = _formatIndianGrouping(rupees);
    final prefix = neg ? '-$symbol' : symbol;
    if (!showPaise && remPaise == 0) {
      return '$prefix$grouped';
    }
    final paiseStr = remPaise.toString().padLeft(2, '0');
    return '$prefix$grouped.$paiseStr';
  }

  static String _formatIndianGrouping(int value) {
    final s = value.toString();
    if (s.length <= 3) return s;
    final lastThree = s.substring(s.length - 3);
    var rest = s.substring(0, s.length - 3);
    final pairs = <String>[];
    while (rest.length > 2) {
      pairs.add(rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) {
      pairs.add(rest);
    }
    return '${pairs.reversed.join(',')},$lastThree';
  }

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  bool operator <(Money other) => paise < other.paise;
  bool operator <=(Money other) => paise <= other.paise;
  bool operator >(Money other) => paise > other.paise;
  bool operator >=(Money other) => paise >= other.paise;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Money && other.paise == paise);

  @override
  int get hashCode => paise.hashCode;

  @override
  String toString() => formatIndian(showPaise: true);
}


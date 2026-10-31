import 'upi_parser.dart';

enum DedupeDecision { unique, duplicate, ambiguousReview }

class DedupeResult {
  final DedupeDecision decision;
  final CaptureCandidate? matchedExisting;

  const DedupeResult({required this.decision, this.matchedExisting});
}

/// Pure Dart deduplication engine across capture sources (FR-CAP-07).
/// Ambiguous pairs go to review and are never silently merged.
class DedupeEngine {
  const DedupeEngine._();

  static DedupeResult evaluate(
    CaptureCandidate incoming,
    Iterable<CaptureCandidate> existing, {
    Duration timeWindow = const Duration(minutes: 15),
  }) {
    final incomingRef = incoming.referenceNumber?.trim().toLowerCase();
    if (incomingRef != null && incomingRef.isNotEmpty) {
      for (final item in existing) {
        final itemRef = item.referenceNumber?.trim().toLowerCase();
        if (itemRef != null && itemRef == incomingRef) {
          return DedupeResult(
            decision: DedupeDecision.duplicate,
            matchedExisting: item,
          );
        }
      }
    }

    for (final item in existing) {
      final sameAmount = item.amount == incoming.amount;
      final sameDirection = item.direction == incoming.direction;
      final sameAccount = (item.accountTail == null ||
              incoming.accountTail == null) ||
          item.accountTail == incoming.accountTail;
      final diff = incoming.timestamp.difference(item.timestamp).abs();

      if (sameAmount && sameDirection && sameAccount && diff <= timeWindow) {
        return DedupeResult(
          decision: DedupeDecision.ambiguousReview,
          matchedExisting: item,
        );
      }
    }

    return const DedupeResult(decision: DedupeDecision.unique);
  }
}


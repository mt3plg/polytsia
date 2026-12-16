part of 'requests_bloc.dart';

enum RequestDecision { approve, reject, issue, complete }

sealed class RequestsEvent {
  const RequestsEvent();
}

final class RequestsSubscriptionRequested extends RequestsEvent {
  const RequestsSubscriptionRequested();
}

final class RequestDecisionMade extends RequestsEvent {
  const RequestDecisionMade(this.id, this.decision, {this.reason});

  final String id;
  final RequestDecision decision;

  // причина відмови
  final String? reason;
}

// відскановано qr з пропуску (або введено код вручну): видати, якщо заявку підтверджено
final class RequestScanned extends RequestsEvent {
  const RequestScanned(this.raw);

  final String raw;
}

import 'package:flutter/foundation.dart';

@immutable
class MembershipPlan {
  final String id;
  final String name;
  final String durationLabel;
  final int price;
  final int activeMembers;
  final bool includesPt;

  const MembershipPlan({
    required this.id,
    required this.name,
    required this.durationLabel,
    required this.price,
    required this.activeMembers,
    this.includesPt = false,
  });
}

@immutable
class TrainerCoach {
  final String id;
  final String name;
  final String specialty;
  final int activeClients;
  final int maxClients;

  const TrainerCoach({
    required this.id,
    required this.name,
    required this.specialty,
    required this.activeClients,
    required this.maxClients,
  });

  TrainerCoach copyWith({int? activeClients}) {
    return TrainerCoach(
      id: id,
      name: name,
      specialty: specialty,
      activeClients: activeClients ?? this.activeClients,
      maxClients: maxClients,
    );
  }
}

@immutable
class GymEventItem {
  final String id;
  final String title;
  final String dateTime;
  final int ticketPrice;
  final int soldCount;
  final int capacity;

  const GymEventItem({
    required this.id,
    required this.title,
    required this.dateTime,
    required this.ticketPrice,
    required this.soldCount,
    required this.capacity,
  });
}

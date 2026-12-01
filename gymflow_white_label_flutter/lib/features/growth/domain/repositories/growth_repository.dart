import '../entities/growth_entities.dart';

abstract interface class GrowthRepository {
  List<MembershipPlan> fetchPlans();
  List<TrainerCoach> fetchTrainers();
  List<GymEventItem> fetchEvents(String gymCity);
}

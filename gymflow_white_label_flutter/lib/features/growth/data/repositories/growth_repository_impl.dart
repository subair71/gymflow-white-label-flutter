import '../../domain/entities/growth_entities.dart';
import '../../domain/repositories/growth_repository.dart';

class GrowthRepositoryImpl implements GrowthRepository {
  @override
  List<MembershipPlan> fetchPlans() {
    return const [
      MembershipPlan(
        id: 'pl_1',
        name: 'Monthly Strength',
        durationLabel: '30 days · Full floor',
        price: 1500,
        activeMembers: 84,
      ),
      MembershipPlan(
        id: 'pl_2',
        name: 'Quarterly Cardio + Floor',
        durationLabel: '90 days · Group classes',
        price: 3800,
        activeMembers: 62,
      ),
      MembershipPlan(
        id: 'pl_3',
        name: 'Annual Strength Pro',
        durationLabel: '365 days · Freeze allowed',
        price: 12000,
        activeMembers: 41,
      ),
      MembershipPlan(
        id: 'pl_4',
        name: 'PT + Strength Bundle',
        durationLabel: '30 days · 12 PT sessions',
        price: 4500,
        activeMembers: 27,
        includesPt: true,
      ),
    ];
  }

  @override
  List<TrainerCoach> fetchTrainers() {
    return const [
      TrainerCoach(
        id: 'tr_1',
        name: 'Vishnu Raj',
        specialty: 'Strength & Hypertrophy',
        activeClients: 11,
        maxClients: 15,
      ),
      TrainerCoach(
        id: 'tr_2',
        name: 'Kavya Ramesh',
        specialty: 'HIIT & Fat Loss',
        activeClients: 9,
        maxClients: 12,
      ),
      TrainerCoach(
        id: 'tr_3',
        name: 'Sandeep Kumar',
        specialty: 'Olympic Lifting',
        activeClients: 6,
        maxClients: 10,
      ),
    ];
  }

  @override
  List<GymEventItem> fetchEvents(String gymCity) {
    return [
      GymEventItem(
        id: 'ev_1',
        title: '$gymCity Deadlift Meet',
        dateTime: 'Sun, 06 Dec · 07:00 AM',
        ticketPrice: 499,
        soldCount: 38,
        capacity: 50,
      ),
      const GymEventItem(
        id: 'ev_2',
        title: 'Mobility & Injury Prevention Clinic',
        dateTime: 'Sat, 12 Dec · 08:30 AM',
        ticketPrice: 299,
        soldCount: 21,
        capacity: 30,
      ),
    ];
  }
}

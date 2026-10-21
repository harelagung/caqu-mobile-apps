import 'priority_data.dart';

abstract interface class PriorityRepository {
  Future<PriorityData> forMonth(DateTime month);
}

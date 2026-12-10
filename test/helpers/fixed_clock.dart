import 'package:cinema_app/core/utils/clock.dart';

class FixedClock extends Clock {
  FixedClock(this.current);

  DateTime current;

  @override
  DateTime now() => current;
}

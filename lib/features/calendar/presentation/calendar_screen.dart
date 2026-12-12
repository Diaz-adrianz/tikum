import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:tikum/core/strings.dart';

class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context) => FScaffold(
    header: FHeader(title: Text(S.navCalendar)),
    child: const Center(child: Text(S.loading)),
  );
}

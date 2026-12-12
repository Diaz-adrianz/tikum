import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:tikum/core/strings.dart';

class EventFormScreen extends StatelessWidget {
  const EventFormScreen({this.eventId, super.key});

  final String? eventId;

  @override
  Widget build(BuildContext context) => FScaffold(
    header: FHeader(title: Text(S.saveEvent)),
    child: Center(child: Text(eventId ?? S.loading)),
  );
}

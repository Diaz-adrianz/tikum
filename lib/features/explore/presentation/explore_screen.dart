import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:tikum/core/strings.dart';

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) => FScaffold(
    header: FHeader(title: Text(S.navExplore)),
    child: const Center(child: Text(S.loading)),
  );
}

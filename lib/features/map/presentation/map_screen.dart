import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:tikum/core/strings.dart';

class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) => FScaffold(
    header: FHeader(title: Text(S.navMap)),
    child: const Center(child: Text(S.loading)),
  );
}

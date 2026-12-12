import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:tikum/core/strings.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) => FScaffold(
    header: FHeader(title: Text(S.profile)),
    child: const Center(child: Text(S.loading)),
  );
}

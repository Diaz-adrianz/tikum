import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:tikum/core/strings.dart';
import 'package:tikum/features/events/domain/event_filters.dart';
import 'package:tikum/features/static_data/domain/campus.dart';
import 'package:tikum/features/static_data/domain/category.dart';
import 'package:tikum/features/static_data/domain/major.dart';

Future<EventFilters?> showEventFilterSheet(
  BuildContext context, {
  required EventFilters initial,
  required List<Category> categories,
  required List<Campus> campuses,
  required List<Major> majors,
}) => showFSheet<EventFilters>(
  context: context,
  side: FLayout.btt,
  useRootNavigator: true,
  mainAxisMaxRatio: 0.85,
  builder: (context) => _EventFilterSheet(
    initial: initial,
    categories: categories,
    campuses: campuses,
    majors: majors,
  ),
);

class _EventFilterSheet extends StatefulWidget {
  const _EventFilterSheet({
    required this.initial,
    required this.categories,
    required this.campuses,
    required this.majors,
  });

  final EventFilters initial;
  final List<Category> categories;
  final List<Campus> campuses;
  final List<Major> majors;

  @override
  State<_EventFilterSheet> createState() => _EventFilterSheetState();
}

class _EventFilterSheetState extends State<_EventFilterSheet> {
  late Set<int> _categoryIds = widget.initial.categoryIds.toSet();
  late Set<int> _campusIds = widget.initial.campusIds.toSet();
  late Set<int> _majorIds = widget.initial.majorIds.toSet();

  void _apply() {
    Navigator.of(context).pop(
      EventFilters(
        categoryIds: _sorted(_categoryIds),
        campusIds: _sorted(_campusIds),
        majorIds: _sorted(_majorIds),
      ),
    );
  }

  void _clear() {
    setState(() {
      _categoryIds = {};
      _campusIds = {};
      _majorIds = {};
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colors.background,
        borderRadius: theme.style.borderRadius.lg,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                S.filterTitle,
                style: theme.typography.body.lg.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              FMultiSelect<int>(
                control: FMultiValueControl.lifted(
                  value: _categoryIds,
                  onChange: (value) => setState(() => _categoryIds = value),
                ),
                items: {for (final c in widget.categories) c.name: c.id},
                label: const Text(S.categories),
                hint: const Text(S.allCategories),
                keepHint: false,
              ),
              const SizedBox(height: 12),
              FMultiSelect<int>(
                control: FMultiValueControl.lifted(
                  value: _campusIds,
                  onChange: (value) => setState(() => _campusIds = value),
                ),
                items: {for (final c in widget.campuses) c.name: c.id},
                label: const Text(S.campuses),
                hint: const Text(S.allCampuses),
                keepHint: false,
              ),
              const SizedBox(height: 12),
              FMultiSelect<int>(
                control: FMultiValueControl.lifted(
                  value: _majorIds,
                  onChange: (value) => setState(() => _majorIds = value),
                ),
                items: {for (final m in widget.majors) m.name: m.id},
                label: const Text(S.majors),
                hint: const Text(S.allMajors),
                keepHint: false,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: FButton(
                      variant: .outline,
                      onPress: _clear,
                      child: const Text(S.clear),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FButton(onPress: _apply, child: const Text(S.apply)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

List<int> _sorted(Set<int> values) => values.toList()..sort();

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:tikum/app/router.dart';
import 'package:tikum/core/location/location_providers.dart';
import 'package:tikum/core/strings.dart';
import 'package:tikum/core/supabase/storage_repository.dart';
import 'package:tikum/core/utils/datetime.dart';
import 'package:tikum/core/utils/errors.dart';
import 'package:tikum/core/widgets/toast.dart';
import 'package:tikum/features/auth/providers/auth_providers.dart';
import 'package:tikum/features/events/data/event_repository.dart';
import 'package:tikum/features/events/domain/event.dart';
import 'package:tikum/features/events/domain/event_draft.dart';
import 'package:tikum/features/events/presentation/widgets/map_pin_picker.dart';
import 'package:tikum/features/events/providers/event_providers.dart';
import 'package:tikum/features/guests/providers/guest_providers.dart';
import 'package:tikum/features/static_data/domain/campus.dart';
import 'package:tikum/features/static_data/domain/category.dart';
import 'package:tikum/features/static_data/domain/major.dart';
import 'package:tikum/features/static_data/domain/static_data.dart';
import 'package:tikum/features/static_data/providers/static_data_providers.dart';

class EventFormScreen extends ConsumerStatefulWidget {
  const EventFormScreen({this.eventId, super.key});

  final String? eventId;

  @override
  ConsumerState<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends ConsumerState<EventFormScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _hostAlias = TextEditingController();
  final _locationName = TextEditingController();
  final _locationDetail = TextEditingController();
  final _capacity = TextEditingController();
  final _formUrl = TextEditingController();
  final _picker = ImagePicker();

  String? _persistedId;
  String? _creatorId;
  int? _categoryId;
  int? _campusId;
  Set<int> _majorIds = {};
  double? _latitude;
  double? _longitude;
  String? _mapPlaceId;
  String? _posterUrl;
  Uint8List? _posterBytes;
  bool _uploadingPoster = false;
  DateTime? _startDate;
  DateTime? _endDate;
  DateTime? _deadlineDate;
  FTime? _startTime;
  FTime? _endTime;
  FTime? _deadlineTime;
  bool _requiresForm = false;
  bool _cancelled = false;

  bool _prefilled = false;
  bool _unauthorized = false;
  bool _saving = false;
  bool _created = false;
  String? _titleError;
  String? _locationError;
  String? _startError;
  String? _endError;
  String? _capacityError;
  String? _formUrlError;
  String? _coordinatesError;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _hostAlias.dispose();
    _locationName.dispose();
    _locationDetail.dispose();
    _capacity.dispose();
    _formUrl.dispose();
    super.dispose();
  }

  void _prefill(Event event, List<int> majorIds) {
    _prefilled = true;
    _persistedId = event.id;
    _creatorId = event.creatorId;
    _title.text = event.title;
    _description.text = event.description ?? '';
    _hostAlias.text = event.hostAlias ?? '';
    _locationName.text = event.locationName;
    _locationDetail.text = event.locationDetail ?? '';
    _capacity.text = event.capacity?.toString() ?? '';
    _formUrl.text = event.formUrl ?? '';
    _categoryId = event.categoryId;
    _campusId = event.campusId;
    _majorIds = majorIds.toSet();
    _latitude = event.latitude;
    _longitude = event.longitude;
    _mapPlaceId = event.mapPlaceId;
    _posterUrl = event.posterUrl;
    _requiresForm = event.requiresForm;
    _cancelled = event.isCancelled;

    final start = toJakarta(event.startAt);
    _startDate = DateTime.utc(start.year, start.month, start.day);
    _startTime = FTime(start.hour, start.minute);
    final end = toJakarta(event.endAt);
    _endDate = DateTime.utc(end.year, end.month, end.day);
    _endTime = FTime(end.hour, end.minute);
    final deadline = event.registrationDeadline;
    if (deadline != null) {
      final local = toJakarta(deadline);
      _deadlineDate = DateTime.utc(local.year, local.month, local.day);
      _deadlineTime = FTime(local.hour, local.minute);
    }
  }

  static DateTime? _instant(DateTime? date, FTime? time) {
    if (date == null || time == null) {
      return null;
    }
    return toUtc(
      tz.TZDateTime(
        jakarta,
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ),
    );
  }

  static String? _optional(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  Future<void> _pickPoster() async {
    final eventId = _persistedId;
    if (eventId == null || _uploadingPoster) {
      return;
    }
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1280,
        imageQuality: 85,
      );
      if (file == null) {
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) {
        return;
      }
      setState(() {
        _posterBytes = bytes;
        _uploadingPoster = true;
      });
      final url = await ref
          .read(storageRepositoryProvider)
          .uploadPoster(eventId: eventId, bytes: bytes);
      await ref.read(eventRepositoryProvider).setPoster(eventId, url);
      if (!mounted) {
        return;
      }
      setState(() => _posterUrl = url);
      ref
        ..invalidate(eventDetailProvider(eventId))
        ..invalidate(eventsFeedProvider)
        ..invalidate(joinedEventsProvider)
        ..invalidate(hostedEventsProvider);
      showToast(context, S.posterSaved);
    } catch (error) {
      if (!mounted) {
        return;
      }
      final message = errorMessage(error);
      showToast(
        context,
        message == S.genericError ? S.posterError : message,
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _uploadingPoster = false);
      }
    }
  }

  Future<void> _pickLocation() async {
    LatLng? current;
    if (_latitude != null && _longitude != null) {
      current = LatLng(_latitude!, _longitude!);
    }
    LatLng? fallback;
    final campus = ref.read(selectedCampusProvider);
    if (campus != null && campus.hasCoordinates) {
      fallback = LatLng(campus.latitude!, campus.longitude!);
    }
    if (fallback == null) {
      try {
        fallback = await ref.read(originLatLngProvider.future);
      } catch (_) {
        fallback = null;
      }
    }
    if (!mounted) {
      return;
    }
    final result = await showMapPinPicker(
      context,
      initial: current,
      fallbackCenter: fallback,
    );
    if (result == null || !mounted) {
      return;
    }
    setState(() {
      _latitude = result.latitude;
      _longitude = result.longitude;
      _mapPlaceId = null;
      _coordinatesError = null;
    });
  }

  void _clearLocation() {
    setState(() {
      _latitude = null;
      _longitude = null;
      _mapPlaceId = null;
      _coordinatesError = null;
    });
  }

  bool _validate() {
    final title = _title.text.trim();
    final location = _locationName.text.trim();
    final startAt = _instant(_startDate, _startTime);
    final endAt = _instant(_endDate, _endTime);
    final capacityText = _capacity.text.trim();
    final capacity = capacityText.isEmpty ? null : int.tryParse(capacityText);
    final formUrl = _formUrl.text.trim();
    final hasLat = _latitude != null;
    final hasLng = _longitude != null;

    setState(() {
      _titleError = title.isEmpty ? S.titleRequired : null;
      _locationError = location.isEmpty ? S.locationRequired : null;
      _startError = startAt == null ? S.startRequired : null;
      _endError = endAt == null
          ? S.endRequired
          : (startAt != null && !endAt.isAfter(startAt)
                ? S.invalidEndTime
                : null);
      _capacityError =
          capacityText.isNotEmpty && (capacity == null || capacity <= 0)
          ? S.invalidCapacity
          : null;
      _formUrlError = _requiresForm && formUrl.isEmpty
          ? S.invalidFormUrl
          : null;
      _coordinatesError = hasLat == hasLng ? null : S.invalidCoordinates;
    });

    return _titleError == null &&
        _locationError == null &&
        _startError == null &&
        _endError == null &&
        _capacityError == null &&
        _formUrlError == null &&
        _coordinatesError == null;
  }

  Future<void> _save() async {
    if (_saving || !_validate()) {
      return;
    }
    final creatorId = _creatorId ?? ref.read(currentUserProvider)?.id;
    if (creatorId == null) {
      return;
    }

    final startAt = _instant(_startDate, _startTime)!;
    final endAt = _instant(_endDate, _endTime)!;
    final deadline = _deadlineDate == null
        ? null
        : _instant(_deadlineDate, _deadlineTime ?? const FTime(23, 59));
    final capacityText = _capacity.text.trim();
    final draft = EventDraft(
      creatorId: creatorId,
      hostAlias: _optional(_hostAlias),
      categoryId: _categoryId,
      campusId: _campusId,
      title: _title.text.trim(),
      description: _optional(_description),
      formUrl: _optional(_formUrl),
      requiresForm: _requiresForm,
      locationName: _locationName.text.trim(),
      locationDetail: _optional(_locationDetail),
      latitude: _latitude,
      longitude: _longitude,
      mapPlaceId: _mapPlaceId,
      startAt: startAt,
      endAt: endAt,
      registrationDeadline: deadline,
      capacity: capacityText.isEmpty ? null : int.parse(capacityText),
      status: widget.eventId == null && _persistedId == null
          ? null
          : (_cancelled ? 'cancelled' : 'published'),
      majorIds: _majorIds.toList()..sort(),
    );

    setState(() => _saving = true);
    try {
      final repository = ref.read(eventRepositoryProvider);
      final id = _persistedId;
      final String savedId;
      if (id == null) {
        savedId = await repository.create(draft);
        _persistedId = savedId;
        await repository.replaceMajors(savedId, draft.majorIds);
      } else {
        await repository.update(id, draft);
        await repository.replaceMajors(id, draft.majorIds);
        savedId = id;
      }
      if (!mounted) {
        return;
      }
      _persistedId = savedId;
      ref
        ..invalidate(eventDetailProvider(savedId))
        ..invalidate(eventGuestsProvider(savedId))
        ..invalidate(eventsFeedProvider)
        ..invalidate(joinedEventsProvider)
        ..invalidate(hostedEventsProvider);
      showToast(context, S.eventSaved);
      if (widget.eventId != null) {
        context.pop();
      } else {
        setState(() => _created = true);
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      final message = errorMessage(error);
      showToast(
        context,
        message == S.genericError ? S.eventSaveError : message,
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _goBack() async {
    if (_created && _persistedId != null) {
      context.go(AppRoutes.event(_persistedId!));
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(currentUserProvider)?.id;
    final staticData = ref.watch(staticDataProvider).value;
    Widget body;

    if (widget.eventId != null) {
      final detailState = ref.watch(eventDetailProvider(widget.eventId!));
      if (!_prefilled) {
        final detail = detailState.value;
        if (detail == null) {
          if (detailState.hasError) {
            return _scaffold(
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        errorMessage(detailState.error!),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FButton(
                        onPress: () => ref.invalidate(
                          eventDetailProvider(widget.eventId!),
                        ),
                        child: const Text(S.retry),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          return _scaffold(const Center(child: FCircularProgress()));
        }
        if (detail.event.creatorId != userId) {
          _prefilled = true;
          _unauthorized = true;
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            if (!mounted) {
              return;
            }
            showToast(context, S.notEventHost, error: true);
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.profile);
            }
          });
        } else {
          _prefill(detail.event, detail.majorIds);
        }
      }
      if (_unauthorized) {
        return _scaffold(Center(child: Text(S.notEventHost)));
      }
    }

    body = _buildForm(staticData);
    return _scaffold(body);
  }

  Widget _scaffold(Widget body) => FScaffold(
    header: FHeader.nested(
      title: Text(widget.eventId == null ? S.createEvent : S.editEvent),
      prefixes: [FHeaderAction.back(onPress: _goBack)],
    ),
    child: body,
  );

  Widget _buildForm(StaticData? staticData) {
    final majors = staticData?.majors ?? const <Major>[];
    final selectedMajors = {
      for (final major in majors)
        if (_majorIds.contains(major.id)) major,
    };
    final theme = context.theme;

    final posterPreview = _posterBytes != null
        ? Image.memory(_posterBytes!, fit: BoxFit.cover)
        : (_posterUrl != null
              ? CachedNetworkImage(
                  imageUrl: _posterUrl!,
                  fit: BoxFit.cover,
                  placeholder: (_, _) =>
                      const Center(child: FCircularProgress()),
                  errorWidget: (_, _, _) => Image.asset(
                    'assets/images/placeholder.png',
                    fit: BoxFit.cover,
                  ),
                )
              : Image.asset(
                  'assets/images/placeholder.png',
                  fit: BoxFit.cover,
                ));
    final hasPin = _latitude != null && _longitude != null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          S.poster,
          style: theme.typography.body.sm.copyWith(
            color: theme.colors.mutedForeground,
          ),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: theme.style.borderRadius.md,
          child: AspectRatio(aspectRatio: 16 / 9, child: posterPreview),
        ),
        const SizedBox(height: 12),
        FButton(
          variant: .outline,
          onPress: _persistedId == null || _uploadingPoster
              ? null
              : _pickPoster,
          child: _uploadingPoster
              ? const FCircularProgress()
              : const Text(S.uploadPoster),
        ),
        if (_persistedId == null) ...[
          const SizedBox(height: 8),
          Text(
            S.saveEventFirst,
            style: theme.typography.body.sm.copyWith(
              color: theme.colors.mutedForeground,
            ),
          ),
        ],
        const SizedBox(height: 24),
        FTextField(
          control: FTextFieldControl.managed(controller: _title),
          label: const Text(S.title),
          hint: S.titleHint,
          error: _titleError == null ? null : Text(_titleError!),
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: 16),
        FTextField(
          control: FTextFieldControl.managed(controller: _description),
          label: const Text(S.description),
          hint: S.descriptionHint,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: 16),
        FTextField(
          control: FTextFieldControl.managed(controller: _hostAlias),
          label: const Text(S.hostAlias),
          hint: S.hostAliasHint,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 16),
        FSelect<Category>(
          control: FSelectControl.lifted(
            value: staticData?.categoryById(_categoryId),
            onChange: (category) => setState(() => _categoryId = category?.id),
          ),
          items: {
            for (final category in staticData?.categories ?? const <Category>[])
              category.name: category,
          },
          label: const Text(S.category),
          hint: S.optional,
          clearable: true,
        ),
        const SizedBox(height: 16),
        FSelect<Campus>(
          control: FSelectControl.lifted(
            value: staticData?.campusById(_campusId),
            onChange: (campus) => setState(() => _campusId = campus?.id),
          ),
          items: {
            for (final campus in staticData?.campuses ?? const <Campus>[])
              campus.name: campus,
          },
          label: const Text(S.campus),
          hint: S.optional,
          clearable: true,
        ),
        const SizedBox(height: 16),
        FMultiSelect<Major>(
          control: FMultiValueControl.lifted(
            value: selectedMajors,
            onChange: (values) =>
                setState(() => _majorIds = {for (final v in values) v.id}),
          ),
          items: {for (final major in majors) major.name: major},
          label: const Text(S.targetMajors),
          hint: const Text(S.allMajors),
          clearable: true,
        ),
        const SizedBox(height: 16),
        FTextField(
          control: FTextFieldControl.managed(controller: _locationName),
          label: const Text(S.locationName),
          hint: S.locationNameHint,
          error: _locationError == null ? null : Text(_locationError!),
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 16),
        FTextField(
          control: FTextFieldControl.managed(controller: _locationDetail),
          label: const Text(S.locationDetail),
          hint: S.locationDetailHint,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 12),
        if (hasPin) ...[
          Text(
            '${_latitude!.toStringAsFixed(6)}, ${_longitude!.toStringAsFixed(6)}',
            style: theme.typography.body.sm.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FButton(
              variant: .outline,
              size: .sm,
              mainAxisSize: MainAxisSize.min,
              onPress: _pickLocation,
              child: const Text(S.pickLocation),
            ),
            if (hasPin)
              FButton(
                variant: .outline,
                size: .sm,
                mainAxisSize: MainAxisSize.min,
                onPress: _clearLocation,
                child: const Text(S.removeLocation),
              ),
          ],
        ),
        if (_coordinatesError != null) ...[
          const SizedBox(height: 8),
          Text(
            _coordinatesError!,
            style: theme.typography.body.sm.copyWith(color: theme.colors.error),
          ),
        ],
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: FDateField.calendar(
                selectionControl: FDateSelectionControl.liftedSingle(
                  value: _startDate,
                  onChange: (value) => setState(() => _startDate = value),
                ),
                label: const Text(S.startDate),
                clearable: true,
                forceErrorText: _startError,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: FTimeField.picker(
                control: FTimeFieldControl.lifted(
                  time: _startTime,
                  onChange: (value) => setState(() => _startTime = value),
                ),
                label: const Text(S.startTime),
                clearable: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: FDateField.calendar(
                selectionControl: FDateSelectionControl.liftedSingle(
                  value: _endDate,
                  onChange: (value) => setState(() => _endDate = value),
                ),
                label: const Text(S.endDate),
                clearable: true,
                forceErrorText: _endError,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: FTimeField.picker(
                control: FTimeFieldControl.lifted(
                  time: _endTime,
                  onChange: (value) => setState(() => _endTime = value),
                ),
                label: const Text(S.endTime),
                clearable: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: FDateField.calendar(
                selectionControl: FDateSelectionControl.liftedSingle(
                  value: _deadlineDate,
                  onChange: (value) => setState(() {
                    _deadlineDate = value;
                    if (value == null) {
                      _deadlineTime = null;
                    }
                  }),
                ),
                label: const Text(S.registrationDeadline),
                clearable: true,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: FTimeField.picker(
                control: FTimeFieldControl.lifted(
                  time: _deadlineTime,
                  onChange: (value) => setState(() => _deadlineTime = value),
                ),
                label: const Text(S.time),
                clearable: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FTextField(
          control: FTextFieldControl.managed(controller: _capacity),
          label: const Text(S.capacity),
          hint: S.capacityHint,
          error: _capacityError == null ? null : Text(_capacityError!),
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 16),
        FTextField(
          control: FTextFieldControl.managed(controller: _formUrl),
          label: const Text(S.formUrl),
          hint: S.formUrlHint,
          error: _formUrlError == null ? null : Text(_formUrlError!),
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.done,
        ),
        const SizedBox(height: 8),
        FSwitch(
          value: _requiresForm,
          onChange: (value) => setState(() => _requiresForm = value),
          label: const Text(S.requiresForm),
        ),
        if (widget.eventId != null) ...[
          const SizedBox(height: 8),
          FSwitch(
            value: _cancelled,
            onChange: (value) => setState(() => _cancelled = value),
            label: const Text(S.cancelEvent),
          ),
        ],
        const SizedBox(height: 24),
        FButton(
          onPress: _saving ? null : _save,
          child: _saving ? const FCircularProgress() : const Text(S.saveEvent),
        ),
        if (_created) ...[
          const SizedBox(height: 12),
          FButton(
            variant: .outline,
            onPress: () {
              final id = _persistedId;
              if (id != null) {
                context.go(AppRoutes.event(id));
              }
            },
            child: const Text(S.done),
          ),
        ],
      ],
    );
  }
}

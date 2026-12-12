import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tikum/core/strings.dart';
import 'package:tikum/core/utils/errors.dart';
import 'package:tikum/core/widgets/toast.dart';
import 'package:tikum/features/profile/domain/profile.dart';
import 'package:tikum/features/profile/providers/profile_providers.dart';
import 'package:tikum/features/static_data/domain/campus.dart';
import 'package:tikum/features/static_data/domain/major.dart';
import 'package:tikum/features/static_data/domain/static_data.dart';
import 'package:tikum/features/static_data/providers/static_data_providers.dart';

class ProfileFormScreen extends ConsumerStatefulWidget {
  const ProfileFormScreen({required this.isOnboarding, super.key});

  final bool isOnboarding;

  @override
  ConsumerState<ProfileFormScreen> createState() => _ProfileFormScreenState();
}

class _ProfileFormScreenState extends ConsumerState<ProfileFormScreen> {
  final _fullName = TextEditingController();
  final _studentNumber = TextEditingController();
  final _faculty = TextEditingController();
  final _picker = ImagePicker();

  int? _campusId;
  int? _majorId;
  bool _prefilled = false;
  bool _saving = false;
  bool _savingAvatar = false;
  String? _fullNameError;
  String? _campusError;
  String? _studentNumberError;

  @override
  void dispose() {
    _fullName.dispose();
    _studentNumber.dispose();
    _faculty.dispose();
    super.dispose();
  }

  void _prefill(Profile profile) {
    _prefilled = true;
    _fullName.text = profile.fullName ?? '';
    _studentNumber.text = profile.studentNumber ?? '';
    _faculty.text = profile.faculty ?? '';
    _campusId = profile.campusId;
    _majorId = profile.majorId;
  }

  Future<void> _save() async {
    final name = _fullName.text.trim();
    final campusId = _campusId;
    setState(() {
      _fullNameError = name.isEmpty ? S.fullNameRequired : null;
      _campusError = campusId == null ? S.campusRequired : null;
      _studentNumberError = null;
    });
    if (name.isEmpty || campusId == null) {
      return;
    }

    final studentNumber = _studentNumber.text.trim();
    setState(() => _saving = true);
    try {
      await ref
          .read(myProfileProvider.notifier)
          .save(
            ProfilePatch(
              fullName: name,
              studentNumber: studentNumber.isEmpty ? null : studentNumber,
              majorId: _majorId,
              faculty: _faculty.text.trim(),
              campusId: campusId,
            ),
          );
      if (!mounted) {
        return;
      }
      showToast(context, S.profileSaved);
      if (!widget.isOnboarding) {
        context.pop();
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      final message = errorMessage(error);
      if (message == S.studentNumberTaken) {
        setState(() => _studentNumberError = message);
      } else {
        showToast(context, message, error: true);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _saveAvatar() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        imageQuality: 85,
      );
      if (file == null) {
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) {
        return;
      }
      setState(() => _savingAvatar = true);
      await ref.read(myProfileProvider.notifier).uploadAvatar(bytes);
      if (!mounted) {
        return;
      }
      showToast(context, S.photoSaved);
    } catch (error) {
      if (mounted) {
        showToast(context, errorMessage(error), error: true);
      }
    } finally {
      if (mounted) {
        setState(() => _savingAvatar = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(myProfileProvider);
    final profile = profileState.value;
    if (!_prefilled && profile != null) {
      _prefill(profile);
    }
    final staticData = ref.watch(staticDataProvider).value;

    return FScaffold(
      header: widget.isOnboarding
          ? FHeader(title: Text(S.completeProfile))
          : FHeader.nested(
              title: Text(S.editProfile),
              prefixes: [FHeaderAction.back(onPress: () => context.pop())],
            ),
      child: _buildBody(profileState, profile, staticData),
    );
  }

  Widget _buildBody(
    AsyncValue<Profile?> profileState,
    Profile? profile,
    StaticData? staticData,
  ) {
    if (profileState.hasError && profile == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                errorMessage(profileState.error!),
                textAlign: TextAlign.center,
                style: context.theme.typography.body.sm,
              ),
              const SizedBox(height: 16),
              FButton(
                onPress: () => ref.read(myProfileProvider.notifier).refresh(),
                child: Text(S.retry),
              ),
            ],
          ),
        ),
      );
    }

    if (!_prefilled) {
      return const Center(child: FCircularProgress());
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: Column(
            children: [
              ClipOval(
                child: SizedBox.square(
                  dimension: 96,
                  child: ColoredBox(
                    color: context.theme.colors.muted,
                    child: _avatar(profile?.avatarUrl),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              FButton(
                variant: FButtonVariant.outline,
                mainAxisSize: MainAxisSize.min,
                onPress: _savingAvatar || _saving ? null : _saveAvatar,
                child: _savingAvatar
                    ? const FCircularProgress()
                    : Text(S.savePhoto),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        FTextField(
          control: FTextFieldControl.managed(controller: _fullName),
          label: Text(S.fullName),
          hint: S.fullNameHint,
          error: _fullNameError == null ? null : Text(_fullNameError!),
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.words,
        ),
        const SizedBox(height: 16),
        FTextField(
          control: FTextFieldControl.managed(controller: _studentNumber),
          label: Text(S.studentNumber),
          hint: S.studentNumberHint,
          error: _studentNumberError == null
              ? null
              : Text(_studentNumberError!),
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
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
          label: Text(S.campus),
          hint: S.chooseCampus,
          forceErrorText: _campusError,
        ),
        const SizedBox(height: 16),
        FSelect<Major>(
          control: FSelectControl.lifted(
            value: staticData?.majorById(_majorId),
            onChange: (major) => setState(() => _majorId = major?.id),
          ),
          items: {
            for (final major in staticData?.majors ?? const <Major>[])
              major.name: major,
          },
          label: Text(S.major),
          hint: S.chooseMajor,
          clearable: true,
        ),
        const SizedBox(height: 16),
        FTextField(
          control: FTextFieldControl.managed(controller: _faculty),
          label: Text(S.faculty),
          hint: S.facultyHint,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
        ),
        const SizedBox(height: 24),
        FButton(
          onPress: _saving ? null : _save,
          child: _saving ? const FCircularProgress() : Text(S.save),
        ),
      ],
    );
  }

  Widget _avatar(String? url) {
    if (url == null) {
      return _avatarFallback();
    }
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      placeholder: (context, url) => const Center(child: FCircularProgress()),
      errorWidget: (context, url, error) => _avatarFallback(),
    );
  }

  Widget _avatarFallback() => IconTheme(
    data: IconThemeData(size: 40, color: context.theme.colors.mutedForeground),
    child: context.theme.icons.userRound(context),
  );
}

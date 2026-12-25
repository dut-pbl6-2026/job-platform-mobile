import 'dart:async';
import '../../../../core/session/auth_session.dart';
import '../../domain/models/profile_model.dart';
import '../../domain/models/profile_sections.dart';
import '../../domain/repositories/profile_repository.dart';

/// In-memory mock implementation of [IProfileRepository]
/// Seeded with rich Vietnamese candidate profile data (PROFILE-01, MOB-01-05)
class MockProfileRepository implements IProfileRepository {
  // Singleton instance to share profile changes across screens in current session
  static final MockProfileRepository _instance =
      MockProfileRepository._internal();
  factory MockProfileRepository() => _instance;
  MockProfileRepository._internal() {
    _initSeedProfile();
  }

  late ProfileModel _profile;

  void _initSeedProfile() {
    final currentUser = AuthSession.instance.currentUser;
    final now = DateTime.now();

    _profile = ProfileModel(
      id: 'prof-001',
      userId: currentUser?.id ?? 'user-001',
      fullName: currentUser?.name.isNotEmpty == true
          ? currentUser!.name
          : 'Nguyễn Văn An',
      phone: '0905 123 456',
      address: 'Hải Châu, Đà Nẵng, Việt Nam',
      headline: 'Senior Flutter & Cross-Platform Mobile Engineer',
      summary:
          'Kỹ sư phần mềm với hơn 4 năm kinh nghiệm chuyên sâu phát triển ứng dụng di động cho cả iOS và Android bằng Flutter & Dart. Đam mê thiết kế Clean Architecture, tối ưu hóa 60fps UI rendering và quản lý trạng thái hiệu năng cao (Riverpod / BLoC).',
      dateOfBirth: DateTime(1998, 5, 15),
      avatarUrl: null,
      skills: [
        const SkillModel(
          id: 'sk-1',
          name: 'Flutter & Dart',
          proficiency: 5,
          yearsOfExperience: 4,
        ),
        const SkillModel(
          id: 'sk-2',
          name: 'Clean Architecture & Riverpod',
          proficiency: 5,
          yearsOfExperience: 3,
        ),
        const SkillModel(
          id: 'sk-3',
          name: 'RESTful APIs & YARP Gateway',
          proficiency: 4,
          yearsOfExperience: 4,
        ),
        const SkillModel(
          id: 'sk-4',
          name: 'Git, CI/CD & Fastlane',
          proficiency: 4,
          yearsOfExperience: 3,
        ),
        const SkillModel(
          id: 'sk-5',
          name: 'Unit & Widget Testing',
          proficiency: 4,
          yearsOfExperience: 3,
        ),
      ],
      experiences: [
        WorkExperienceModel(
          id: 'exp-1',
          company: 'FPT Software',
          title: 'Senior Flutter Developer',
          startDate: DateTime(2022, 1, 1),
          endDate: null,
          isCurrent: true,
          description:
              'Phụ trách kiến trúc ứng dụng di động cho khách hàng quốc tế. Tối ưu hóa hiệu năng, giảm thiểu crash rate xuống dưới 0.1% và hướng dẫn các thành viên junior trong team.',
        ),
        WorkExperienceModel(
          id: 'exp-2',
          company: 'VNG Corporation',
          title: 'Mobile Engineer',
          startDate: DateTime(2020, 6, 1),
          endDate: DateTime(2021, 12, 31),
          isCurrent: false,
          description:
              'Tham gia phát triển tính năng ví điện tử và thanh toán QR. Tích hợp native SDKs trên cả iOS và Android.',
        ),
      ],
      educations: [
        EducationModel(
          id: 'edu-1',
          institution: 'Đại học Bách Khoa - Đại học Đà Nẵng',
          degree: 'Kỹ sư',
          field: 'Công nghệ Thông tin',
          startDate: DateTime(2016, 9, 1),
          endDate: DateTime(2020, 6, 30),
          grade: 'Tốt nghiệp loại Giỏi (GPA 3.4/4.0)',
        ),
      ],
      createdAt: now.subtract(const Duration(days: 30)),
      updatedAt: now,
    );
  }

  @override
  Future<ProfileModel> getMyProfile() async {
    await Future.delayed(const Duration(milliseconds: 250));
    return _profile;
  }

  @override
  Future<ProfileModel> getOrCreateProfile() => getMyProfile();

  @override
  Future<ProfileModel> createProfile() {
    _initSeedProfile();
    return getMyProfile();
  }

  @override
  Future<ProfileModel> updateProfile(ProfileModel updated) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _profile = updated.copyWith(updatedAt: DateTime.now());
    return _profile;
  }

  @override
  Future<SkillModel> addSkill(SkillModel skill) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final newSkill = skill.id.isEmpty
        ? skill.copyWith(id: 'sk-${DateTime.now().millisecondsSinceEpoch}')
        : skill;

    final updatedSkills = List<SkillModel>.from(_profile.skills)..add(newSkill);
    _profile = _profile.copyWith(
      skills: updatedSkills,
      updatedAt: DateTime.now(),
    );
    return newSkill;
  }

  @override
  Future<void> deleteSkill(String skillId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final updatedSkills = _profile.skills
        .where((s) => s.id != skillId)
        .toList();
    _profile = _profile.copyWith(
      skills: updatedSkills,
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<WorkExperienceModel> addExperience(
    WorkExperienceModel experience,
  ) async {
    await Future.delayed(const Duration(milliseconds: 250));
    final newExp = experience.id.isEmpty
        ? experience.copyWith(
            id: 'exp-${DateTime.now().millisecondsSinceEpoch}',
          )
        : experience;

    final updatedExperiences = List<WorkExperienceModel>.from(
      _profile.experiences,
    )..insert(0, newExp);
    _profile = _profile.copyWith(
      experiences: updatedExperiences,
      updatedAt: DateTime.now(),
    );
    return newExp;
  }

  @override
  Future<WorkExperienceModel> updateExperience(
    WorkExperienceModel experience,
  ) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final updatedExperiences = _profile.experiences
        .map((e) => e.id == experience.id ? experience : e)
        .toList();
    _profile = _profile.copyWith(
      experiences: updatedExperiences,
      updatedAt: DateTime.now(),
    );
    return experience;
  }

  @override
  Future<void> deleteExperience(String experienceId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final updatedExperiences = _profile.experiences
        .where((e) => e.id != experienceId)
        .toList();
    _profile = _profile.copyWith(
      experiences: updatedExperiences,
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<EducationModel> addEducation(EducationModel education) async {
    await Future.delayed(const Duration(milliseconds: 250));
    final newEdu = education.id.isEmpty
        ? education.copyWith(id: 'edu-${DateTime.now().millisecondsSinceEpoch}')
        : education;

    final updatedEducations = List<EducationModel>.from(_profile.educations)
      ..insert(0, newEdu);
    _profile = _profile.copyWith(
      educations: updatedEducations,
      updatedAt: DateTime.now(),
    );
    return newEdu;
  }

  @override
  Future<EducationModel> updateEducation(EducationModel education) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final updatedEducations = _profile.educations
        .map((e) => e.id == education.id ? education : e)
        .toList();
    _profile = _profile.copyWith(
      educations: updatedEducations,
      updatedAt: DateTime.now(),
    );
    return education;
  }

  @override
  Future<void> deleteEducation(String educationId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final updatedEducations = _profile.educations
        .where((e) => e.id != educationId)
        .toList();
    _profile = _profile.copyWith(
      educations: updatedEducations,
      updatedAt: DateTime.now(),
    );
  }

  /// Helper for unit tests to reset data
  void reset() {
    _initSeedProfile();
  }

  int _nextItemId = 0;

  @override
  Future<void> createItem(String path, Map<String, Object?> body) async =>
      _editItems(
        path,
        (items) => [
          ...items,
          ProfileEntry(
            id: 'item-${++_nextItemId}',
            sortOrder: items.length,
            values: body,
          ),
        ],
      );

  @override
  Future<void> updateItem(
    String path,
    String id,
    Map<String, Object?> body,
  ) async => _editItems(
    path,
    (items) => [
      for (final item in items)
        item.id == id
            ? ProfileEntry(
                id: id,
                sortOrder: item.sortOrder,
                values: body,
                entries: item.entries,
              )
            : item,
    ],
  );

  @override
  Future<void> deleteItem(String path, String id) async => _editItems(
    path,
    (items) => items.where((item) => item.id != id).toList(),
  );

  @override
  Future<void> reorderItems(String path, List<String> ids) async => _editItems(
    path,
    (items) => [
      for (final (index, id) in ids.indexed)
        for (final item in items.where((item) => item.id == id))
          ProfileEntry(
            id: item.id,
            sortOrder: index,
            values: item.values,
            entries: item.entries,
          ),
    ],
  );

  /// Applies [edit] to the list behind a section path.
  void _editItems(
    String path,
    List<ProfileEntry> Function(List<ProfileEntry> items) edit,
  ) {
    final parts = path.split('/');
    final key = parts.first == customSectionsPath
        ? customSectionsKey
        : parts.first;
    var items = _profile.section(key);
    if (parts.length == 3) {
      items = [
        for (final section in items)
          section.id == parts[1]
              ? ProfileEntry(
                  id: section.id,
                  sortOrder: section.sortOrder,
                  values: section.values,
                  entries: edit(section.entries),
                )
              : section,
      ];
    } else {
      items = edit(items);
    }
    _profile = _profile.copyWith(sections: {..._profile.sections, key: items});
  }
}

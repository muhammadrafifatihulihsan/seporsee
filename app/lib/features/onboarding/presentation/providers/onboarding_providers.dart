import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/onboarding_preferences.dart';

/// Mengelola draf pilihan fokus gizi dan alergi makanan selama alur onboarding.
final class OnboardingDraftNotifier extends Notifier<OnboardingDraft> {
  @override
  OnboardingDraft build() => const OnboardingDraft();

  /// Menambah atau membatalkan pilihan [option] pada langkah 1 fokus onboarding.
  void toggleFocus(OnboardingFocusOption option) {
    final nextFocuses = Set<OnboardingFocusOption>.from(state.selectedFocuses);
    if (!nextFocuses.add(option)) {
      nextFocuses.remove(option);
    }
    state = state.copyWith(selectedFocuses: Set<OnboardingFocusOption>.unmodifiable(nextFocuses));
  }

  /// Menandai bahwa pengguna memilih opsi eksplisit **Tidak ada** alergi.
  void selectNoAllergies() {
    state = state.copyWith(
      allergyStatus: OnboardingAllergyStatus.noneReported,
      selectedPresetAllergies: const <String>[],
      customAllergies: const <String>[],
    );
  }

  /// Memilih atau membatalkan alergen bawaan [allergen] serta memperbarui status alergi.
  void togglePresetAllergy(String allergen) {
    final nextPresets = List<String>.from(state.selectedPresetAllergies);
    if (nextPresets.contains(allergen)) {
      nextPresets.remove(allergen);
    } else {
      nextPresets.add(allergen);
    }

    final hasAny = nextPresets.isNotEmpty || state.customAllergies.isNotEmpty;
    state = state.copyWith(
      selectedPresetAllergies: List<String>.unmodifiable(nextPresets),
      allergyStatus: hasAny
          ? OnboardingAllergyStatus.hasAllergies
          : OnboardingAllergyStatus.unanswered,
    );
  }

  /// Memvalidasi [rawInput] dan menambahkannya ke daftar alergi kustom bila valid.
  CustomAllergyInputError? addCustomAllergy(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      return CustomAllergyInputError.empty;
    }
    if (trimmed.runes.length > OnboardingPresetAllergens.maxCustomAllergenLength) {
      return CustomAllergyInputError.tooLong;
    }

    final normalized = trimmed.toLowerCase();
    final alreadyExists =
        state.selectedPresetAllergies.any((item) => item.toLowerCase() == normalized) ||
        state.customAllergies.any((item) => item.toLowerCase() == normalized);
    if (alreadyExists) {
      return CustomAllergyInputError.duplicate;
    }

    final matchingPreset = OnboardingPresetAllergens.presets.where(
      (preset) => preset.toLowerCase() == normalized,
    );
    if (matchingPreset.isNotEmpty) {
      final presetName = matchingPreset.first;
      final nextPresets = List<String>.from(state.selectedPresetAllergies)..add(presetName);
      state = state.copyWith(
        selectedPresetAllergies: List<String>.unmodifiable(nextPresets),
        allergyStatus: OnboardingAllergyStatus.hasAllergies,
      );
      return null;
    }

    final nextCustom = List<String>.from(state.customAllergies)..add(trimmed);
    state = state.copyWith(
      customAllergies: List<String>.unmodifiable(nextCustom),
      allergyStatus: OnboardingAllergyStatus.hasAllergies,
    );
    return null;
  }

  /// Menghapus alergen kustom [allergen] dan menyelaraskan status alergi bila daftar kosong.
  void removeCustomAllergy(String allergen) {
    final nextCustom = List<String>.from(state.customAllergies)..remove(allergen);
    final hasAny = state.selectedPresetAllergies.isNotEmpty || nextCustom.isNotEmpty;
    state = state.copyWith(
      customAllergies: List<String>.unmodifiable(nextCustom),
      allergyStatus: hasAny
          ? OnboardingAllergyStatus.hasAllergies
          : OnboardingAllergyStatus.unanswered,
    );
  }

  /// Mengatur ulang draf onboarding ke keadaan awal yang belum terisi.
  void reset() {
    state = const OnboardingDraft();
  }
}

/// Provider utama untuk draf preferensi selama onboarding `07`–`09`.
final NotifierProvider<OnboardingDraftNotifier, OnboardingDraft> onboardingDraftProvider =
    NotifierProvider<OnboardingDraftNotifier, OnboardingDraft>(
      OnboardingDraftNotifier.new,
    );

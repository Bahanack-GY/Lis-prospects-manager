import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import '../models/prospect_model.dart';
import '../services/database_helper.dart';
import '../services/json_service.dart';

// State for filters
class FilterState {
  final String searchQuery;
  final String? country;
  final String? profession;

  FilterState({this.searchQuery = '', this.country, this.profession});

  FilterState copyWith({
    String? searchQuery,
    String? country,
    String? profession,
  }) {
    return FilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      country: country ?? this.country,
      profession: profession ?? this.profession,
    );
  }
}

// Filter Provider
final filterProvider = StateProvider<FilterState>((ref) => FilterState());

// Filter Options Providers
final countriesProvider = FutureProvider<List<String>>((ref) async {
  // Invalidate this provider when database updates if needed,
  // currently just fetches once or on refresh
  return await DatabaseHelper().getUniqueCountries();
});

final professionsProvider = FutureProvider<List<String>>((ref) async {
  return await DatabaseHelper().getUniqueProfessions();
});

// Total Filtered Prospects Provider
final totalFilteredProspectsProvider = FutureProvider<int>((ref) async {
  final filters = ref.watch(filterProvider);
  // Reload when prospects list changes (e.g. after upload)
  ref.watch(prospectsProvider);
  return await DatabaseHelper().getProspectsCount(
    query: filters.searchQuery,
    country: filters.country,
    profession: filters.profession,
  );
});

// Prospects List Notifier for Pagination
class ProspectsNotifier extends StateNotifier<AsyncValue<List<Prospect>>> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final Ref ref;

  int _page = 0;
  final int _limit = 50;
  bool _hasMore = true;
  bool _isLoadingMore = false;

  ProspectsNotifier(this.ref) : super(const AsyncValue.loading()) {
    loadInitial();
  }

  Future<void> loadInitial() async {
    state = const AsyncValue.loading();
    _page = 0;
    _hasMore = true;
    _isLoadingMore = false;
    int retryDelay = 2; // Start with 2 seconds

    while (true) {
      try {
        final filters = ref.read(filterProvider);
        final newProspects = await _dbHelper.getProspects(
          query: filters.searchQuery,
          country: filters.country,
          profession: filters.profession,
          limit: _limit,
          offset: 0,
        );

        if (newProspects.length < _limit) {
          _hasMore = false;
        }

        state = AsyncValue.data(newProspects);
        return; // Success, exit loop
      } catch (e) {
        // debugPrint("Error loading prospects: $e");
        // Keep state as loading to show loader
        state = const AsyncValue.loading();

        // Wait before retrying
        await Future.delayed(Duration(seconds: retryDelay));

        // Exponential backoff with max cap of 30s
        retryDelay = retryDelay * 2;
        if (retryDelay > 30) {
          retryDelay = 30;
        }
      }
    }
  }

  Future<void> loadMore() async {
    if (!_hasMore || _isLoadingMore || state.isLoading) return;

    _isLoadingMore = true;
    _page++;

    try {
      final filters = ref.read(filterProvider);
      final currentProspects = state.value ?? [];

      final newProspects = await _dbHelper.getProspects(
        query: filters.searchQuery,
        country: filters.country,
        profession: filters.profession,
        limit: _limit,
        offset: _page * _limit,
      );

      if (newProspects.length < _limit) {
        _hasMore = false;
      }

      state = AsyncValue.data([...currentProspects, ...newProspects]);
    } catch (e, stack) {
      // If error loading more, we keep the old data but maybe show a snackbar (handled in UI via listener potentially)
      // For now, we revert state to error but keeping data is tricker with AsyncValue.
      // Simpler: Just set error, UI handles it.
      state = AsyncValue.error(e, stack);
    } finally {
      _isLoadingMore = false;
    }
  }

  void updateLocalStatus(String phoneNumber, String newStatus) {
    state.whenData((prospects) {
      final updatedProspects = prospects.map((p) {
        if (p.phoneNumber == phoneNumber) {
          return p.copyWith(status: newStatus);
        }
        return p;
      }).toList();
      state = AsyncValue.data(updatedProspects);
    });
  }
}

final prospectsProvider =
    StateNotifierProvider<ProspectsNotifier, AsyncValue<List<Prospect>>>((ref) {
      // Watch filter changes to reload
      ref.watch(filterProvider);
      return ProspectsNotifier(ref);
    });

// Dashboard Stats Provider
final dashboardStatsProvider = FutureProvider<Map<String, int>>((ref) async {
  // Watch prospects so stats update when data changes
  ref.watch(prospectsProvider);
  return await DatabaseHelper().getStats();
});

// Loading State Provider
final isLoadingProvider = StateProvider<bool>((ref) => false);

// Error State Provider
final errorMessageProvider = StateProvider<String?>((ref) => null);

// Controller for Actions
class ProspectController {
  final WidgetRef ref;

  ProspectController(this.ref);

  Future<void> pickAndUploadFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result != null) {
        ref.read(isLoadingProvider.notifier).state = true;
        final filePath = result.files.single.path!;

        // 1. Parse JSON
        final prospects = await JsonService.parseJsonFile(filePath);

        // 2. Clear old DB (optional, assuming new file replaces old)
        // await DatabaseHelper().clearAll();

        // 3. Insert to DB
        await DatabaseHelper().insertProspects(prospects);

        // 4. Refresh Providers
        // For StateNotifier, invalidating recreates it, which calls loadInitial()
        ref.invalidate(prospectsProvider);
        ref.invalidate(countriesProvider);
        ref.invalidate(professionsProvider);
        ref.invalidate(totalFilteredProspectsProvider);
      }
    } catch (e) {
      // debugPrint("Error uploading file: $e");
      // debugPrintStack(stackTrace: stack);
      ref.read(errorMessageProvider.notifier).state = "Error: $e";
    } finally {
      ref.read(isLoadingProvider.notifier).state = false;
    }
  }

  Future<void> updateStatus(String phoneNumber, String newStatus) async {
    await DatabaseHelper().updateStatus(phoneNumber, newStatus);
    // Update local state to avoid scrolling handling issues with full refresh
    ref
        .read(prospectsProvider.notifier)
        .updateLocalStatus(phoneNumber, newStatus);
  }
}

final prospectControllerProvider = Provider(
  (ref) => ProspectController as dynamic,
);

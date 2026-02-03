import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/prospect_model.dart';
import '../providers/prospect_provider.dart';
import '../widgets/loading_overlay.dart';
import '../utils/country_codes.dart';

class TrackingScreen extends ConsumerStatefulWidget {
  const TrackingScreen({super.key});

  @override
  ConsumerState<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends ConsumerState<TrackingScreen> {
  late TextEditingController _searchController;
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(prospectsProvider.notifier).loadMore();
    }
  }

  void _resetFilters() {
    _searchController.clear();
    ref.read(filterProvider.notifier).state = FilterState();
    ref.invalidate(prospectsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(isLoadingProvider);
    final prospectsAsync = ref.watch(prospectsProvider);
    final countriesAsync = ref.watch(countriesProvider);
    final professionsAsync = ref.watch(professionsProvider);
    final filterState = ref.watch(filterProvider);
    final controller = ProspectController(
      ref,
    ); // Using our simple controller wrapper
    final totalCountAsync = ref.watch(totalFilteredProspectsProvider);

    return LoadingOverlay(
      isLoading: isLoading || prospectsAsync.isLoading,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Prospect Manager"),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: ElevatedButton.icon(
                onPressed: () => controller.pickAndUploadFile(),
                icon: const Icon(Icons.upload_file, size: 20),
                label: const Text("Upload JSON"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF000080),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Filters Row
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Wrap(
                  spacing: 20,
                  runSpacing: 20,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    // Search Bar
                    SizedBox(
                      width: 250,
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: "Search Name...",
                          prefixIcon: const Icon(
                            Icons.search,
                            color: Color(0xFF000080),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(
                              color: Color(0xFF000080),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(
                              color: Color(0xFF000080),
                              width: 2,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 0,
                          ),
                        ),
                        onChanged: (value) {
                          ref
                              .read(filterProvider.notifier)
                              .update(
                                (state) => state.copyWith(searchQuery: value),
                              );
                          ref.invalidate(prospectsProvider);
                        },
                      ),
                    ),
                    // Country Dropdown
                    SizedBox(
                      width: 200,
                      child: countriesAsync.when(
                        data: (countries) => DropdownButtonFormField<String>(
                          key: ValueKey(filterState.country),
                          initialValue: filterState.country,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: "Country",
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 10,
                            ),
                            border: OutlineInputBorder(),
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text("All Countries"),
                            ),
                            ...countries.map(
                              (c) => DropdownMenuItem(
                                value: c,
                                child: Text(
                                  CountryCodes.getCountryName(c),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (value) {
                            ref
                                .read(filterProvider.notifier)
                                .update(
                                  (state) => state.copyWith(country: value),
                                );
                            ref.invalidate(prospectsProvider);
                          },
                        ),
                        loading: () => const LinearProgressIndicator(),
                        error: (err, stack) =>
                            const Text("Error loading countries"),
                      ),
                    ),
                    // Profession Dropdown
                    SizedBox(
                      width: 200,
                      child: professionsAsync.when(
                        data: (professions) => DropdownButtonFormField<String>(
                          key: ValueKey(filterState.profession),
                          initialValue: filterState.profession,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: "Profession",
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 10,
                            ),
                            border: OutlineInputBorder(),
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text("All Professions"),
                            ),
                            ...professions.map(
                              (p) => DropdownMenuItem(
                                value: p,
                                child: Text(p, overflow: TextOverflow.ellipsis),
                              ),
                            ),
                          ],
                          onChanged: (value) {
                            ref
                                .read(filterProvider.notifier)
                                .update(
                                  (state) => state.copyWith(profession: value),
                                );
                            ref.invalidate(prospectsProvider);
                          },
                        ),
                        loading: () => const LinearProgressIndicator(),
                        error: (err, stack) =>
                            const Text("Error loading professions"),
                      ),
                    ),
                    // Reset Button
                    if (filterState.searchQuery.isNotEmpty ||
                        filterState.country != null ||
                        filterState.profession != null)
                      TextButton.icon(
                        onPressed: _resetFilters,
                        icon: const Icon(Icons.refresh, color: Colors.red),
                        label: const Text(
                          "Reset Filters",
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Prospect Count
              totalCountAsync.when(
                data: (count) => Padding(
                  padding: const EdgeInsets.only(left: 5, bottom: 5),
                  child: Text(
                    "Found $count prospect${count != 1 ? 's' : ''}",
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                    ),
                  ),
                ),
                loading: () => const SizedBox(height: 20),
                error: (_, _) => const SizedBox.shrink(),
              ),

              const SizedBox(height: 5),

              // Data Table
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: prospectsAsync.when(
                    data: (prospects) {
                      if (prospects.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.dataset_outlined,
                                size: 60,
                                color: Colors.grey,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                "No prospects found.",
                                style: GoogleFonts.poppins(color: Colors.grey),
                              ),
                            ],
                          ),
                        );
                      }
                      return Column(
                        children: [
                          Expanded(
                            child: DataTable2(
                              scrollController: _scrollController,
                              columnSpacing: 12,
                              horizontalMargin: 12,
                              minWidth:
                                  1000, // Ensure horizontal scrolling on small screens
                              headingRowColor: WidgetStateProperty.all(
                                const Color(0xFFE0E0E0),
                              ),
                              headingTextStyle: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF000080),
                              ),
                              columns: const [
                                DataColumn2(
                                  label: Text('Name'),
                                  size: ColumnSize.L,
                                ),
                                DataColumn2(
                                  label: Text('Profession'),
                                  size: ColumnSize.M,
                                ),
                                DataColumn2(
                                  label: Text('Phone'),
                                  size: ColumnSize.M,
                                ),
                                DataColumn2(
                                  label: Text('Interests'),
                                  size: ColumnSize.L,
                                ),
                                DataColumn2(
                                  label: Text('City'),
                                  size: ColumnSize.S,
                                ),
                                DataColumn2(
                                  label: Text('Country'),
                                  size: ColumnSize.S,
                                ),
                                DataColumn2(
                                  label: Text('Status'),
                                  size: ColumnSize.M,
                                ), // Action column
                              ],
                              rows: prospects.map((prospect) {
                                return DataRow(
                                  cells: [
                                    DataCell(Text(prospect.name)),
                                    DataCell(Text(prospect.profession)),
                                    DataCell(
                                      SelectableText(prospect.phoneNumber),
                                    ),
                                    DataCell(
                                      Text(
                                        prospect.interests,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    DataCell(Text(prospect.city)),
                                    DataCell(
                                      Text(
                                        CountryCodes.getCountryName(
                                          prospect.country,
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      _buildStatusCell(
                                        ref,
                                        controller,
                                        prospect,
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                          if (ref.watch(prospectsProvider).isLoading &&
                              prospects.isNotEmpty)
                            const Padding(
                              padding: EdgeInsets.all(8.0),
                              child: CircularProgressIndicator(),
                            ),
                        ],
                      );
                    },
                    loading: () => const SizedBox.shrink(),
                    error: (err, stack) => Center(child: Text("Error: $err")),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusCell(
    WidgetRef ref,
    ProspectController controller,
    Prospect prospect,
  ) {
    // Defines colors for statuses
    Color statusColor;
    switch (prospect.status) {
      case 'called':
        statusColor = Colors.orange;
        break;
      case 'converted':
        statusColor = Colors.green;
        break;
      case 'rejected':
        statusColor = Colors.red;
        break;
      default:
        statusColor = Colors.grey;
    }

    return DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: prospect.status,
        icon: const Icon(Icons.arrow_drop_down, size: 16),
        isDense: true,
        style: GoogleFonts.poppins(
          color: statusColor,
          fontWeight: FontWeight.w600,
        ),
        items: const [
          DropdownMenuItem(
            value: 'new',
            child: Text("New", style: TextStyle(color: Colors.grey)),
          ),
          DropdownMenuItem(
            value: 'called',
            child: Text("Called", style: TextStyle(color: Colors.orange)),
          ),
          DropdownMenuItem(
            value: 'converted',
            child: Text("Converted", style: TextStyle(color: Colors.green)),
          ),
          DropdownMenuItem(
            value: 'rejected',
            child: Text("Rejected", style: TextStyle(color: Colors.red)),
          ),
        ],
        onChanged: (newStatus) {
          if (newStatus != null && newStatus != prospect.status) {
            controller.updateStatus(prospect.phoneNumber, newStatus);
          }
        },
      ),
    );
  }
}

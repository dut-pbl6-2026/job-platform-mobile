import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/services/hive_cache_service.dart';
import '../../../core/theme/app_theme.dart';
import '../data/repositories/api_job_repository.dart';
import '../domain/models/job_filter_config.dart';
import '../domain/models/job_filter_params.dart';
import '../domain/models/job_model.dart';
import '../domain/repositories/job_repository.dart';
import 'widgets/job_card.dart';

import '../../../core/widgets/fade_slide_transition.dart';

import '../../../core/widgets/pressable_card.dart';
import 'widgets/job_filter_bottom_sheet.dart';
import 'widgets/job_shimmer_loading.dart';

/// Commercial Search Screen with live suggestions, location selector, and full multi-facet filters
class SearchScreen extends StatefulWidget {
  final IJobRepository? jobRepository;
  final String? initialQuery;
  final String? initialLocation;

  const SearchScreen({
    super.key,
    this.jobRepository,
    this.initialQuery,
    this.initialLocation,
  });

  static final _focusRequests = ValueNotifier<int>(0);
  static int _served = 0;

  /// Asks the search tab to focus its field, whether or not it exists yet.
  static void requestFocus() => _focusRequests.value++;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final IJobRepository _jobRepository;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  Timer? _debounceTimer;
  JobFilterParams _filterParams = const JobFilterParams(pageSize: 20);

  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasNextPage = false;
  int _currentPage = 0;
  String? _errorMessage;
  List<JobModel> _results = [];
  List<String> _remoteSuggestions = [];
  int _totalResults = 0;
  int _searchRequestSeq = 0;
  bool _hasSearched = false;
  bool _showSuggestions = false;

  String _selectedLocation = '';
  List<String> _recentSearches = [];

  // Master suggestion pool for auto-complete suggestions
  final List<String> _suggestionPool = const [
    'Flutter Developer',
    'Senior Flutter Engineer',
    'ReactJS Developer',
    'Frontend Developer',
    'Backend Golang Engineer',
    'Java Software Engineer',
    'Node.js Developer',
    'Fullstack Developer',
    'UI/UX Designer',
    'Product Designer',
    'Tester / QA Engineer',
    'Automation Tester',
    'DevOps Engineer',
    'Data Analyst',
    'AI / Machine Learning Engineer',
    'Kế toán tổng hợp',
    'Kế toán thuế',
    'Marketing Executive',
    'Digital Marketing Specialist',
    'Nhân viên kinh doanh / Sales',
    'Business Development Executive',
    'Thực tập sinh IT (Internship)',
    'Thực tập sinh Marketing',
    'Trợ lý giám đốc',
  ];

  final List<String> _trendingSearches = const [
    'Flutter',
    'ReactJS',
    'Golang',
    'UI/UX Designer',
    'Node.js',
    'Tester QA',
    'Kế toán',
    'Làm việc từ xa (Remote)',
    'Thực tập sinh',
  ];

  @override
  void initState() {
    super.initState();
    _jobRepository = widget.jobRepository ?? ApiJobRepository();
    _selectedLocation = widget.initialLocation ?? '';

    _loadRecentSearches();

    SearchScreen._focusRequests.addListener(_serveFocusRequest);
    if (widget.initialQuery != null && widget.initialQuery!.isNotEmpty) {
      _searchController.text = widget.initialQuery!;
      _performSearch(widget.initialQuery!);
    }
    _serveFocusRequest();
  }

  /// The tab does not grab the keyboard on its own, only when asked.
  void _serveFocusRequest() {
    if (SearchScreen._served == SearchScreen._focusRequests.value) return;
    SearchScreen._served = SearchScreen._focusRequests.value;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocusNode.requestFocus();
    });
  }

  @override
  void didUpdateWidget(SearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final query = widget.initialQuery;
    if (query != null && query.isNotEmpty && query != oldWidget.initialQuery) {
      _searchController.text = query;
      _performSearch(query);
    }
  }

  @override
  void dispose() {
    SearchScreen._focusRequests.removeListener(_serveFocusRequest);
    _debounceTimer?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadRecentSearches() async {
    final history = await HiveCacheService.instance.getRecentSearches();
    if (mounted) {
      setState(() => _recentSearches = history);
    }
  }

  List<String> _getMatchingSuggestions(String query) {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return [];

    final merged = <String>[..._remoteSuggestions];
    for (final item in _suggestionPool) {
      if (item.toLowerCase().contains(trimmed) &&
          !merged.any((m) => m.toLowerCase() == item.toLowerCase())) {
        merged.add(item);
      }
    }
    return merged.take(6).toList();
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();

    if (query.trim().isEmpty) {
      setState(() {
        _showSuggestions = false;
        _remoteSuggestions = [];
        if (_selectedLocation.isEmpty && _filterParams.activeFilterCount == 0) {
          _hasSearched = false;
          _results = [];
          _totalResults = 0;
          _isLoading = false;
        }
      });
      return;
    }

    setState(() {
      _showSuggestions = true;
    });

    _debounceTimer = Timer(const Duration(milliseconds: 250), () async {
      try {
        final suggestions = await _jobRepository.getSearchSuggestions(
          query.trim(),
        );
        if (mounted && _searchController.text.trim() == query.trim()) {
          setState(() => _remoteSuggestions = suggestions);
        }
      } catch (_) {}
      if (mounted && _searchController.text.trim() == query.trim()) {
        _performSearch(query, keepSuggestions: true);
      }
    });
  }

  Future<void> _performSearch(
    String query, {
    bool keepSuggestions = false,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty &&
        _selectedLocation.isEmpty &&
        _filterParams.activeFilterCount == 0) {
      return;
    }

    final seq = ++_searchRequestSeq;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _hasSearched = true;
      _currentPage = 0;
      if (!keepSuggestions) {
        _showSuggestions = false;
      }
      _filterParams = _filterParams.copyWith(
        keyword: trimmed,
        clearKeyword: trimmed.isEmpty,
        location: _selectedLocation.isNotEmpty ? _selectedLocation : null,
        clearLocation: _selectedLocation.isEmpty,
        page: 0,
      );
    });

    // Save to recent searches if significant query
    if (trimmed.isNotEmpty) {
      await HiveCacheService.instance.saveRecentSearch(trimmed);
      _loadRecentSearches();
    }

    try {
      final result = await _jobRepository.getJobs(_filterParams);
      if (mounted && seq == _searchRequestSeq) {
        setState(() {
          _results = result.items;
          _totalResults = result.total;
          _currentPage = result.page;
          _hasNextPage = result.hasNextPage;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted && seq == _searchRequestSeq) {
        setState(() {
          _errorMessage = 'Không thể tìm kiếm lúc này. Vui lòng thử lại.';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadMoreResults() async {
    if (_isLoadingMore || !_hasNextPage) return;
    setState(() => _isLoadingMore = true);
    try {
      final nextPage = _currentPage + 1;
      final result = await _jobRepository.getJobs(
        _filterParams.copyWith(page: nextPage),
      );
      if (mounted) {
        setState(() {
          _results = [..._results, ...result.items];
          _currentPage = result.page;
          _hasNextPage = result.hasNextPage;
          _isLoadingMore = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingMore = false);
      }
    }
  }

  void _selectSearchTerm(String term) {
    _searchController.text = term;
    _searchController.selection = TextSelection.fromPosition(
      TextPosition(offset: term.length),
    );
    _searchFocusNode.unfocus();
    _performSearch(term, keepSuggestions: false);
  }

  void _clearSearch() {
    _searchController.clear();
    _debounceTimer?.cancel();
    ++_searchRequestSeq;
    setState(() {
      _showSuggestions = false;
      _hasSearched = false;
      _results = [];
      _totalResults = 0;
      _isLoading = false;
    });
    _searchFocusNode.requestFocus();
  }

  void _openFilter() {
    JobFilterBottomSheet.show(
      context,
      currentParams: _filterParams,
      onApply: (newParams) {
        setState(() {
          _filterParams = newParams.copyWith(
            keyword: _searchController.text.trim(),
            location: _selectedLocation.isNotEmpty ? _selectedLocation : null,
          );
        });
        _performSearch(_searchController.text.trim(), keepSuggestions: false);
      },
    );
  }

  void _showLocationPicker() {
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        String searchQuery = '';
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final filteredProvinces = JobFilterData.domesticLocations.where((
              p,
            ) {
              return p.name.toLowerCase().contains(searchQuery.toLowerCase());
            }).toList();

            return Material(
              color: context.palette.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              clipBehavior: Clip.antiAlias,
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.75,
                child: Column(
                  children: [
                    // Handle bar
                    Center(
                      child: Container(
                        margin: const EdgeInsets.only(top: 10, bottom: 8),
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: context.palette.rule,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),

                    // Title
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Chọn địa điểm làm việc',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: context.palette.ink,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                    ),

                    // Search input in sheet
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Container(
                        height: 44,
                        decoration: BoxDecoration(
                          color: context.palette.ground,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: context.palette.rule),
                        ),
                        child: TextField(
                          onChanged: (val) =>
                              setSheetState(() => searchQuery = val),
                          decoration: InputDecoration(
                            hintText: 'Tìm tỉnh, thành phố...',
                            hintStyle: TextStyle(
                              fontSize: 13,
                              color: context.palette.muted,
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 20,
                              color: context.palette.muted,
                            ),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Popular cities quick chips
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildQuickLocationChip(
                              'Tất cả địa điểm',
                              '',
                              onSelect: (val) => Navigator.of(context).pop(val),
                            ),
                            const SizedBox(width: 8),
                            _buildQuickLocationChip(
                              'TP Đà Nẵng',
                              'Đà Nẵng',
                              onSelect: (val) => Navigator.of(context).pop(val),
                            ),
                            const SizedBox(width: 8),
                            _buildQuickLocationChip(
                              'TP Hồ Chí Minh',
                              'Hồ Chí Minh',
                              onSelect: (val) => Navigator.of(context).pop(val),
                            ),
                            const SizedBox(width: 8),
                            _buildQuickLocationChip(
                              'TP Hà Nội',
                              'Hà Nội',
                              onSelect: (val) => Navigator.of(context).pop(val),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Divider(height: 20, color: context.palette.rule),

                    // List of 34 merged provinces
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: filteredProvinces.length + 1,
                        separatorBuilder: (context, index) =>
                            Divider(height: 1, color: context.palette.rule),
                        itemBuilder: (context, index) {
                          if (index == 0) {
                            final isSelected = _selectedLocation.isEmpty;
                            return ListTile(
                              leading: Icon(
                                Icons.public_rounded,
                                color: context.palette.accent,
                              ),
                              title: const Text(
                                'Tất cả địa điểm (Toàn quốc)',
                                style: TextStyle(fontSize: 14),
                              ),
                              trailing: isSelected
                                  ? Icon(
                                      Icons.check_rounded,
                                      color: context.palette.accent,
                                    )
                                  : null,
                              onTap: () => Navigator.of(context).pop(''),
                            );
                          }

                          final province = filteredProvinces[index - 1];
                          final isSelected = _selectedLocation == province.name;
                          return ListTile(
                            leading: Icon(
                              Icons.location_on_outlined,
                              color: context.palette.muted,
                              size: 20,
                            ),
                            title: Text(
                              province.name,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isSelected
                                    ? context.palette.accent
                                    : context.palette.ink,
                              ),
                            ),
                            subtitle: Text(
                              province.region,
                              style: TextStyle(
                                fontSize: 11,
                                color: context.palette.muted,
                              ),
                            ),
                            trailing: isSelected
                                ? Icon(
                                    Icons.check_rounded,
                                    color: context.palette.accent,
                                  )
                                : null,
                            onTap: () =>
                                Navigator.of(context).pop(province.name),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).then((selected) {
      if (selected != null) {
        setState(() {
          _selectedLocation = selected;
        });
        _performSearch(_searchController.text, keepSuggestions: false);
      }
    });
  }

  Widget _buildQuickLocationChip(
    String label,
    String value, {
    required Function(String) onSelect,
  }) {
    final isSelected = _selectedLocation == value;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? context.palette.onAction : context.palette.ink,
        ),
      ),
      selected: isSelected,
      selectedColor: context.palette.action,
      backgroundColor: context.palette.surface,
      showCheckmark: false,
      side: BorderSide(
        color: isSelected ? context.palette.accent : context.palette.rule,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onSelected: (_) => onSelect(value),
    );
  }

  @override
  Widget build(BuildContext context) {
    final matchingSuggestions = _getMatchingSuggestions(_searchController.text);

    return Scaffold(
      backgroundColor: context.palette.ground,
      appBar: _buildSearchAppBar(),
      body: SafeArea(
        child: Stack(
          children: [
            // Main content body
            _isLoading
                ? const JobShimmerLoading()
                : _errorMessage != null
                ? _buildErrorState()
                : _hasSearched
                ? _buildSearchResults()
                : _buildSearchDiscovery(),

            // Real-time suggestions overlay while typing
            if (_showSuggestions && matchingSuggestions.isNotEmpty)
              _buildSuggestionsOverlay(matchingSuggestions),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildSearchAppBar() {
    final activeFiltersCount = _filterParams.activeFilterCount;

    return AppBar(
      backgroundColor: context.palette.surface,
      elevation: 2,
      automaticallyImplyLeading: false,
      toolbarHeight: 114,
      titleSpacing: 0,
      title: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          children: [
            // Row 1: Back Button + Keyword Input Field + Filter Button
            Row(
              children: [
                IconButton(
                  icon: Icon(
                    Icons.arrow_back_rounded,
                    color: context.palette.ink,
                  ),
                  tooltip: 'Quay lại',
                  onPressed: () {
                    if (Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                    } else {
                      context.go(AppRoutes.home);
                    }
                  },
                ),
                Expanded(
                  child: Container(
                    height: 42,
                    decoration: BoxDecoration(
                      color: context.palette.ground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: context.palette.rule),
                    ),
                    child: TextField(
                      controller: _searchController,
                      focusNode: _searchFocusNode,
                      textInputAction: TextInputAction.search,
                      onChanged: _onSearchChanged,
                      onSubmitted: (val) => _selectSearchTerm(val),
                      style: TextStyle(
                        fontSize: 14,
                        color: context.palette.ink,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Tên công việc, vị trí, công ty...',
                        hintStyle: TextStyle(
                          color: context.palette.muted,
                          fontSize: 13,
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: context.palette.accent,
                          size: 20,
                        ),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: context.palette.muted,
                                ),
                                onPressed: _clearSearch,
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),

                // Filter icon button
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton(
                      icon: Icon(
                        Icons.tune_rounded,
                        color: activeFiltersCount > 0
                            ? context.palette.accent
                            : context.palette.ink,
                        size: 22,
                      ),
                      tooltip: 'Bộ lọc',
                      onPressed: _openFilter,
                    ),
                    if (activeFiltersCount > 0)
                      Positioned(
                        right: 6,
                        top: 6,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: context.palette.accent,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          child: Text(
                            '$activeFiltersCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Row 2: Location Field right below the search bar
            InkWell(
              onTap: _showLocationPicker,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: context.palette.ground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _selectedLocation.isNotEmpty
                        ? context.palette.accent.withValues(alpha: 0.5)
                        : context.palette.rule,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.location_on_rounded,
                      color: _selectedLocation.isNotEmpty
                          ? context.palette.danger.ink
                          : context.palette.muted,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _selectedLocation.isEmpty
                            ? 'Tất cả địa điểm (Toàn quốc)'
                            : 'Địa điểm: $_selectedLocation',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: _selectedLocation.isNotEmpty
                              ? FontWeight.w600
                              : FontWeight.normal,
                          color: _selectedLocation.isNotEmpty
                              ? context.palette.ink
                              : context.palette.muted,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (_selectedLocation.isNotEmpty)
                      InkWell(
                        onTap: () {
                          setState(() => _selectedLocation = '');
                          _performSearch(
                            _searchController.text,
                            keepSuggestions: false,
                          );
                        },
                        child: Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: context.palette.muted,
                          ),
                        ),
                      )
                    else
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: context.palette.muted,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Real-time Suggestions Overlay while typing ---
  Widget _buildSuggestionsOverlay(List<String> suggestions) {
    return Material(
      color: context.palette.surface,
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: suggestions.length,
        separatorBuilder: (context, index) =>
            Divider(height: 1, color: context.palette.rule),
        itemBuilder: (context, index) {
          final suggestion = suggestions[index];
          return ListTile(
            leading: Icon(
              Icons.search_rounded,
              color: context.palette.muted,
              size: 20,
            ),
            title: Text(
              suggestion,
              style: TextStyle(
                fontSize: 14,
                color: context.palette.ink,
                fontWeight: FontWeight.w500,
              ),
            ),
            trailing: Icon(
              Icons.north_west_rounded,
              color: context.palette.muted,
              size: 16,
            ),
            onTap: () => _selectSearchTerm(suggestion),
          );
        },
      ),
    );
  }

  // --- Discovery State (Recent Searches + Trending Suggestions) ---
  Widget _buildSearchDiscovery() {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 90),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Recent Searches Section
          if (_recentSearches.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.history_rounded,
                      size: 18,
                      color: context.palette.muted,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Tìm kiếm gần đây',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: context.palette.ink,
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () async {
                    await HiveCacheService.instance.clearRecentSearches();
                    setState(() => _recentSearches = []);
                  },
                  child: Text(
                    'Xóa lịch sử',
                    style: TextStyle(
                      color: context.palette.danger.ink,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _recentSearches.map((term) {
                return InputChip(
                  label: Text(
                    term,
                    style: TextStyle(fontSize: 12, color: context.palette.ink),
                  ),
                  backgroundColor: context.palette.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: context.palette.rule),
                  ),
                  onPressed: () => _selectSearchTerm(term),
                  onDeleted: () async {
                    await HiveCacheService.instance.removeRecentSearch(term);
                    _loadRecentSearches();
                  },
                  deleteIcon: Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: context.palette.muted,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
          ],

          // 2. Trending / Suggested Searches
          Row(
            children: [
              Icon(
                Icons.trending_up_rounded,
                size: 18,
                color: context.palette.accent,
              ),
              SizedBox(width: 6),
              Text(
                'Từ khóa tìm kiếm phổ biến',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: context.palette.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _trendingSearches.map((keyword) {
              return ActionChip(
                avatar: Icon(
                  Icons.search_rounded,
                  size: 14,
                  color: context.palette.muted,
                ),
                label: Text(
                  keyword,
                  style: TextStyle(fontSize: 12, color: context.palette.ink),
                ),
                backgroundColor: context.palette.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: context.palette.rule),
                ),
                onPressed: () => _selectSearchTerm(keyword),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),

          // 3. Popular Locations
          Row(
            children: [
              Icon(
                Icons.location_city_rounded,
                size: 18,
                color: context.palette.success.ink,
              ),
              SizedBox(width: 6),
              Text(
                'Địa điểm phổ biến',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: context.palette.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildLocationActionChip('TP Đà Nẵng', 'Đà Nẵng'),
              _buildLocationActionChip('TP Hồ Chí Minh', 'Hồ Chí Minh'),
              _buildLocationActionChip('TP Hà Nội', 'Hà Nội'),
              _buildLocationActionChip('TP Cần Thơ', 'Cần Thơ'),
              _buildLocationActionChip('TP Hải Phòng', 'Hải Phòng'),
            ],
          ),
          const SizedBox(height: 24),

          // 4. Tip Banner
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.palette.info.soft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.palette.info.line),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.lightbulb_outline_rounded,
                  color: context.palette.accent,
                  size: 20,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Mẹo tìm việc: Kết hợp từ khóa công việc với trường địa điểm phía trên hoặc áp dụng bộ lọc mức lương để tìm kiếm cơ hội nhanh nhất.',
                    style: TextStyle(
                      fontSize: 12,
                      color: context.palette.accent,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationActionChip(String label, String locationValue) {
    return ActionChip(
      avatar: Icon(
        Icons.location_on_outlined,
        size: 14,
        color: context.palette.danger.ink,
      ),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      backgroundColor: context.palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: context.palette.rule),
      ),
      onPressed: () {
        setState(() => _selectedLocation = locationValue);
        _performSearch(_searchController.text, keepSuggestions: false);
      },
    );
  }

  // --- Search Results State ---
  Widget _buildSearchResults() {
    if (_results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: context.palette.muted.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.search_off_rounded,
                  size: 36,
                  color: context.palette.muted,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Không tìm thấy việc làm phù hợp',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: context.palette.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Không có kết quả nào cho "${_searchController.text.trim()}"${_selectedLocation.isNotEmpty ? ' tại $_selectedLocation' : ''}. Thử tìm kiếm với từ khóa khác hoặc điều chỉnh bộ lọc.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: context.palette.muted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _openFilter,
                icon: const Icon(Icons.tune_rounded, size: 16),
                label: const Text('Điều chỉnh bộ lọc'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Result Summary Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          color: context.palette.surface,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Tìm thấy $_totalResults kết quả${_selectedLocation.isNotEmpty ? ' tại $_selectedLocation' : ''}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: context.palette.muted,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              InkWell(
                onTap: _openFilter,
                child: Row(
                  children: [
                    Icon(
                      Icons.filter_list_rounded,
                      size: 16,
                      color: context.palette.accent,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Bộ lọc',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: context.palette.accent,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: context.palette.rule),

        // List of Results
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: 90,
            ),
            itemCount: _results.length + (_hasNextPage ? 1 : 0),
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              if (index >= _results.length) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: _isLoadingMore
                        ? const CircularProgressIndicator()
                        : OutlinedButton(
                            onPressed: _loadMoreResults,
                            child: const Text('Xem thêm kết quả'),
                          ),
                  ),
                );
              }
              final job = _results[index];
              return FadeSlideTransition(
                index: index,
                child: PressableCard(
                  onTap: () => context.push('${AppRoutes.jobs}/${job.id}'),
                  child: JobCard(
                    job: job,
                    onTap: () => context.push('${AppRoutes.jobs}/${job.id}'),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              color: context.palette.danger.ink,
              size: 48,
            ),
            const SizedBox(height: 12),
            Text(
              _errorMessage ?? 'Đã có lỗi xảy ra',
              style: TextStyle(color: context.palette.muted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => _performSearch(_searchController.text),
              child: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../controllers/theme_controller.dart';
import '../models/conversion_data.dart';
import '../services/preference_keys.dart';
import 'conversion/conversion_detail_screen.dart';
import 'settings/settings_screen.dart';

/// Shared left/right inset for the search field and the category cards so
/// their edges line up vertically.
const double _horizontalInset = 13;

/// Height of the home toolbar. Matches the default Material [AppBar]
/// height, so the toolbar looks identical to the fixed app bar it replaces.
const double _toolbarHeight = 56;

/// Net same-direction scroll distance (logical pixels) required before the
/// toolbar hides or reappears. Ignoring smaller movements keeps jittery
/// finger movements from flickering the toolbar in and out.
const double _toolbarScrollThreshold = 16;

/// Port of the Android `MainActivity`.
///
/// Shows a searchable, collapsible list of all conversion categories and
/// navigates to [ConversionDetailScreen] when an option is tapped.
class HomeScreen extends StatefulWidget {
  final ThemeController? themeController;

  const HomeScreen({super.key, this.themeController});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  late List<ConversionCategory> _categories;
  String _selectedValue = PreferenceKeys.defaultConverterValue;
  DateTime? _lastBackPress;
  ThemeController? _fallbackThemeController;

  /// Whether the toolbar (title + reset/settings actions) is currently
  /// shown. It hides while the user scrolls down the category list and
  /// reappears as soon as they scroll back up. The search field below it
  /// always stays visible.
  bool _toolbarVisible = true;

  /// Same-direction scroll distance accumulated since the last toolbar
  /// visibility decision; see [_toolbarScrollThreshold].
  double _scrollAccumulatedDelta = 0;

  @override
  void initState() {
    super.initState();
    _categories = ConversionData.getCategories();
    _selectedValue = PreferenceKeys.defaultConverterValue;
    _loadSelectedValue();
  }

  Future<void> _loadSelectedValue() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _selectedValue = prefs.getString(PreferenceKeys.converterSelect) ?? PreferenceKeys.defaultConverterValue;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _fallbackThemeController?.dispose();
    super.dispose();
  }

  /// Mirrors `ConversionAdapter.filter`: matches title, subtitle or category
  /// name (case-insensitive). A new search expands all matching categories;
  /// after that the user can collapse them again with a tap.
  List<ConversionCategory> _filteredCategories(String rawQuery) {
    final query = rawQuery.trim().toLowerCase();
    if (query.isEmpty) return _categories;

    return _categories
        .map((category) {
          final matchingItems = category.items.where((item) {
            return item.title.toLowerCase().contains(query) ||
                item.subtitle.toLowerCase().contains(query) ||
                category.name.toLowerCase().contains(query);
          }).toList();

          return ConversionCategory(
            name: category.name,
            description: category.description,
            icon: category.icon,
            items: matchingItems,
            isExpanded: category.isExpanded,
          );
        })
        .where((category) => category.items.isNotEmpty)
        .toList();
  }

  void _toggleCategory(ConversionCategory category) {
    setState(() {
      // Categories from the filtered list are temporary clones, so toggle the
      // original entry that shares the same name.
      final original = _categories.firstWhere(
        (c) => c.name == category.name,
        orElse: () => category,
      );
      original.isExpanded = !original.isExpanded;
    });
  }

  Future<void> _openConversion(ConversionItem item) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(PreferenceKeys.converterSelect, item.entryValue);
    if (!mounted) return;

    setState(() => _selectedValue = item.entryValue);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ConversionDetailScreen(
          title: item.title,
          entryValue: item.entryValue,
          themeController: widget.themeController,
        ),
      ),
    );
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          themeController: widget.themeController ??
              (_fallbackThemeController ??= ThemeController()),
        ),
      ),
    );
  }

  Future<void> _resetDashboard() async {
    _searchController.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(PreferenceKeys.converterSelect);
    if (!mounted) return;
    setState(() {
      _selectedValue = PreferenceKeys.defaultConverterValue;
      _categories = ConversionData.getCategories();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('App data refreshed'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  /// Double-back-to-exit behaviour from `MainActivity`.
  ///
  /// `canPop` is false, so the framework never pops the route for us. On the
  /// second press we must dismiss the home route explicitly.
  void _onPopInvoked(bool didPop) {
    if (didPop) return;
    final now = DateTime.now();
    if (_lastBackPress == null ||
        now.difference(_lastBackPress!) > const Duration(seconds: 2)) {
      _lastBackPress = now;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Press back again to exit'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  /// Shows/hides the toolbar from the category list's scroll movement:
  /// scrolling down (positive delta, offset increasing) hides it, scrolling
  /// back up shows it again. Near the top of the list it is always shown.
  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification is! ScrollUpdateNotification) return false;

    final metrics = notification.metrics;
    final delta = notification.scrollDelta ?? 0;
    if (delta == 0) return false;

    final bool show;
    if (metrics.pixels <= _toolbarHeight) {
      _scrollAccumulatedDelta = 0;
      show = true;
    } else if (metrics.outOfRange) {
      // Overscroll bounce at the bottom would otherwise flip the toolbar
      // back in for a moment.
      return false;
    } else {
      // Changing direction restarts the accumulation, so only a sustained
      // movement in one direction toggles the toolbar.
      if ((_scrollAccumulatedDelta > 0 && delta < 0) ||
          (_scrollAccumulatedDelta < 0 && delta > 0)) {
        _scrollAccumulatedDelta = 0;
      }
      _scrollAccumulatedDelta += delta;

      if (_scrollAccumulatedDelta > _toolbarScrollThreshold) {
        show = false;
      } else if (_scrollAccumulatedDelta < -_toolbarScrollThreshold) {
        show = true;
      } else {
        return false;
      }
      _scrollAccumulatedDelta = 0;
    }

    if (show != _toolbarVisible) {
      setState(() => _toolbarVisible = show);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final visibleCategories = _filteredCategories(_searchController.text);

    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) => _onPopInvoked(didPop),
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        body: SafeArea(
          child: Column(
            children: [
              // Collapsing toolbar: animates to zero height while the list
              // scrolls down and expands again on scroll up. It lives in
              // the body (instead of Scaffold.appBar) so the search field
              // below can stay pinned in place while only this bar hides.
              IgnorePointer(
                ignoring: !_toolbarVisible,
                child: ExcludeSemantics(
                  excluding: !_toolbarVisible,
                  child: ClipRect(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeInOut,
                      height: _toolbarVisible ? _toolbarHeight : 0,
                      child: _HomeToolbar(
                        colorScheme: colorScheme,
                        onReset: _resetDashboard,
                        onOpenSettings: _openSettings,
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  _horizontalInset,
                  4,
                  _horizontalInset,
                  10,
                ),
                child: TextField(
                  controller: _searchController,
                  // Typing may shrink the list to a non-scrollable one with
                  // no way to scroll back up, so bring the toolbar back.
                  onChanged: (_) => setState(() {
                    _toolbarVisible = true;
                    for (final category in _categories) {
                      category.isExpanded = true;
                    }
                  }),
                  textInputAction: TextInputAction.search,
                  maxLines: 1,
                  style: const TextStyle(fontSize: 15),
                  decoration: InputDecoration(
                    hintText: 'Search conversions (e.g. Base64, SHA, Hex)...',
                    hintStyle: TextStyle(
                      fontSize: 15,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    prefixIcon: Icon(
                      Icons.search,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            icon: Icon(
                              Icons.clear,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _toolbarVisible = true);
                            },
                          ),
                    filled: true,
                    fillColor: colorScheme.surfaceContainerLowest,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide(color: colorScheme.outline),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide(color: colorScheme.outline),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide(color: colorScheme.primary, width: 2),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: visibleCategories.isEmpty
                    ? Center(
                        child: Opacity(
                          opacity: 0.75,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.info_outline,
                                size: 40,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'No conversion options found',
                                style: TextStyle(
                                  color: colorScheme.onSurfaceVariant,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : NotificationListener<ScrollNotification>(
                        onNotification: _handleScrollNotification,
                        child: ListView.builder(
                          padding: const EdgeInsets.only(bottom: 16),
                          itemCount: visibleCategories.length,
                          itemBuilder: (context, index) {
                            final category = visibleCategories[index];
                            return _CategoryCard(
                              category: category,
                              selectedValue: _selectedValue,
                              onToggle: () => _toggleCategory(category),
                              onItemTap: _openConversion,
                            );
                          },
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The home screen's top toolbar. Reproduces the former fixed [AppBar]
/// (surface background, no elevation, 'Encryptor' title and the
/// reset/settings actions) so it can collapse vertically inside the body.
class _HomeToolbar extends StatelessWidget {
  final ColorScheme colorScheme;
  final VoidCallback onReset;
  final VoidCallback onOpenSettings;

  const _HomeToolbar({
    required this.colorScheme,
    required this.onReset,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: _toolbarHeight,
      color: colorScheme.surface,
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Text(
                'Encryptor',
                style: TextStyle(
                  color: colorScheme.primary,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reset App',
            color: colorScheme.primary,
            onPressed: onReset,
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            color: colorScheme.primary,
            onPressed: onOpenSettings,
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }
}

/// Expandable category header card (item_conversion_category.xml).
class _CategoryCard extends StatelessWidget {
  final ConversionCategory category;
  final String selectedValue;
  final VoidCallback onToggle;
  final ValueChanged<ConversionItem> onItemTap;

  const _CategoryCard({
    required this.category,
    required this.selectedValue,
    required this.onToggle,
    required this.onItemTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasSelection = category.hasSelectedValue(selectedValue);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        _horizontalInset,
        6,
        _horizontalInset,
        4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onToggle,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: colorScheme.primary,
                    width: hasSelection ? 2 : 1,
                  ),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        category.icon,
                        size: 20,
                        color: colorScheme.onPrimary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category.name,
                            style: TextStyle(
                              color: colorScheme.onPrimaryContainer,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            category.description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colorScheme.onPrimaryContainer,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${category.items.length}',
                        style: TextStyle(
                          color: colorScheme.onPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      category.isExpanded
                          ? Icons.expand_less
                          : Icons.expand_more,
                      size: 20,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (category.isExpanded && category.items.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final item in category.items)
              _OptionCard(item: item, onTap: () => onItemTap(item)),
          ],
        ],
      ),
    );
  }
}

/// Single conversion option card (item_conversion_option.xml).
class _OptionCard extends StatelessWidget {
  final ConversionItem item;
  final VoidCallback onTap;

  const _OptionCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 3, bottom: 3),
      child: Material(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colorScheme.outlineVariant, width: 1),
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    item.icon,
                    size: 18,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: TextStyle(
                          color: colorScheme.onSurface,
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: colorScheme.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

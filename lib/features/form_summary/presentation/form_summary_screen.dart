import 'dart:async';
import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/commons/custom_widgets/assignment_picker.dart';
import 'package:datarunmobile/commons/custom_widgets/choice_sheet.dart';
import 'package:datarunmobile/commons/custom_widgets/filter_button.dart';
import 'package:datarunmobile/commons/custom_widgets/lazy_table.dart';
import 'package:datarunmobile/commons/custom_widgets/place_label.dart';
import 'package:datarunmobile/commons/custom_widgets/reload_when_shown.dart';
import 'package:datarunmobile/commons/custom_widgets/screen_title.dart';
import 'package:datarunmobile/commons/custom_widgets/status_badge.dart';
import 'package:datarunmobile/commons/custom_widgets/table_pager.dart';
import 'package:datarunmobile/core/data_instance/form_data_aggregator.dart';
import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/core/util/date_helper.dart';
import 'package:datarunmobile/core/util/number_display.dart';
import 'package:datarunmobile/core/util/one_at_a_time.dart';
import 'package:datarunmobile/core/util/place_label.dart';
import 'package:datarunmobile/core/util/search_folding.dart';
import 'package:datarunmobile/features/common_ui_element/common/ui_helpers.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/data_instance/application/table.providers.dart';
import 'package:datarunmobile/features/data_instance/presentation/cell_widgets/table_header_label.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_screen.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/features/activity_forms/application/activities.dart';
import 'package:datarunmobile/features/activity_forms/application/activity_forms.dart';
import 'package:datarunmobile/features/activity_forms/presentation/start_new_record.dart';
import 'package:datarunmobile/features/record_export/record_export.dart';
import 'package:datarunmobile/features/record_export/this_phone_menu.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/features/form_summary/application/add_targets.dart';
import 'package:datarunmobile/features/form_summary/application/summary_choices.dart';
import 'package:datarunmobile/features/form_summary/application/form_summary.dart';
import 'package:datarunmobile/features/form_summary/application/summary_labels.dart';
import 'package:datarunmobile/features/form_summary/application/summary_layout.dart';
import 'package:datarunmobile/features/form_summary/application/summary_pass.dart';
import 'package:datarunmobile/features/form_summary/application/summary_preferences.dart';
import 'package:datarunmobile/features/form_summary/application/summary_reader.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stacked_services/stacked_services.dart';

/// How many times a summary screen built its rows from its records: a frame
/// that changes no choice and no record builds none.
@visibleForTesting
int summaryBuildsForTesting = 0;

/// How many times a summary screen looked for the records behind a split
/// cell: once a tap on one, never as its cells are built.
@visibleForTesting
int splitRecordSearchesForTesting = 0;

/// A form's records in one activity, one row per group, with a pinned
/// totals row: what a team checks against its paper report. A tap on a row
/// opens the records behind it. It shows this phone's records only.
class FormSummaryScreen extends ConsumerStatefulWidget {
  const FormSummaryScreen({
    super.key,
    required this.activityId,
    required this.formId,
    this.now,
  });

  final String activityId;
  final String formId;

  /// For tests: a clock other than the phone's, the time each share is
  /// stamped with.
  final DateTime Function()? now;

  @override
  ConsumerState<FormSummaryScreen> createState() => _FormSummaryScreenState();
}

class _FormSummaryScreenState extends ConsumerState<FormSummaryScreen>
    with ReloadWhenShown {
  final _vertical = ScrollController();
  final _horizontal = ScrollController();
  StreamSubscription<void>? _changes;
  StreamSubscription<void>? _configuration;

  FormTemplateModel? _form;
  SummarySource? _source;
  Object? _error;
  bool _loading = false;
  bool _stale = false;

  /// The form's places, where a new record of it can be made, read once:
  /// they do not change with the records, and an activity can hold
  /// thousands.
  Map<String, SummaryOrgUnit>? _formPlaces;

  /// The rows last shown and the choices they were built for: a frame that
  /// changes none of them builds nothing again.
  _Shown? _shown;

  /// The page of rows shown, of [_pageSize] rows; only its rows are built.
  int _page = 0;
  int _pageSize = 50;

  /// The rows a page offered, by the app's one pager ([TablePagerView]).
  static const _pageSizes = [25, 50, 100];

  /// The group column's narrowest width, and the share of the screen it
  /// fits its labels in.
  static const _groupMinWidth = 96.0;
  static const _groupMaxShare = 0.45;

  /// The share of the screen the person may drag the group column to.
  static const _groupDragMaxShare = 0.75;

  late final _preferences = SummaryPreferences(appLocator<SharedPreferences>());

  /// The group column's width as the person dragged it, kept per form;
  /// null fits the column to its labels.
  late double? _groupWidthSet = _preferences.groupWidth(widget.formId);

  _TextWidths? _widths;

  static const _headingRowHeight = 48.0;

  /// A level-2 line's indent, at any text size.
  static const _indent = 16.0;

  /// A header line's chevron: a 24 dp icon in a 48 dp target.
  static const _chevronWidth = 48.0;

  // What the person chose. The grouping and the sort are kept per form
  // (SummaryPreferences) and the summary opens on them; the filters and the
  // search hold only while the screen is in the stack, so every opening
  // shows every record.
  late SummaryChoices _choices = _opening();

  SummaryChoices _opening() {
    final sort = _preferences.sort(widget.formId);
    return SummaryChoices.defaults
        .copyWith(
          groupBy: _preferences.groupBy(widget.formId),
          sortColumn: sort?.column,
          ascending: sort?.ascending,
        )
        .withThenBy(_preferences.thenBy(widget.formId));
  }

  /// The search field's text: the search, never kept.
  final _searchText = TextEditingController();
  final _searchFocus = FocusNode();

  /// The search field is open over the bar: from its icon, until it is
  /// emptied.
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    // Left empty, the field closes when the focus leaves it. While it has
    // the focus the active-filters line steps aside (_body).
    _searchFocus.addListener(() {
      if (!mounted) return;
      if (!_searchFocus.hasFocus && _searching && _searchText.text.isEmpty) {
        _closeSearch();
      } else {
        setState(() {});
      }
    });
    ref.listenManual<AsyncValue<FormTemplateModel>>(
      formTemplateProvider(formId: widget.formId),
      (_, next) => next.whenData((form) {
        _form = form;
        _reload();
      }),
      fireImmediately: true,
    );
    // Recomputed after any change to the stored records, so a correction
    // shows on the way back from the form; under the form, once, when it
    // shows again.
    _changes = appLocator<SubmissionTableService>()
        .watchRecordChanges()
        .listen((_) => reloadWhenShown(_reload));
    // What a sync run stored (a place granted or taken away, a new version
    // of the form): read again once the summary shows.
    _configuration = appLocator<SyncManager>()
        .configurationChanged
        .listen((_) => reloadWhenShown(_readConfigurationAgain));
  }

  /// The form's places and its latest version, read again after a sync
  /// run: a place taken away no longer shows, empty, with its "+"; a new
  /// one shows.
  void _readConfigurationAgain() {
    _formPlaces = null;
    ref.invalidate(formTemplateProvider(formId: widget.formId));
    _reload();
  }

  @override
  void dispose() {
    _changes?.cancel();
    _configuration?.cancel();
    _vertical.dispose();
    _horizontal.dispose();
    _searchText.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final form = _form;
    if (form == null) return;
    if (_loading) {
      _stale = true;
      return;
    }
    _loading = true;
    try {
      do {
        _stale = false;
        final source = await _read(form);
        if (!mounted) return;
        setState(() {
          _source = source;
          _error = null;
        });
      } while (_stale && mounted);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      _loading = false;
    }
  }

  Future<SummarySource> _read(FormTemplateModel form) async {
    final db = appLocator<AppDatabase>();
    final layout = SummaryLayout.of(form);
    final input = await readSummaryInput(db,
        activityId: widget.activityId, formId: form.id, layout: layout);
    final facts = await runSummaryPass(input);
    final formPlaces = _formPlaces ??= await readFormPlaces(db,
        activityId: widget.activityId, formId: form.id);

    final labels = await readSummaryLabels(db,
        activityId: widget.activityId,
        formId: form.id,
        layout: layout,
        facts: facts,
        formPlaces: formPlaces);
    return SummarySource(layout: layout, facts: facts, labels: labels);
  }

  SummaryFilter get _filter => SummaryFilter(
        states: _choices.states,
        keyValues: _choices.keyValues.unlock,
      );

  @override
  Widget build(BuildContext context) {
    final form = _form;
    final formLabel = form == null
        ? ''
        : getItemLocalString(form.label, defaultString: form.name);
    // Back closes an open search before the screen.
    return PopScope(
      canPop: !_searching,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _closeSearch();
      },
      child: Scaffold(
        appBar: _bar(context, formLabel),
        body: SafeArea(child: _body(context, formLabel)),
        // "+": a new record anywhere the form can be made, as the home's
        // card offers it; none where the form cannot be made.
        floatingActionButton: _canAdd
            ? FloatingActionButton(
                key: const ValueKey('summary-add'),
                tooltip: S.of(context).newRecord,
                onPressed: () => startNewRecord(context,
                    activityId: widget.activityId,
                    formId: widget.formId,
                    formLabel: formLabel),
                child: const Icon(Icons.add),
              )
            : null,
      ),
    );
  }

  /// A new record of the form can be made somewhere: the add rule gives
  /// it places ([readFormPlaces]).
  bool get _canAdd => _formPlaces?.isNotEmpty ?? false;

  /// The room the "+" takes at the screen's end corner: the pager's
  /// buttons stay clear of it, and the table scrolls its last row above it.
  static const _addRoom = 56 + 2 * kFloatingActionButtonMargin;

  /// The form's name; or, searching, the search field over it. Then the
  /// search's icon, the «العرض والتصفية» button with the number of filters
  /// that leave records out, and an ⓘ that says only this phone's records
  /// count.
  ///
  /// The name gets the width it needs before the icons: when it does not
  /// fit on one line beside the three, the search and the ⓘ go into one
  /// overflow menu (⋮), and the «العرض والتصفية» button, with its badge,
  /// stays. Under the name, what the summary covers ([_titleContext]); each
  /// line cut at its end, both whole on long-press ([ScreenTitle]).
  PreferredSizeWidget _bar(BuildContext context, String formLabel) {
    final s = S.of(context);
    final localizations = MaterialLocalizations.of(context);
    final source = _source;
    final hiding = _hidingFilters;
    final collapsed = !_searching && _barCollapses(context, formLabel);
    // The server's `share` setting off hides «مشاركة».
    final share = appSettings.share;
    return AppBar(
      // As tall as the name over its context needs at the person's text
      // size, up to the bar's own clamp; searching too, so the bar keeps
      // its height.
      toolbarHeight: ScreenTitle.barHeight(context),
      title: _searching
          ? TextField(
              key: const ValueKey('summary-search'),
              controller: _searchText,
              focusNode: _searchFocus,
              autofocus: true,
              decoration: InputDecoration(
                hintText: s.search,
                border: InputBorder.none,
                suffixIcon: IconButton(
                  key: const ValueKey('summary-search-clear'),
                  tooltip: localizations.clearButtonTooltip,
                  icon: const Icon(Icons.close),
                  onPressed: _closeSearch,
                ),
              ),
              textInputAction: TextInputAction.search,
              onChanged: _setSearch,
            )
          : switch (_titleContext(source)) {
              final about => ScreenTitle(
                  title: formLabel,
                  subtitle: about,
                  subtitlePlace: _titlePlace(source),
                  tooltip: [
                    '${s.summary} · $formLabel',
                    if (about != null) about,
                  ].join('\n'),
                ),
            },
      actions: [
        if (!_searching && !collapsed)
          IconButton(
            key: const ValueKey('summary-search-open'),
            tooltip: localizations.searchFieldLabel,
            icon: const Icon(Icons.search),
            onPressed: _openSearch,
          ),
        FilterButton(
          key: const ValueKey('summary-filters'),
          count: hiding,
          tooltip: s.summaryViewAndFilter,
          onPressed: source == null ? null : () => _openControls(source),
        ),
        if (!_searching && !collapsed && !share)
          const ThisPhoneOnlyButton(key: ValueKey('summary-this-phone')),
        // «مشاركة» and the ⓘ's note, labelled, in one menu: the bar keeps
        // three icons beside the form's name.
        if (collapsed || (share && !_searching))
          PopupMenuButton<VoidCallback>(
            key: const ValueKey('summary-more'),
            tooltip: localizations.showMenuTooltip,
            onSelected: (action) => action(),
            // The lines act in the screen's context: the menu's is gone
            // once a line is chosen.
            itemBuilder: (_) => [
              if (collapsed)
                PopupMenuItem(
                  key: const ValueKey('summary-search-open'),
                  value: _openSearch,
                  child: ListTile(
                    leading: const Icon(Icons.search),
                    title: Text(localizations.searchFieldLabel),
                  ),
                ),
              if (share)
                shareMenuItem(context,
                    key: const ValueKey('summary-share'),
                    onShare: () => _share(formLabel),
                    enabled: source != null),
              thisPhoneOnlyMenuItem(context,
                  key: const ValueKey('summary-this-phone')),
            ],
          ),
      ],
    );
  }

  void _openSearch() => setState(() => _searching = true);

  /// The place a filter keeps, which [_titleContext] starts with; null when
  /// none is kept.
  ({String name, String? code})? _titlePlace(SummarySource? source) {
    final key = source?.keyOf(SummaryKey.orgUnit.id);
    final valueId = _choices.keyValues[SummaryKey.orgUnit.id];
    if (source == null || key == null || valueId == null) return null;
    final value = _valueOf(source, key, valueId);
    return switch (value.placeName) {
      final name? when !value.isNone => (name: name, code: value.code),
      _ => null,
    };
  }

  /// What the summary covers, under its title: the place a filter keeps,
  /// else «كل الأماكن»; the day a filter keeps; the states kept; each other
  /// value filter. Null before the records are read. The day, and each
  /// filter's key and value, are isolated: joined bare, two Latin labels in
  /// Arabic read as one run, its first label at the far end (an Arabic
  /// one in English alike). The place stays as written, at the line's
  /// start, where the title finds it to draw it as a place
  /// ([ScreenTitle.subtitlePlace]); its code is isolated there.
  String? _titleContext(SummarySource? source) {
    if (source == null) return null;
    final s = S.of(context);
    final keyValues = _choices.keyValues;
    String? kept(SummaryKey key) => switch (keyValues[key.id]) {
          final valueId? when source.keyOf(key.id) != null =>
            _shownValue(_valueOf(source, source.keyOf(key.id)!, valueId)),
          _ => null,
        };
    return [
      kept(SummaryKey.orgUnit) ?? s.allPlaces,
      if (kept(SummaryKey.entryDay) case final day?) _isolated(day),
      if (_choices.states.isNotEmpty) _statesLabel(_choices.states),
      for (final MapEntry(key: keyId, value: valueId) in keyValues.entries)
        if (keyId != SummaryKey.orgUnit.id && keyId != SummaryKey.entryDay.id)
          if (source.keyOf(keyId) case final key?)
            '${_isolated(_keyLabel(key))}: '
                '${_isolated(_shownValue(_valueOf(source, key, valueId)))}',
    ].join(' · ');
  }

  /// [value] in a line of text a screen shows: a place by its name, then
  /// its code; any other value by its label.
  String _shownValue(GroupValue value) => switch (value.placeName) {
        final name? when !value.isNone =>
          placeShownOf(name: name, code: value.code),
        _ => _valueLabel(value),
      };

  /// Shares what the summary shows, in the format the person picks
  /// ([shareRecords]).
  Future<void> _share(String formLabel) =>
      shareRecords(context, () => _exportShown(formLabel));

  /// What the summary shows ([RecordExport]): its rows and totals, in its
  /// columns, the states counted one column each, with its grouping,
  /// filters and search applied, every page; and a short text of its
  /// totals. A cell the screen leaves blank ([summaryNoValue]) is blank, a
  /// 0 is 0. Grouped by two keys, one column a key, as a spreadsheet's
  /// tabular form: each level-1 group's header line becomes its subtotal
  /// line, «{group} · الإجمالي», over its lines, which name both values;
  /// folded or not, as the fold is only the screen's; a form's empty
  /// place, with no lines, its own line. Null before the
  /// records are read, or once the screen is gone.
  Future<RecordExport?> _exportShown(String formLabel) async {
    final source = _source;
    if (source == null) return null;
    final s = S.of(context);
    final keys = _choices.keysIn(source);
    final groupBy = keys.groupBy;
    final thenBy = keys.thenBy;
    final shown = _shownFor(source, keys);
    final summary = shown.summary;
    final columns = [
      for (final column in _columnsFor(source, keys))
        if (column.id != SummaryColumn.notSent) column,
    ];
    const states = InstanceSyncStatus.displayOrder;
    String cell(_Column column, SummaryRow row) {
      final text = _cellText(column, row, totals: false);
      return text == null || text == summaryNoValue ? '' : text;
    }

    List<String> line(SummaryRow row, List<String> titles) => [
          ...titles,
          for (final column in columns.skip(1)) cell(column, row),
          for (final state in states) '${row.states[state] ?? 0}',
        ];
    final activities = await readActivities(appLocator<AppDatabase>());
    if (!mounted) return null;
    final activity = activities
            .firstWhereOrNull((a) => a.id == widget.activityId)
            ?.displayLabel ??
        '';
    final teams = {
      for (final row in shown.rows)
        for (final assignment in row.assignments)
          if (source.labels.places[assignment] case final place?)
            place.teamLabel,
    }.toList()
      ..sort();
    final localizations = MaterialLocalizations.of(context);
    // Each value filter's key and value isolated, as under the title: the
    // header joins them into one line, as its grouping line does.
    final filters = [
      if (_choices.states.isNotEmpty)
        '${s.status}: ${_statesLabel(_choices.states)}',
      for (final MapEntry(key: keyId, value: valueId)
          in _choices.keyValues.entries)
        if (source.keyOf(keyId) case final key?)
          '${_isolated(_keyLabel(key))}: '
              '${_isolated(_valueLabel(_valueOf(source, key, valueId)))}',
      if (_choices.search.isNotEmpty)
        '${localizations.searchFieldLabel}: ${_choices.search}',
    ];
    final at = (widget.now ?? DateTime.now)();
    final totals = summary.totals;
    // Each heading is a cell of its own: no isolates. The short text joins
    // its labels into one line and keeps them.
    final headings = [
      if (thenBy != null) ...[_keyLabel(groupBy), _keyLabel(thenBy)],
      for (final (index, column) in columns.indexed)
        if (index > 0 || thenBy == null) column.label,
      for (final state in states) recordStateWord(state),
    ].map(_unisolated).toList();
    if (!mounted) return null;
    return RecordExport(
      name: exportName(formLabel, at),
      header: exportHeader(
        form: formLabel,
        activity: activity,
        teams: teams,
        at: at,
        grouping: thenBy == null
            ? _keyLabel(groupBy)
            : s.summaryKeysPath(_keyLabel(groupBy), _keyLabel(thenBy)),
        filters: filters.isEmpty ? s.all : filters.join(' · '),
      ),
      headings: headings,
      rows: [
        line(totals, [
          s.summaryTotal(summary.groupCount),
          if (thenBy != null) '',
        ]),
        for (final SummaryGroup(line: header, :lines) in shown.groups)
          if (thenBy == null)
            line(header, [_valueLabel(header.group)])
          // A form's empty place has no lines to add up: its line, as the
          // screen shows it.
          else if (lines.isEmpty)
            line(header, [_valueLabel(header.group), ''])
          else ...[
            line(
                header, [s.summarySubtotalLine(_valueLabel(header.group)), '']),
            for (final child in lines)
              line(
                  child, [_valueLabel(header.group), _valueLabel(child.group)]),
          ],
      ],
      // The groups (a place's code, a value) are text; after them a count
      // or a sum is a number, a range or a share text.
      numberColumns: {
        for (var i = thenBy == null ? 1 : 2; i < headings.length; i++) i,
      },
      rightToLeft: Directionality.of(context) == TextDirection.rtl,
      text: exportText(
        form: formLabel,
        activity: activity,
        at: at,
        totals: [
          [
            for (final column in columns.skip(1))
              if (cell(column, totals) case final value when value.isNotEmpty)
                '${column.label}: $value',
          ].join(' · '),
          [
            for (final state in states)
              if (totals.states[state] case final count? when count > 0)
                '${recordStateWord(state)} $count',
          ].join(' · '),
        ].where((line) => line.isNotEmpty).toList(),
      ),
    );
  }

  /// Whether [name] does not fit on one line beside the back button and
  /// the bar's three icons, as the bar lays them out: its title then gets
  /// one icon's width more, the search and the ⓘ in one menu.
  bool _barCollapses(BuildContext context, String name) {
    if (name.isEmpty) return false;
    final theme = Theme.of(context);
    // The title's style over its context line ([ScreenTitle]).
    final style = theme.textTheme.titleMedium ?? const TextStyle();
    final back = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;
    final room = MediaQuery.sizeOf(context).width -
        (back ? kToolbarHeight : 0) -
        3 * kMinInteractiveDimension -
        2 * NavigationToolbar.kMiddleSpacing;
    final painter = TextPainter(
      text: TextSpan(text: name, style: style),
      textDirection: Directionality.of(context),
      // The bar draws its title at most 1.34 times as large.
      textScaler: MediaQuery.textScalerOf(context)
          .clamp(maxScaleFactor: _barTitleMaxScale),
      locale: Localizations.maybeLocaleOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width > room;
  }

  /// The filters that leave records out: the states and each value. The
  /// grouping and the sort leave none out; the search shows in the bar.
  int get _hidingFilters =>
      (_choices.states.isEmpty ? 0 : 1) + _choices.keyValues.length;

  /// A filter or a search narrows what the rows count: a row's 0 then
  /// says only that no record kept is there.
  bool get _narrowed =>
      _hidingFilters > 0 ||
      SearchFolding.queryTerms(_choices.search).isNotEmpty;

  void _sayNoRecordMatches() => ScaffoldMessenger.of(context)
    ..removeCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(S.of(context).summaryRowNoMatch)));

  void _setSearch(String text) => setState(() {
        _choices = _choices.copyWith(search: text);
        _page = 0;
      });

  /// Empties the search and closes its field.
  void _closeSearch() {
    _searchText.clear();
    setState(() {
      _searching = false;
      _choices = _choices.copyWith(search: '');
      _page = 0;
    });
  }

  /// Back to the defaults: grouped by place and sorted by it, every
  /// state, no value filter, no search, the group column fitted
  /// to its labels; and the form's kept grouping, sort and width forgotten.
  void _resetToDefaults() {
    _searchText.clear();
    setState(() {
      _choices = SummaryChoices.defaults;
      _searching = false;
      _groupWidthSet = null;
      _page = 0;
    });
    _preferences.clear(widget.formId);
  }

  Widget _body(BuildContext context, String formLabel) {
    final source = _source;
    if (source == null) {
      return Center(
        child: _error != null
            ? Text(S.of(context).summaryCouldNotLoad)
            : const CircularProgressIndicator(),
      );
    }
    final keys = _choices.keysIn(source);
    final keyIds = '${keys.groupBy.id}/${keys.thenBy?.id}';
    if (_foldedUnder != keyIds) {
      _foldedUnder = keyIds;
      _folded.clear();
    }
    final shown = _shownFor(source, keys);
    final summary = shown.summary;
    final groups = shown.groups;
    // Whole level-1 groups a page: a header line is on the page with its
    // lines.
    final (groups: pageGroups, :page, :pages) =
        summaryPage(groups, page: _page, perPage: _pageSize);
    final first = page * _pageSize;
    final pageLines =
        _linesOf(pageGroups, twoKeys: keys.thenBy != null, folded: _folded);
    return Column(
      children: [
        // Typing a search, the keyboard takes half a small phone: the line
        // and the search's notice step aside for the rows, and the badge
        // still counts what is left out. They slide away and back, the
        // table moving with them, never in one jump.
        AnimatedSize(
          key: const ValueKey('summary-above-table'),
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          alignment: AlignmentDirectional.topCenter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!_searchFocus.hasFocus)
                if (_activeLine(context, source, keys) case final line?) line,
              _notices(context, source, summary),
            ],
          ),
        ),
        // The table keeps the app's small step under what is above it,
        // the bar's search included.
        verticalSpaceSmall,
        Expanded(
          child: _table(context, source, keys, summary, pageLines, formLabel),
        ),
        // The app's one pager, as under the records and the repeats; once
        // the level-1 groups outnumber the smallest page. It counts them.
        if (groups.length > _pageSizes.first)
          TablePagerView(
            key: const ValueKey('summary-pager'),
            first: first,
            perPage: _pageSize,
            total: groups.length,
            choices: _pageSizes,
            endInset: _canAdd ? _addRoom - 8 : 8,
            onFirst: () => _goToPage(0),
            onPrevious: () => _goToPage(page - 1),
            onNext: () => _goToPage(page + 1),
            onLast: () => _goToPage(pages - 1),
            onRowsPerPage: (size) => setState(() {
              // The page, at the new size, that holds the first row shown.
              _page = first ~/ size;
              _pageSize = size;
            }),
          ),
      ],
    );
  }

  /// The summary and its sorted level-1 groups for the current choices,
  /// built again only when the records or a choice changed. A sort orders
  /// the level-1 groups only; each group's lines keep their key's order.
  _Shown _shownFor(SummarySource source, _Keys keys) {
    final choices = (source, keys.groupBy.id, keys.thenBy?.id, _choices);
    final shown = _shown;
    if (shown != null && shown.choices == choices) return shown;
    summaryBuildsForTesting++;
    final summary = source.build(
        groupBy: keys.groupBy,
        thenBy: keys.thenBy,
        filter: _filter,
        search: _choices.search);
    final sort = _sortAmong(_columnsFor(source, keys));
    return _shown = _Shown(
      choices,
      summary,
      sortSummaryGroups(summary.groups, sort.column, ascending: sort.ascending),
    );
  }

  /// The sort the table shows among its [columns]: the one chosen, or the
  /// group's, ascending, when the chosen column is not among them (a
  /// number split by the choice level 2 now groups by, or no longer): the
  /// lines are never ordered by a column the table does not show, which
  /// would show no arrow. The chosen sort is kept for when it shows again.
  ({SummaryColumn column, bool ascending}) _sortAmong(List<_Column> columns) =>
      columns.any((column) => column.id == _choices.sortColumn)
          ? (column: _choices.sortColumn, ascending: _choices.ascending)
          : (column: SummaryColumn.group, ascending: true);

  /// The table's lines for [groups], in order: with one key, each group's
  /// line; with two, each group's header line, then its lines unless the
  /// group is [folded].
  static List<_Line> _linesOf(List<SummaryGroup> groups,
          {required bool twoKeys, Set<String> folded = const {}}) =>
      [
        for (final group in groups)
          if (!twoKeys)
            _Line(group.line)
          else ...[
            _Line(group.line,
                kind: _LineKind.header, foldable: group.lines.isNotEmpty),
            if (!folded.contains(group.line.group.id))
              for (final line in group.lines)
                _Line(line, kind: _LineKind.child, parent: group.line),
          ],
      ];

  /// The level-1 groups folded, by their values' ids: their lines hidden
  /// under their header lines. Never kept; a change of the keys unfolds
  /// them all.
  final _folded = <String>{};

  /// The keys the folds were made under.
  String? _foldedUnder;

  void _toggleFold(String group) => setState(() {
        if (!_folded.remove(group)) _folded.add(group);
      });

  void _goToPage(int page) {
    setState(() => _page = page);
    if (_vertical.hasClients) _vertical.jumpTo(0);
  }

  String _keyLabel(SummaryKey key) => switch (key.kind) {
        SummaryKeyKind.orgUnit => S.of(context).place,
        SummaryKeyKind.team => S.of(context).team,
        SummaryKeyKind.entryDay => S.of(context).entryDay,
        SummaryKeyKind.field => key.label,
      };

  String _valueLabel(GroupValue value) =>
      value.isNone ? S.of(context).noValue : value.label;

  /// [message] naming [value]: a place as [PlaceLabel] shows it (its name,
  /// its code after it), any other value as its label.
  Widget _valueText(String Function(String value) message, GroupValue value) {
    final name = value.placeName;
    if (name == null || value.isNone) return Text(message(_valueLabel(value)));
    return PlaceInText(message: message, name: name, code: value.code);
  }

  /// What the state filter keeps: all; all but the states left out, when
  /// fewer are left out than kept; or the states kept.
  String _statesLabel(ISet<InstanceSyncStatus> states) {
    if (states.isEmpty) return S.of(context).all;
    final kept = [
      for (final state in InstanceSyncStatus.displayOrder)
        if (states.contains(state)) state,
    ];
    final left = [
      for (final state in InstanceSyncStatus.displayOrder)
        if (!states.contains(state)) state,
    ];
    String names(List<InstanceSyncStatus> list) =>
        list.map(recordStateWord).join(' · ');
    return left.length < kept.length
        ? S.of(context).summaryAllBut(names(left))
        : names(kept);
  }

  /// The value [valueId] of [key] among the records; itself when none holds
  /// it any longer.
  GroupValue _valueOf(SummarySource source, SummaryKey key, String valueId) =>
      source
          .valuesOf(key)
          .firstWhere((v) => v.id == valueId,
              orElse: () =>
                  KeyValueCount(GroupValue(id: valueId, label: valueId), 0))
          .value;

  /// The choices off their defaults, one removable chip each, in a line
  /// that scrolls sideways; none when every choice is at its default. The
  /// chips that leave records out come first (the states, the values), so
  /// a phone shows them before the grouping, which comes back on every
  /// opening. «إعادة الضبط» stays at the line's end, outside the scroll,
  /// always whole. A chip opens the sheet; its ✕ puts that choice back to
  /// its default. The search shows in the bar instead, the sort on the
  /// table's header (a tap there sorts), and the column's width on the
  /// table.
  Widget? _activeLine(BuildContext context, SummarySource source, _Keys keys) {
    final groupBy = keys.groupBy;
    final s = S.of(context);
    final choices = _choices;
    final defaults = SummaryChoices.defaults;
    InputChip chip(String key, Widget label, VoidCallback onDeleted) =>
        InputChip(
          key: ValueKey(key),
          label: label,
          deleteIcon: const Icon(Icons.close, size: 18),
          onPressed: () => _openControls(source),
          onDeleted: onDeleted,
        );
    final chips = [
      // What leaves records out.
      if (choices.states.isNotEmpty)
        chip(
            'summary-chip-states',
            Text('${s.status}: ${_statesLabel(choices.states)}'),
            () => _setFilters(choices.copyWith(states: const ISetConst({})))),
      for (final MapEntry(key: keyId, value: valueId)
          in choices.keyValues.entries)
        if (source.keyOf(keyId) case final key?)
          chip(
              'summary-chip-value-$keyId',
              _valueText((value) => '${_keyLabel(key)}: $value',
                  _valueOf(source, key, valueId)),
              () => _setFilters(choices.copyWith(
                  keyValues: choices.keyValues.remove(keyId)))),
      // How the rows are laid out, when it is not the form's default: no
      // record left out. One chip for both levels; its ✕ opens the
      // default, its parts change in the sheet.
      if (keys.thenBy case final level2?)
        chip(
            'summary-chip-group',
            Text(s.summaryViewChip(_keyLabel(groupBy), _keyLabel(level2))),
            () => _setLayout(defaults))
      else if (groupBy.id != defaults.groupBy)
        chip('summary-chip-group', Text('${s.groupBy}: ${_keyLabel(groupBy)}'),
            () => _setLayout(defaults)),
    ];
    if (chips.isEmpty) return null;
    return Padding(
      key: const ValueKey('summary-active-line'),
      padding: const EdgeInsetsDirectional.fromSTEB(0, 4, 4, 0),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsetsDirectional.fromSTEB(8, 0, 6, 0),
              child: Row(
                children: [
                  for (final (index, chip) in chips.indexed) ...[
                    if (index > 0) const SizedBox(width: 6),
                    chip,
                  ],
                ],
              ),
            ),
          ),
          TextButton(
            key: const ValueKey('summary-reset'),
            onPressed: _resetToDefaults,
            child: Text(s.reset),
          ),
        ],
      ),
    );
  }

  /// Sets what leaves records out: the states and the values.
  void _setFilters(SummaryChoices chosen) => setState(() {
        _choices = _choices.copyWith(
            states: chosen.states, keyValues: chosen.keyValues);
        _page = 0;
      });

  /// Sets the grouping (its two levels) and the sort, each kept per form
  /// when it changes; a level 2 removed is forgotten.
  void _setLayout(SummaryChoices chosen) {
    final before = _choices;
    setState(() {
      _choices = _choices
          .copyWith(
              groupBy: chosen.groupBy,
              sortColumn: chosen.sortColumn,
              ascending: chosen.ascending)
          .withThenBy(chosen.thenBy);
      _page = 0;
    });
    if (chosen.groupBy != before.groupBy) {
      _preferences.setGroupBy(widget.formId, chosen.groupBy);
    }
    if (chosen.thenBy != before.thenBy) {
      _preferences.setThenBy(widget.formId, chosen.thenBy);
    }
    if (chosen.sortColumn != before.sortColumn ||
        chosen.ascending != before.ascending) {
      _preferences.setSort(widget.formId, chosen.sortColumn, chosen.ascending);
    }
  }

  Widget _notices(
      BuildContext context, SummarySource source, FormSummary summary) {
    final s = S.of(context);
    final theme = Theme.of(context);
    Widget notice(IconData icon, String text, {Color? color}) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          child: Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(text,
                    style: theme.textTheme.bodySmall?.copyWith(color: color)),
              ),
            ],
          ),
        );
    final warning = theme.colorScheme.error;
    final muted = theme.colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (source.layout.values.isEmpty && source.layout.keys.isEmpty)
          notice(Icons.sync_problem, s.summaryNoMarkedFields, color: warning),
        if (summary.totals.unreadable > 0)
          notice(Icons.error_outline,
              s.summaryUnreadable(summary.totals.unreadable),
              color: warning),
        // The totals are the rows shown, not every record kept. Typing, it
        // steps aside with the line: at a large text size its two lines
        // would push the rows out from over the keyboard.
        if (SearchFolding.queryTerms(_choices.search).isNotEmpty &&
            !_searchFocus.hasFocus)
          notice(Icons.search, s.summarySearchTotals),
        if (summary.totals.lacksColumns > 0)
          notice(Icons.history,
              s.summaryOlderVersions(summary.totals.lacksColumns),
              color: warning),
        // Whenever a cell is held back, whatever the keys, and though the
        // cells are off the screen: why, one clause per field.
        if (_heldBackNotice(source, summary) case final held?)
          KeyedSubtree(
            key: const ValueKey('summary-held-back'),
            child: notice(Icons.info_outline, held, color: muted),
          ),
        // A declaration the summary cannot apply holds its number back in
        // every cell: the form's setting is to be fixed, never ignored.
        if (source.layout.failSafe case final numbers when numbers.isNotEmpty)
          KeyedSubtree(
            key: const ValueKey('summary-setting-incomplete'),
            child: notice(
                Icons.warning_amber_outlined,
                s.summarySettingIncomplete(numbers
                    .map((v) => _isolated(v.label))
                    .join(s.listSeparator)),
                color: muted),
          ),
        // Filters or a search that keep no record: what happened, last
        // above the table, whose headers and totals line stay; the chips'
        // «إعادة الضبط» undoes it.
        if (_narrowed && summary.totals.records == 0)
          Padding(
            key: const ValueKey('summary-no-record-matches'),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: Text(s.summaryNoRecordMatches,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
          ),
      ],
    );
  }

  /// The held-back notice: for each field a sum is held back across in
  /// some line, «لا يُجمع عبر «{field}»: {numbers}», joined by «؛»; null
  /// when nothing is held back across a field. Each number's label is
  /// isolated, as is each label of the incomplete-setting notice's list:
  /// a list isolated whole reads in its first label's direction, so a
  /// Latin label first in Arabic put it at the list's far end.
  String? _heldBackNotice(SummarySource source, FormSummary summary) {
    final held = summary.heldBack;
    if (held.isEmpty) return null;
    final s = S.of(context);
    final labels = _acrossLabels(source.layout);
    final numbers = {for (final v in source.layout.values) v.path: v.label};
    return [
      for (final MapEntry(key: field, value: paths) in held.entries)
        s.summaryNotAddedUpAcross(
            labels[field] ?? field,
            paths
                .map((path) => _isolated(numbers[path] ?? path))
                .join(s.listSeparator)),
    ].join(s.summaryClauseSeparator);
  }

  /// The labels of the fields the numbers are not added across, by their
  /// paths: those a number's `summaryNotAddedAcross` names, and the choice
  /// a record-level split names, which a sum is held back across where it
  /// is a key.
  static Map<String, String> _acrossLabels(SummaryLayout layout) => {
        for (final value in layout.values) ...{
          for (final field in value.notAddedAcross) field.path: field.label,
          if (value.splitField case final split?) split.path: split.label,
        },
      };

  /// The marker of a sum [row] holds back in [column]; null when its cell
  /// shows a value, or «—».
  static HeldBack? _heldBackIn(_Column column, SummaryRow row) {
    if (column.id.kind != 'value' || row.isEmpty) return null;
    return switch (row.values[column.id.path]) {
      final HeldBack marker => marker,
      final SplitSumsHeldBack split => split.heldBack[column.id.choice ?? ''],
      _ => null,
    };
  }

  /// Why [marker] holds back the sum of [column]'s number: a clause per
  /// field it mixes, as the notice says them; for the fail safe, the
  /// incomplete-setting notice's words.
  String _heldBackReason(
      SummarySource source, _Column column, HeldBack marker) {
    final s = S.of(context);
    final number = source.layout.values
            .firstWhereOrNull((v) => v.path == column.id.path)
            ?.label ??
        column.label;
    if (marker.failsSafe) return s.summarySettingIncomplete(_isolated(number));
    final labels = _acrossLabels(source.layout);
    return [
      for (final field in marker.fields)
        s.summaryNotAddedUpAcross(labels[field] ?? field, _isolated(number)),
    ].join(s.summaryClauseSeparator);
  }

  /// The table's columns grouped by [keys], in order: what it shows and
  /// what it can be sorted by. The label column is headed by the keys,
  /// level 1 first, as «المكان / يوم العمل». In a header built of labels
  /// (the two keys', a number's split by a choice) each label is isolated
  /// (FSI … PDI), so that it reads in its own direction and the header in
  /// the screen's: a Latin label in Arabic, an Arabic one in English.
  List<_Column> _columnsFor(SummarySource source, _Keys keys) {
    final s = S.of(context);
    final layout = source.layout;
    final keyed = [keys.groupBy, if (keys.thenBy case final level2?) level2];
    return [
      _Column(
          SummaryColumn.group,
          keyed.length == 1
              ? _keyLabel(keyed.single)
              : keyed.map((key) => _isolated(_keyLabel(key))).join(' / ')),
      _Column(SummaryColumn.records, s.records),
      for (final repeat in layout.repeats)
        _Column(SummaryColumn.rows(repeat.path), repeat.label),
      for (final value in layout.values)
        // A number split by a choice: one column per choice, never added
        // across choices.
        if (source.splitChoices(value.path, keys: keyed) case final choices
            when choices.isNotEmpty)
          for (final choice in choices)
            _Column(SummaryColumn.value(value.path, choice: choice.id),
                '${_isolated(value.label)}: ${_isolated(_valueLabel(choice))}',
                kind: value.kind, option: choice)
        else
          _Column(SummaryColumn.value(value.path), value.label,
              kind: value.kind),
      // Each state's count beside its icon; sorted by the records not yet
      // sent.
      _Column(SummaryColumn.notSent, s.status),
    ];
  }

  Widget _table(
    BuildContext context,
    SummarySource source,
    _Keys keys,
    FormSummary summary,
    List<_Line> lines,
    String formLabel,
  ) {
    final s = S.of(context);
    final cs = Theme.of(context).colorScheme;
    final compact = ref.watch(tableAppearanceControllerProvider).compact;
    final columns = _columnsFor(source, keys);
    final cellWidth = compact ? 72.0 : 84.0;
    final columnSpacing = compact ? 12.0 : 16.0;
    final horizontalMargin = compact ? 8.0 : 12.0;
    // The style the table draws its cells in, set on it below, so the state
    // column is measured in the text it shows.
    final cellStyle = DataTableTheme.of(context).dataTextStyle ??
        Theme.of(context).textTheme.bodyMedium!;
    final widths = _textWidths(context, cellStyle);
    // The headers' style, as the table draws them.
    final headerStyle = DataTableTheme.of(context).headingTextStyle ??
        Theme.of(context).textTheme.titleSmall!;
    final headers = _headerWidths(context, headerStyle);
    String titleOf(SummaryRow row, {required bool totals}) =>
        totals ? s.summaryTotal(summary.groupCount) : _valueLabel(row.group);
    final sort = _sortAmong(columns);
    final sortIndex = columns.indexWhere((c) => c.id == sort.column);
    final totalsColor = summaryTotalsColor(cs);
    // The totals row's shade and the line over it, in place of a row's
    // divider.
    final totalsDecoration = BoxDecoration(
      color: totalsColor,
      border: Border(
        top: Divider.createBorderSide(context,
            width: Theme.of(context).dataTableTheme.dividerThickness ?? 1.0),
      ),
    );
    // A header line's tint and the line over it.
    final headerDecoration = BoxDecoration(
      color: cs.surfaceContainerHigh,
      border: Border(
        top: Divider.createBorderSide(context,
            width: Theme.of(context).dataTableTheme.dividerThickness ?? 1.0),
      ),
    );
    // The table's lines: the totals, pinned under the header, then the
    // page's lines.
    final totalsLine = _Line(summary.totals);
    _Line lineAt(int index) => index == 0 ? totalsLine : lines[index - 1];
    // With two keys, every label after the chevron's room, so the labels
    // align; a level-2 line's indented too (16 dp at any text size).
    final twoKeys = keys.thenBy != null;
    double leadOf(_Line line) =>
        (twoKeys ? _chevronWidth : 0) +
        (line.kind == _LineKind.child ? _indent : 0);
    // A header line's group as its chevron names it.
    String groupNamed(SummaryRow row) => switch (row.group.placeName) {
          final name? => placeShownOf(name: name, code: row.group.code),
          _ => _valueLabel(row.group),
        };
    String foldLabel(SummaryRow row) => _folded.contains(row.group.id)
        ? s.summaryUnfold(groupNamed(row))
        : s.summaryFold(groupNamed(row));

    // A tap opens the records behind what was tapped: a split cell its
    // option's, any other cell and the label its line's (the totals line's:
    // every record kept). A cell showing «—» opens nothing; a held-back
    // cell opens its records. A form's empty place, which has no record,
    // starts a record there from any of its cells (the totals line of no
    // record does nothing: the bar's "+" adds anywhere). Under a filter or
    // a search a line without a record kept may hold records left out: its
    // 0 says nothing of the place, and a tap says so.
    VoidCallback? onCellTap(int index, int columnIndex) {
      final totals = index == 0;
      final line = lineAt(index);
      final row = line.row;
      if (row.isEmpty) {
        final (addRow, addKey) = _addScope(line, keys);
        return totals
            ? null
            : _narrowed
                ? _sayNoRecordMatches
                : () => _add(context, addRow, addKey, totals: false);
      }
      final title = titleOf(row, totals: totals);
      final column = columns[columnIndex];
      if (column.id.kind == 'value' &&
          _cellText(column, row, totals: totals) == summaryNoValue) {
        return null;
      }
      // A split cell's records are looked for on its tap: as cells are
      // built, the totals line's would go through every record each time.
      // A cell with none to open shows «—», which takes no tap above.
      if (column.id
          case SummaryColumn(kind: 'value', :final path?, :final choice?)) {
        final option = column.option;
        return () {
          splitRecordSearchesForTesting++;
          _open(source, line, keys,
              title: title,
              totals: totals,
              recordIds: source.splitRecordIds(row, path, choice),
              option: option == null ? null : _valueLabel(option));
        };
      }
      return () => _open(source, line, keys, title: title, totals: totals);
    }

    // A row as a screen reader says it, one node a row ([LazyTable]): its
    // place or group, then each column's header and value; the states by
    // name and count, or the 0 the row shows.
    String rowLabel(int index) {
      final totals = index == 0;
      final line = lineAt(index);
      final row = line.row;
      String spoken(SummaryRow row) => switch (row.group.placeName) {
            final name? => placeSpokenOf(name: name, code: row.group.code),
            _ => titleOf(row, totals: false),
          };
      String states() => row.records == 0
          ? '0'
          : [
              for (final state in InstanceSyncStatus.displayOrder)
                if (row.states[state] case final count? when count > 0)
                  '${recordStateWord(state)} $count',
            ].join(', ');
      return [
        // Its path: a level-2 line's group, then its own value.
        if (totals)
          titleOf(row, totals: true)
        else
          [
            if (line.parent case final parent?) spoken(parent),
            spoken(row),
          ].join(' · '),
        for (final column in columns.skip(1))
          switch (_heldBackIn(column, row)) {
            final marker? => '${column.label}: ${s.summaryNotAddedUp}, '
                '${_heldBackReason(source, column, marker)}',
            null =>
              '${column.label}: ${_cellText(column, row, totals: totals) ?? states()}',
          },
      ].join(', ');
    }

    Widget cellAt(int index, int columnIndex) {
      final totals = index == 0;
      final line = lineAt(index);
      final row = line.row;
      final header = line.kind == _LineKind.header;
      final column = columns[columnIndex];
      if (column.id != SummaryColumn.group) {
        return _cell(source, column, row,
            totals: totals,
            header: header,
            background: totals
                ? totalsColor
                : header
                    ? cs.surfaceContainerHigh
                    : null);
      }
      final title = titleOf(row, totals: totals);
      final weight = totals
          ? FontWeight.bold
          : header
              ? FontWeight.w600
              : null;
      final label = switch (row.group.placeName) {
        final name? when !totals => PlaceLabel(
            name: name,
            code: row.group.code,
            layout: PlaceLabelLayout.twoLines,
            style: weight == null ? null : TextStyle(fontWeight: weight),
            background: header ? cs.surfaceContainerHigh : null,
          ),
        _ => Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: weight == null ? null : TextStyle(fontWeight: weight),
          ),
      };
      final key = totals
          ? const ValueKey('summary-totals')
          : ValueKey(switch (line.parent) {
              final parent? => 'summary-row-${parent.group.id}/${row.group.id}',
              null => 'summary-row-${row.group.id}',
            });
      final indent = line.kind == _LineKind.child ? _indent : 0.0;
      final labelled = Tooltip(
        key: twoKeys ? null : key,
        // A place's whole in the order the row shows it.
        message: switch (row.group.placeName) {
          final name? when !totals =>
            placeShownOf(name: name, code: row.group.code),
          _ => title,
        },
        // Two lines, then cut: the whole label on long-press. A place: its
        // name, then its code, smaller; the name cut first. A level-2
        // line's label indented.
        child: indent == 0
            ? label
            : Padding(
                padding: EdgeInsetsDirectional.only(start: indent),
                child: label,
              ),
      );
      if (!twoKeys) return labelled;
      // The chevron at the line's start, in the pinned column; its room on
      // every other line.
      return Row(
        key: key,
        children: [
          SizedBox(
            width: _chevronWidth,
            child: line.foldable
                ? _FoldChevron(
                    folded: _folded.contains(row.group.id),
                    tooltip: foldLabel(row),
                    onPressed: () => _toggleFold(row.group.id),
                  )
                : null,
          ),
          Expanded(child: labelled),
        ],
      );
    }

    return LayoutBuilder(builder: (context, constraints) {
      // The group column fits its widest label of the page and the totals
      // row, on one line, up to about 45 % of the screen; a longer label
      // takes two lines. It is padded by the margin at its start (which the
      // table adds to its width) and half the column spacing at its end.
      final groupMax = math.max(_groupMinWidth,
          constraints.maxWidth * _groupMaxShare - horizontalMargin);
      // Each label with what leads it (the chevron's room with two keys,
      // the totals' too, and a level-2 line's indent), in its line's
      // weight.
      final labels = [
        widths.sizeOf(titleOf(summary.totals, totals: true),
            weight: FontWeight.bold),
        for (final line in lines)
          widths.sizeOf(titleOf(line.row, totals: false),
              weight: line.kind == _LineKind.header ? FontWeight.w600 : null),
      ];
      final leads = [
        leadOf(totalsLine),
        for (final line in lines) leadOf(line),
      ];
      final widest = [
        for (final (i, size) in labels.indexed) size.width + leads[i],
      ].reduce(math.max);
      final labelLine =
          labels.map((size) => size.height).reduce(math.max).ceilToDouble();
      final fittedWidth = (widest + columnSpacing / 2 + 1)
          .clamp(_groupMinWidth, groupMax)
          .ceilToDouble();
      // The person may drag the column to three quarters of the screen, but
      // not so wide that the states no longer fit beside it, nor so wide
      // that the header and the totals row take more than half the table:
      // fewer states a line make every row as tall as the totals' states
      // (N3, at a large text size). Never narrower than it fits.
      final metrics =
          _StateCounts.measure(context, summary.totals, style: cellStyle);
      // The header's height on two lines: 8 dp around its text, at least
      // the table's 48.
      final headerLine = headers.sizeOf('Agعـ').height;
      final twoLineHeading =
          math.max(_headingRowHeight, (2 * headerLine + 8).ceilToDouble());
      double besideStates(int perLine) =>
          constraints.maxWidth -
          2 * horizontalMargin -
          columnSpacing / 2 -
          _StateCounts.sizeFor(metrics, perLine).width;
      final mostPerLine = _StateCounts.mostPerLine(metrics);
      var perLineAtWidest = mostPerLine;
      for (var perLine = 1; perLine <= mostPerLine; perLine++) {
        final rowHeight = _StateCounts.sizeFor(metrics, perLine).height +
            2 * _StateCounts.rowPadding;
        if (!constraints.maxHeight.isFinite ||
            twoLineHeading + rowHeight <= constraints.maxHeight / 2) {
          perLineAtWidest = perLine;
          break;
        }
      }
      final groupDragMax = math.max(
          math.max(_groupMinWidth, fittedWidth),
          math.min(constraints.maxWidth * _groupDragMaxShare - horizontalMargin,
              besideStates(perLineAtWidest)));
      final groupWidth =
          _groupWidthSet?.clamp(_groupMinWidth, groupDragMax) ?? fittedWidth;
      final labelWidth = groupWidth - columnSpacing / 2;
      final twoLines = widest > labelWidth;

      // The state column, the last, is padded by half the column spacing at
      // its start and by the margin at its end; it fits beside the pinned
      // group column, so all of it shows once scrolled to.
      final states = _StateCounts.layoutFor(
        metrics,
        maxWidth: constraints.maxWidth -
            (groupWidth + horizontalMargin) -
            columnSpacing / 2 -
            horizontalMargin,
      );
      final stateWidth = math.max(states.width + columnSpacing / 2, cellWidth);

      // Every other column as wide as its widest number of the page and the
      // totals row, padded by half the column spacing on each side: no
      // number is cut.
      double widthOf(_Column column) {
        var widest = 0.0;
        for (final (row, weight) in [
          (summary.totals, FontWeight.bold),
          for (final line in lines)
            (
              line.row,
              line.kind == _LineKind.header ? FontWeight.w600 : null,
            ),
        ]) {
          final text =
              _cellText(column, row, totals: weight == FontWeight.bold);
          if (text != null) {
            widest = math.max(widest, widths.of(text, weight: weight));
          }
        }
        return math.max(cellWidth, (widest + columnSpacing + 2).ceilToDouble());
      }

      // A header's room beside its sort arrow (16 dp and 2): the group
      // column and the last are padded by half the column spacing inside
      // their width (the margin is outside it), the others by all of it.
      final last = columns.length - 1;
      double headerPadding(int index) =>
          (index == 0 || index == last ? columnSpacing / 2 : columnSpacing) +
          18;

      // Each data column's content minimum: its widest value, and its
      // header on up to two lines; and the width that puts its header on
      // one line.
      final minimums = <double>[];
      final oneLine = <double>[];
      for (final (index, column) in columns.indexed.skip(1)) {
        final values =
            column.id == SummaryColumn.notSent ? stateWidth : widthOf(column);
        final padding = headerPadding(index) + 1;
        final minimum = math.max(values,
            (headers.linesWidth(column.label, 2) + padding).ceilToDouble());
        minimums.add(minimum);
        oneLine.add(math.max(minimum,
            (headers.sizeOf(column.label).width + padding).ceilToDouble()));
      }
      // The usual data grid's rule: when the minimums and the pinned group
      // column, as fitted or dragged, fit the screen, the data columns
      // share the rest (first toward their headers on one line, then by
      // their widths), each up to its maximum, so that on a wide screen a
      // value stays near its row's label; when they do not, they keep
      // their minimums and scroll sideways under the pinned column.
      final room = constraints.maxWidth - 2 * horizontalMargin - groupWidth;
      final shared = _shareWidth(
          minimums,
          oneLine,
          [for (final minimum in minimums) summaryColumnMaxWidth(minimum)],
          constraints.maxWidth.isFinite ? room : 0);
      // Wider than the screen, the screen's edge cuts a column at the
      // scroll's start (the edge rule), the last column with the margin
      // at the table's end; beside the pinned column as fitted or dragged.
      final dataWidths = constraints.maxWidth.isFinite && shared.isNotEmpty
          ? (summaryCutAtEdge(
              [
                ...shared.take(shared.length - 1),
                shared.last + horizontalMargin
              ],
              constraints.maxWidth - groupWidth - horizontalMargin,
            )..last -= horizontalMargin)
          : shared;
      final columnWidths = [groupWidth, ...dataWidths];
      // A header that does not fit on one line takes two, and the header
      // row grows for them.
      final twoLineHeaders = [
        for (final (index, column) in columns.indexed)
          headers.sizeOf(column.label).width >
              columnWidths[index] - headerPadding(index),
      ].any((wraps) => wraps);
      final headingHeight = twoLineHeaders ? twoLineHeading : _headingRowHeight;
      // Every column fixed, and the margins at both ends.
      final tableWidth = columnWidths.sum + 2 * horizontalMargin;
      _revealSortOnOpening(sortIndex, dataWidths,
          visible: math.min(constraints.maxWidth, tableWidth) -
              2 * horizontalMargin -
              groupWidth,
          margin: horizontalMargin);
      final table = LazyTable(
        bottomPadding: _canAdd ? _addRoom : 0,
        verticalController: _vertical,
        horizontalController: _horizontal,
        pinnedColumnCount: 1,
        // The totals, under the header.
        pinnedRowCount: 1,
        pinnedColumnsColor: cs.surfaceContainer,
        cornerColor: cs.primaryContainer.withValues(alpha: 0.7),
        columnSpacing: columnSpacing,
        horizontalMargin: horizontalMargin,
        dataTextStyle: cellStyle,
        // Every row as tall as the totals' states need, which are the most,
        // and as two lines of a label when one takes two.
        rowHeight: [
          compact ? 40.0 : 48.0,
          states.height + 2 * _StateCounts.rowPadding,
          if (twoLines) 2 * labelLine + 2 * _StateCounts.rowPadding,
        ].reduce(math.max),
        headingRowHeight: headingHeight,
        sortColumnIndex: sortIndex,
        sortAscending: sort.ascending,
        columns: [
          for (final (index, column) in columns.indexed)
            LazyTableColumn(
              label: TableHeaderLabel(label: column.label, maxLines: 2),
              tooltip: column.label,
              // Its whole width: the first and the last column with the
              // margin at the table's edge.
              width: columnWidths[index] +
                  (index == 0 || index == last ? horizontalMargin : 0),
              onSort: (ascending) {
                setState(() {
                  _choices = _choices.copyWith(
                    ascending: column.id == sort.column ? ascending : true,
                    sortColumn: column.id,
                  );
                  _page = 0;
                });
                _preferences.setSort(
                    widget.formId, _choices.sortColumn, _choices.ascending);
              },
            ),
        ],
        rowCount: 1 + lines.length,
        cellBuilder: (_, row, column) => cellAt(row, column),
        onCellTap: onCellTap,
        rowSemanticsLabel: rowLabel,
        // A header line's fold, which its chevron offers a finger.
        rowSemanticsActions: (index) => switch (lineAt(index)) {
          _Line(foldable: true, :final row) => {
              CustomSemanticsAction(label: foldLabel(row)): () =>
                  _toggleFold(row.group.id),
            },
          _ => const {},
        },
        rowDecoration: (row) => row == 0
            ? totalsDecoration
            : lineAt(row).kind == _LineKind.header
                ? headerDecoration
                : null,
      );
      // The table is no wider than its columns, from the start edge
      // ([LazyTable]): any width the columns do not take, past their
      // maximums, stays after the last, never between the pinned column
      // and the data. The handle straddles the group column's end edge in
      // the header: the header of the pinned column does not scroll.
      return Stack(
        children: [
          table,
          PositionedDirectional(
            start: horizontalMargin + groupWidth - _ResizeHandle.width / 2,
            top: 0,
            width: _ResizeHandle.width,
            height: headingHeight,
            child: _ResizeHandle(
              onStart: () => _groupWidthSet ??= groupWidth,
              onDrag: (dx) => setState(() {
                // Toward the end edge widens: left in Arabic, right in
                // English.
                final towardEnd =
                    Directionality.of(context) == TextDirection.rtl ? -dx : dx;
                _groupWidthSet = ((_groupWidthSet ?? groupWidth) + towardEnd)
                    .clamp(_groupMinWidth, groupDragMax);
              }),
              onEnd: () =>
                  _preferences.setGroupWidth(widget.formId, _groupWidthSet),
              onReset: () {
                setState(() => _groupWidthSet = null);
                _preferences.setGroupWidth(widget.formId, null);
              },
            ),
          ),
        ],
      );
    });
  }

  /// The summary opened on a kept sort has shown its column.
  bool _sortRevealed = false;

  /// On opening, a kept sort on a column off the screen scrolls that
  /// column into view: its header's arrow is the only thing that says in
  /// what order the rows are. [dataWidths] are the scrolling columns',
  /// [visible] the room they get beside the pinned group column. The
  /// column comes first beside the pinned one: on a column's edge, where
  /// the table rests, and clear of its far edge's fade.
  void _revealSortOnOpening(int sortIndex, List<double> dataWidths,
      {required double visible, required double margin}) {
    if (_sortRevealed) return;
    _sortRevealed = true;
    if (sortIndex < 1) return;
    final end = dataWidths.take(sortIndex).sum + margin;
    if (end <= visible) return;
    final start = dataWidths.take(sortIndex - 1).sum;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_horizontal.hasClients) return;
      final position = _horizontal.position;
      _horizontal.jumpTo(start.clamp(0.0, position.maxScrollExtent));
    });
  }

  /// The text of a number cell of [row]; null for the state column. Never
  /// empty: a count (the records, a repeat's rows) shows 0 when there are
  /// none, in the group rows and the totals alike; a value shows
  /// [summaryNoValue] where no record of the row holds one to add up.
  String? _cellText(_Column column, SummaryRow row, {required bool totals}) {
    if (_heldBackIn(column, row) != null)
      return S.of(context).summaryNotAddedUp;
    return switch (column.id.kind) {
      'notSent' => null,
      'records' => '${row.records}',
      'rows' => '${row.rows[column.id.path] ?? 0}',
      _ => row.isEmpty
          ? summaryNoValue
          : summaryValueText(column.kind!, row.values[column.id.path],
              choice: column.id.choice),
    };
  }

  /// A cell of [row]; [background] is the totals row's shade. A sum held
  /// back says «لا يُجمع», muted, and why on a long-press.
  Widget _cell(SummarySource source, _Column column, SummaryRow row,
      {required bool totals, bool header = false, Color? background}) {
    if (_heldBackIn(column, row) case final marker?) {
      final theme = Theme.of(context);
      return Tooltip(
        message: _heldBackReason(source, column, marker),
        child: Center(
          child: Text(S.of(context).summaryNotAddedUp,
              style: theme.textTheme.labelMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              overflow: TextOverflow.ellipsis),
        ),
      );
    }
    final text = _cellText(column, row, totals: totals);
    // The totals in bold; a header line's subtotals semibold.
    final weight = totals
        ? FontWeight.bold
        : header
            ? FontWeight.w600
            : null;
    final style = weight == null ? null : TextStyle(fontWeight: weight);
    if (text == null) {
      // A row without records counts 0, as its records cell does.
      if (row.records == 0) {
        return Center(child: Text('0', style: style));
      }
      return _StateCounts(
          states: row.states, weight: weight, background: background);
    }
    // «—» muted in the label style, as «لا يُجمع»: nothing to add up, never
    // the only sign of it, since the dash itself says so.
    if (text == summaryNoValue) {
      final theme = Theme.of(context);
      return Center(
        child: Text(text,
            style: theme.textTheme.labelMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      );
    }
    return Center(
      child: Text(text,
          style: style,
          textDirection: TextDirection.ltr,
          overflow: TextOverflow.ellipsis),
    );
  }

  /// The widths of texts as the table draws them, kept while the style, the
  /// text size and the language hold: a page measures each text once.
  _TextWidths _textWidths(BuildContext context, TextStyle style) {
    final widths = _TextWidths(
      style: style,
      scaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
      direction: Directionality.of(context),
    );
    final kept = _widths;
    if (kept != null && kept.sameAs(widths)) return kept;
    return _widths = widths;
  }

  _TextWidths? _headers;

  /// The headers' widths, kept as [_textWidths] keeps the cells'.
  _TextWidths _headerWidths(BuildContext context, TextStyle style) {
    final widths = _TextWidths(
      style: style,
      scaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
      direction: Directionality.of(context),
    );
    final kept = _headers;
    if (kept != null && kept.sameAs(widths)) return kept;
    return _headers = widths;
  }

  /// Opens the records table on [line]'s records, or [recordIds] of them
  /// (a split cell's), titled with its path: its level-1 group's value,
  /// then its own, then the split cell's [option]; the totals' [title],
  /// then the option. A place in the path is named by the table, from its
  /// records' one place, so the title holds the rest; a place's line
  /// alone names its place, as before.
  void _open(SummarySource source, _Line line, _Keys keys,
      {required String title,
      required bool totals,
      List<String>? recordIds,
      String? option}) {
    final row = line.row;
    final places = {
      for (final assignment in row.assignments)
        source.labels.places[assignment]?.orgUnit ?? assignment,
    };
    final path = totals
        ? const <(SummaryKey, GroupValue)>[]
        : [
            if (line.parent case final parent?) (keys.groupBy, parent.group),
            (line.parent == null ? keys.groupBy : keys.thenBy!, row.group),
          ];
    final place = path.firstWhereOrNull(
        (step) => step.$1.kind == SummaryKeyKind.orgUnit && !step.$2.isNone);
    // Each value isolated, as the summary's title isolates them.
    final rest = [
      if (totals && option != null) title,
      for (final step in path)
        if (step != place) _isolated(_valueLabel(step.$2)),
      if (option != null) _isolated(option),
    ];
    final (addRow, addKey) = _addScope(line, keys);
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => TableScreen(
        formId: widget.formId,
        recordIds: ISet(recordIds ?? row.recordIds),
        title: rest.isEmpty ? title : rest.join(' · '),
        // A place's line names its place, while its records stay in it.
        titlePlace: place != null && rest.isEmpty ? place.$2.id : null,
        showOrgUnit: places.length > 1,
        onAdd: (context) => _add(context, addRow, addKey, totals: totals),
      ),
    ));
  }

  /// The line and the key whose place or team "add" reads for [line]: a
  /// level-2 line's own, when its key names a place or a team or its
  /// level-1 key names neither; else its level-1 group's place or team,
  /// over its own records.
  static (SummaryRow, SummaryKey) _addScope(_Line line, _Keys keys) {
    final parent = line.parent;
    final level2 = keys.thenBy;
    if (parent == null || level2 == null) return (line.row, keys.groupBy);
    bool names(SummaryKey key) =>
        key.kind == SummaryKeyKind.orgUnit || key.kind == SummaryKeyKind.team;
    if (names(level2) || !names(keys.groupBy)) return (line.row, level2);
    return (
      SummaryRow(
        group: parent.group,
        recordIds: line.row.recordIds,
        assignments: line.row.assignments,
        records: line.row.records,
      ),
      keys.groupBy,
    );
  }

  /// Opens a new record of the form on the row's place's one assignment,
  /// when its records sit on it, or on the one the person picks: place and
  /// team, searched by name or code, in the picker's one order
  /// ([orderForPicking], [addCandidates], [addOpensAtOnce]). The assignments are read
  /// when asked for, by the assignment list's rule: opening the summary
  /// reads none. One start at a time ([OneAtATime.newRecord]), as the "+".
  Future<void> _add(BuildContext context, SummaryRow row, SummaryKey groupBy,
          {required bool totals}) =>
      OneAtATime.newRecord
          .run(context, () => _addAt(context, row, groupBy, totals: totals));

  Future<void> _addAt(BuildContext context, SummaryRow row, SummaryKey groupBy,
      {required bool totals}) async {
    // The picker's one order and «اليوم» tags, as the "+" has them.
    final (:targets, :today) = await readNewRecordTargets(
        appLocator<AppDatabase>(),
        activityId: widget.activityId,
        formId: widget.formId);
    final candidates = addCandidates(targets, row, groupBy, totals: totals);
    if (!context.mounted) return;
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(S.of(context).summaryCannotAddHere)));
      return;
    }
    final atOnce = addOpensAtOnce(candidates, row, groupBy, totals: totals);
    final form = _form;
    final assignment = atOnce
        ? candidates.single.assignment
        : await pickAssignment(context, candidates,
            subtitle: form == null
                ? null
                : getItemLocalString(form.label, defaultString: form.name),
            today: today);
    if (assignment == null) return;
    // As the assignment list's form sheet opens it. A place picked from the
    // sheet, which names it, is not asked about again.
    appLocator<NavigationService>().navigateToFormFlowBootstrapper(
      formId: widget.formId,
      assignmentId: assignment,
      placePicked: !atOnce,
      parameters: {'formId': widget.formId, 'assignmentId': assignment},
    );
  }

  /// The «العرض والتصفية» sheet on the current choices. Each change applies
  /// as it is made, the summary updating behind the sheet; closing it, any
  /// way, keeps them.
  Future<void> _openControls(SummarySource source) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        // A strip of the summary stays above it, to close it by a tap.
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.9),
        builder: (context) => _ControlsSheet(
          screen: this,
          source: source,
          initial: _choices,
          onChanged: (chosen) {
            if (!mounted) return;
            _setLayout(chosen);
            _setFilters(chosen);
          },
        ),
      );

  /// A key and one of its values, picked from two sheets: the keys, under
  /// «إضافة تصفية», then the key's values under its name, searched by name
  /// or code (a key can take thousands).
  Future<(String, String)?> _pickValueFilter(
      SummarySource source, IMap<String, String> current) async {
    final s = S.of(context);
    final key = await showChoiceSheet<SummaryKey>(
      context,
      title: s.summaryAddFilter,
      [
        for (final key in source.keys)
          SheetChoice(
              label: _keyLabel(key),
              value: key,
              selected: current.containsKey(key.id)),
      ],
    );
    if (key == null || !mounted) return null;
    final value = await showChoiceSheet<String>(
      context,
      title: _keyLabel(key),
      subtitle: s.summaryAddFilter,
      [
        for (final value in source.valuesOf(key))
          // A place by its name, its code after it.
          SheetChoice(
            label: value.value.placeName ?? _valueLabel(value.value),
            code: value.value.placeName == null ? null : value.value.code,
            suffix: ' (${value.records})',
            value: value.id,
            selected: current[key.id] == value.id,
            searchText: '${_valueLabel(value.value)} ${value.value.code ?? ''}',
          ),
      ],
      searchable: true,
    );
    if (value == null) return null;
    return (key.id, value);
  }
}

/// The «العرض والتصفية» sheet, in two titled sections: «العرض», the
/// grouping (level 1, one choice, then «إضافة مستوى» or «ثم حسب: {key}»
/// with its ✕; each kept per form), and «التصفية», the states (an
/// even grid of check items) and the values (a drill-in row, and each
/// value chosen with its ✕), never kept. A fixed footer holds «إعادة
/// الضبط» and «تم». Each change goes to [onChanged] as it is made; «تم»
/// only closes the sheet, as a tap above it, a swipe down or back do.
class _ControlsSheet extends StatefulWidget {
  const _ControlsSheet({
    required this.screen,
    required this.source,
    required this.initial,
    required this.onChanged,
  });

  /// The summary the sheet is over: its names for keys, values and states.
  final _FormSummaryScreenState screen;
  final SummarySource source;
  final SummaryChoices initial;
  final void Function(SummaryChoices chosen) onChanged;

  @override
  State<_ControlsSheet> createState() => _ControlsSheetState();
}

class _ControlsSheetState extends State<_ControlsSheet> {
  late SummaryChoices _draft = widget.initial;

  void _set(SummaryChoices draft) {
    setState(() => _draft = draft);
    widget.onChanged(draft);
  }

  /// The «ثم حسب» list: every key, level 1's not on offer, with «المستوى
  /// 1»; [current] ticked.
  Future<void> _pickThenBy(SummaryKey groupBy, SummaryKey? current) async {
    final s = S.of(context);
    final picked = await showChoiceSheet<String>(
      context,
      title: s.summaryThenBy,
      [
        for (final key in widget.source.keys)
          SheetChoice(
            label: widget.screen._keyLabel(key),
            value: key.id,
            selected: key == current,
            enabled: key != groupBy,
            tag: key == groupBy ? s.summaryLevelOne : null,
          ),
      ],
    );
    if (picked == null || !mounted) return;
    _set(_draft.withThenBy(picked));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final screen = widget.screen;
    final source = widget.source;
    final draft = _draft;
    final keys = draft.keysIn(source);
    final groupBy = keys.groupBy;
    final level2 = keys.thenBy;
    // Every state is ticked for "all"; the last ticked state stays ticked.
    final ticked = draft.states.isEmpty
        ? InstanceSyncStatus.values.toISet()
        : draft.states;
    void setStates(ISet<InstanceSyncStatus> states) => _set(draft.copyWith(
        states: states.length == InstanceSyncStatus.values.length
            ? const ISetConst({})
            : states));

    final cs = theme.colorScheme;
    Widget title(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(text,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600)),
        );
    Widget caption(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(text,
              style: theme.textTheme.labelLarge
                  ?.copyWith(color: cs.onSurfaceVariant)),
        );

    // One check item of the states' grid: [title], ticked while [value].
    Widget check(Key key, Widget title, bool value, VoidCallback onTap) =>
        CheckboxListTile(
          key: key,
          value: value,
          onChanged: (_) => onTap(),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: const EdgeInsetsDirectional.only(start: 4, end: 8),
          visualDensity: VisualDensity.compact,
          title: title,
        );
    final checks = [
      check(const ValueKey('summary-state-all'), Text(s.all),
          draft.states.isEmpty, () => setStates(const ISetConst({}))),
      for (final state in InstanceSyncStatus.displayOrder)
        check(
          ValueKey('summary-state-choice-${state.name}'),
          // Its icon and its word, as every screen shows a state.
          StatusBadge(state: state, size: 18, showWord: true, tooltip: false),
          ticked.contains(state),
          // The last ticked state stays: a summary keeps records.
          () {
            if (ticked.length == 1 && ticked.contains(state)) return;
            setStates(ticked.contains(state)
                ? ticked.remove(state)
                : ticked.add(state));
          },
        ),
    ];

    return Column(
      key: const ValueKey('summary-controls'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Two titled sections: «العرض», kept per form, and «التصفية», kept
        // only while the summary is open. It scrolls when the text is large.
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                title(s.summaryView),
                caption(s.groupBy),
                // One choice: a round marker each. A new grouping sorts by
                // itself, as the table does. The key that holds level 2
                // swaps with level 1.
                RadioGroup<String>(
                  groupValue: groupBy.id,
                  onChanged: (id) {
                    if (id == null || id == groupBy.id) return;
                    _set(draft
                        .copyWith(
                            groupBy: id,
                            sortColumn: SummaryColumn.group,
                            ascending: true)
                        .withThenBy(
                            level2?.id == id ? groupBy.id : level2?.id));
                  },
                  child: Column(
                    children: [
                      for (final key in source.keys)
                        RadioListTile<String>(
                          key: ValueKey('summary-group-${key.id}'),
                          value: key.id,
                          visualDensity: VisualDensity.compact,
                          contentPadding: const EdgeInsetsDirectional.only(
                              start: 4, end: 16),
                          title: Text(screen._keyLabel(key)),
                        ),
                    ],
                  ),
                ),
                // Level 2: added from a row as a filter is, then shown with
                // its ✕.
                if (level2 != null)
                  ListTile(
                    key: const ValueKey('summary-then-by'),
                    contentPadding:
                        const EdgeInsetsDirectional.only(start: 16, end: 4),
                    title: Text(s.summaryThenByKey(screen._keyLabel(level2))),
                    onTap: () => _pickThenBy(groupBy, level2),
                    trailing: IconButton(
                      key: const ValueKey('summary-then-by-remove'),
                      tooltip:
                          MaterialLocalizations.of(context).deleteButtonTooltip,
                      icon: const Icon(Icons.close),
                      onPressed: () => _set(_draft.withThenBy(null)),
                    ),
                  )
                else
                  ListTile(
                    key: const ValueKey('summary-add-level'),
                    leading: const Icon(Icons.add),
                    title: Text(s.summaryAddLevel),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _pickThenBy(groupBy, null),
                  ),
                const Divider(height: 24),
                title(s.summaryFilter),
                caption(s.status),
                // Several choices: an even grid of check items, two or
                // three a line, one at a large text size.
                LayoutBuilder(builder: (context, constraints) {
                  final scale = MediaQuery.textScalerOf(context).scale(1);
                  final columns = (constraints.maxWidth / (160 * scale))
                      .floor()
                      .clamp(1, 3);
                  final width = constraints.maxWidth / columns;
                  return Wrap(
                    children: [
                      for (final item in checks)
                        SizedBox(width: width, child: item),
                    ],
                  );
                }),
                // While one state is left, the sheet says why it does not
                // untick.
                if (ticked.length == 1)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                    child: Text(s.summaryOneStateStays,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: cs.onSurfaceVariant)),
                  ),
                caption(s.filterBy),
                // The values chosen, each with its ✕; then the row that
                // drills into the fields and their values.
                for (final MapEntry(key: keyId, value: valueId)
                    in draft.keyValues.entries)
                  if (source.keyOf(keyId) case final key?)
                    ListTile(
                      key: ValueKey('summary-sheet-value-$keyId'),
                      contentPadding:
                          const EdgeInsetsDirectional.only(start: 16, end: 4),
                      title: screen._valueText(
                          (value) => '${screen._keyLabel(key)}: $value',
                          screen._valueOf(source, key, valueId)),
                      trailing: IconButton(
                        tooltip: MaterialLocalizations.of(context)
                            .deleteButtonTooltip,
                        icon: const Icon(Icons.close),
                        onPressed: () => _set(draft.copyWith(
                            keyValues: draft.keyValues.remove(keyId))),
                      ),
                    ),
                ListTile(
                  key: const ValueKey('summary-add-filter'),
                  leading: const Icon(Icons.add),
                  title: Text(s.summaryAddFilter),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final picked =
                        await screen._pickValueFilter(source, _draft.keyValues);
                    if (picked == null || !mounted) return;
                    _set(_draft.copyWith(
                        keyValues: _draft.keyValues.add(picked.$1, picked.$2)));
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
        const Divider(height: 1),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                // At once, and closes the sheet: the same reset as the
                // line's.
                Expanded(
                  child: OutlinedButton(
                    key: const ValueKey('summary-sheet-reset'),
                    onPressed: () {
                      screen._resetToDefaults();
                      Navigator.of(context).pop();
                    },
                    child: Text(s.reset),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    key: const ValueKey('summary-done'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(s.sheetDone),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The totals row's shade: the secondary container lightened over the
/// surface, opaque, so the row reads as one band across the fixed group
/// column and the scrolling cells, apart from the header and the rows, in
/// the light and the dark theme alike. Its text keeps 7:1 on it; its state
/// icons, in their own hues, 4.5:1 ([recordStateLook]).
Color summaryTotalsColor(ColorScheme cs) =>
    Color.alphaBlend(cs.secondaryContainer.withValues(alpha: 0.4), cs.surface);

/// One state's width in a cell, a line's height, and how many states.
typedef _StateMetrics = ({double item, double line, int kinds});

/// A row's records by state: each state's icon and color, as the records
/// list shows them, with its count beside it, in the display order. States
/// without records are left out; a long-press or hover on one names it.
class _StateCounts extends StatelessWidget {
  const _StateCounts({required this.states, this.weight, this.background});

  final Map<InstanceSyncStatus, int> states;

  /// The counts' weight: the totals' bold, a header line's semibold.
  final FontWeight? weight;

  /// The row's own shade, when it has one: the icons stay legible on it.
  final Color? background;

  static const _iconSize = 16.0;
  static const _iconGap = 2.0;
  static const _gap = 8.0;
  static const _runSpacing = 2.0;
  static const _maxPerLine = 3;

  /// Space kept above and below the states in a row.
  static const rowPadding = 4.0;

  /// The width and height the states take in a cell: up to three states a
  /// line, fewer when three do not fit in [maxWidth], and as many lines as
  /// that needs.
  ///
  /// Sized for the totals' [metrics] ([measure]): every row's states then
  /// fit in as many lines or fewer.
  static ({double width, double height}) layoutFor(
    _StateMetrics metrics, {
    required double maxWidth,
  }) {
    final fits = maxWidth.isFinite
        ? ((maxWidth + _gap) / (metrics.item + _gap)).floor()
        : _maxPerLine;
    return sizeFor(metrics, math.max(1, math.min(fits, mostPerLine(metrics))));
  }

  /// The most states a line holds: three, or fewer when the totals hold
  /// fewer.
  static int mostPerLine(_StateMetrics metrics) =>
      math.max(1, math.min(_maxPerLine, metrics.kinds));

  /// The width and the height of the totals' states at [perLine] a line.
  static ({double width, double height}) sizeFor(
      _StateMetrics metrics, int perLine) {
    final lines = metrics.kinds == 0 ? 1 : (metrics.kinds / perLine).ceil();
    return (
      width: perLine * metrics.item + (perLine - 1) * _gap,
      height: lines * metrics.line + (lines - 1) * _runSpacing,
    );
  }

  /// One state's width, its icon and the widest count; a line's height;
  /// and how many states [totals] holds.
  ///
  /// Sized for [totals], which holds every row's states and the largest
  /// counts: each count as wide as the largest total's digits, each the
  /// widest digit, measured in [style] at the person's text size, in the
  /// regular and the bold weight.
  static _StateMetrics measure(
    BuildContext context,
    SummaryRow totals, {
    required TextStyle style,
  }) {
    final counts = [
      for (final count in totals.states.values)
        if (count > 0) count,
    ];
    final kinds = counts.length;
    final digits = counts.isEmpty ? 1 : '${counts.reduce(math.max)}'.length;
    final scaler = MediaQuery.textScalerOf(context);
    final locale = Localizations.maybeLocaleOf(context);
    Size measure(String text, FontWeight weight) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style.copyWith(fontWeight: weight)),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        locale: locale,
        maxLines: 1,
      )..layout();
      final size = painter.size;
      painter.dispose();
      return size;
    }

    var countWidth = 0.0;
    var lineHeight = _iconSize;
    for (final weight in {
      style.fontWeight ?? FontWeight.normal,
      FontWeight.bold,
    }) {
      var widest = (digit: '0', width: 0.0);
      for (var digit = 0; digit <= 9; digit++) {
        final width = measure('$digit', weight).width;
        if (width > widest.width) widest = (digit: '$digit', width: width);
      }
      final count = measure(widest.digit * digits, weight);
      countWidth = math.max(countWidth, count.width.ceilToDouble());
      lineHeight = math.max(lineHeight, count.height.ceilToDouble());
    }
    return (
      item: _iconSize + _iconGap + countWidth,
      line: lineHeight,
      kinds: kinds,
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = weight == null ? null : TextStyle(fontWeight: weight);
    return Center(
      child: Wrap(
        spacing: _gap,
        runSpacing: _runSpacing,
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final state in InstanceSyncStatus.displayOrder)
            if (states[state] case final count? when count > 0)
              StatusBadge(
                key: ValueKey('summary-state-${state.name}'),
                state: state,
                size: _iconSize,
                count: count,
                background: background,
                textStyle: style,
              ),
        ],
      ),
    );
  }
}

/// The largest text scale the app bar draws its title at (Flutter's
/// `_kMaxTitleTextScaleFactor`).
const _barTitleMaxScale = 1.34;

/// The handle on the group column's header edge: dragged by a finger or a
/// mouse, it resizes the column; a double tap fits the column to its labels
/// again. A tap on it does nothing, so it never sorts.
class _ResizeHandle extends StatelessWidget {
  const _ResizeHandle({
    required this.onStart,
    required this.onDrag,
    required this.onEnd,
    required this.onReset,
  });

  /// Wide enough for a finger, centred on the edge.
  static const width = 32.0;

  final VoidCallback onStart;
  final void Function(double dx) onDrag;
  final VoidCallback onEnd;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      label: S.of(context).summaryResizeColumn,
      child: MouseRegion(
        cursor: SystemMouseCursors.resizeColumn,
        child: GestureDetector(
          key: const ValueKey('summary-group-resize'),
          behavior: HitTestBehavior.opaque,
          // The edge follows the finger from where it touched, slop and
          // all.
          dragStartBehavior: DragStartBehavior.down,
          onTap: () {},
          onDoubleTap: onReset,
          onHorizontalDragStart: (_) => onStart(),
          onHorizontalDragUpdate: (details) => onDrag(details.delta.dx),
          onHorizontalDragEnd: (_) => onEnd(),
          child: Center(
            child: Container(
              width: 4,
              height: 28,
              decoration: BoxDecoration(
                color: cs.outline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Texts measured on one line in a style, at a text size, in a language.
class _TextWidths {
  _TextWidths({
    required this.style,
    required this.scaler,
    required this.locale,
    required this.direction,
  });

  final TextStyle style;
  final TextScaler scaler;
  final Locale? locale;
  final TextDirection direction;
  final _sizes = <(String, FontWeight?), Size>{};

  bool sameAs(_TextWidths other) =>
      style == other.style &&
      scaler == other.scaler &&
      locale == other.locale &&
      direction == other.direction;

  TextPainter _paint(String text, FontWeight? weight) => TextPainter(
        text: TextSpan(
            text: text,
            style: weight == null ? style : style.copyWith(fontWeight: weight)),
        textDirection: direction,
        textScaler: scaler,
        locale: locale,
        maxLines: 1,
      )..layout();

  /// The size of [text] on one line, in [weight] when given: the totals'
  /// bold, a header line's semibold.
  Size sizeOf(String text, {FontWeight? weight}) =>
      _sizes.putIfAbsent((text, weight), () {
        final painter = _paint(text, weight);
        final size = painter.size;
        painter.dispose();
        return size;
      });

  double of(String text, {FontWeight? weight}) =>
      sizeOf(text, weight: weight).width;

  final _wrapped = <(String, int), double>{};

  /// The narrowest width at which [text] takes at most [lines] lines,
  /// breaking only between words.
  double linesWidth(String text, int lines) =>
      _wrapped.putIfAbsent((text, lines), () {
        final whole = of(text);
        if (lines <= 1) return whole;
        final longestWord = text
            .split(RegExp(r'\s+'))
            .map((word) => of(word))
            .fold(0.0, math.max);
        var low = math.max(longestWord, whole / lines);
        var high = whole;
        while (high - low > 0.5) {
          final width = (low + high) / 2;
          // Unlimited lines, so that it counts them.
          final painter = TextPainter(
            text: TextSpan(text: text, style: style),
            textDirection: direction,
            textScaler: scaler,
            locale: locale,
          )..layout(maxWidth: width);
          final fits = painter.computeLineMetrics().length <= lines;
          painter.dispose();
          if (fits) {
            high = width;
          } else {
            low = width;
          }
        }
        return high;
      });
}

/// The widest a data column grows on a wide screen: twice its content
/// [minimum], at most [summaryColumnWidthCap] dp, never narrower than its
/// content.
double summaryColumnMaxWidth(double minimum) =>
    math.max(minimum, math.min(summaryColumnWidthCap, 2 * minimum));

/// The cap, in dp, on a data column's whole width on a wide screen; a
/// column whose content is wider keeps its content's width
/// ([summaryColumnMaxWidth]).
const summaryColumnWidthCap = 200.0;

/// [label] isolated (FSI … PDI): inside a text built of labels, it reads
/// in its own direction, whatever the text's.
String _isolated(String label) => '\u2068$label\u2069';

/// [text] without bidi isolates (U+2066 … U+2069): a text that stands
/// alone, as a spreadsheet's heading in a cell of its own, has no label
/// beside it to read in order, and a sheet finds it by its words.
String _unisolated(String text) => text.replaceAll(_bidiIsolates, '');

final _bidiIsolates = RegExp('[\u2066-\u2069]');

/// The edge rule: when the scrolling columns' whole [widths] overflow the
/// room [visible] beside the pinned column, the screen's edge, at the
/// scroll's start, cuts a column so that some of it shows clear of the
/// far edge's fade, never a boundary: at least [_edgeShownMin] and at
/// most half of it, or just that least where half is less. When more
/// shows, the columns before it widen together, sharing the difference,
/// until it shows that most; when less shows, or nothing, the edge moves
/// into the column before, which then shows its most. With no column
/// before it to widen, the widths stay. Half, because a number is
/// centred: one cut near its end reads almost whole, and right to left
/// the hidden side is its start; one cut at its middle is visibly sliced.
/// Clear of the fade, because a column shown under the fade alone reads
/// as a shade, not as another column, and the fade then lies over the
/// whole column before it.
List<double> summaryCutAtEdge(List<double> widths, double visible) {
  if (widths.sum <= visible + 0.5) return widths;
  var start = 0.0;
  var cut = 0;
  while (cut < widths.length && start + widths[cut] <= visible + 0.01) {
    start += widths[cut];
    cut++;
  }
  final shown = visible - start;
  // The most of [width] the edge shows.
  double most(double width) => math.max(_edgeShownMin, width / 2);
  // The columns before [upto] widened by [by], shared equally.
  List<double> widen(int upto, double by) => upto < 1 || by <= 0
      ? widths
      : [
          for (final (i, width) in widths.indexed)
            i < upto ? width + by / upto : width,
        ];
  if (shown > most(widths[cut])) {
    return widen(cut, shown - most(widths[cut]));
  }
  if (shown < _edgeShownMin && cut >= 1) {
    return widen(cut - 1, shown + widths[cut - 1] - most(widths[cut - 1]));
  }
  return widths;
}

/// The least of a cut column the screen's edge shows, in dp: 16 clear of
/// the far edge's fade, enough for its lines and shading to read as one
/// more column.
const _edgeShownMin = LazyTable.fadeExtent + 16;

/// The data columns' widths in [room]: their [minimums] when they do not
/// all fit, so the table scrolls sideways; else the rest shared, first
/// toward the widths that put their headers on [oneLine], then in
/// proportion to their widths, each up to its [maximums]. What none can
/// take is left out: the table is then narrower than [room].
List<double> _shareWidth(List<double> minimums, List<double> oneLine,
    List<double> maximums, double room) {
  final total = minimums.sum;
  if (minimums.isEmpty || total > room) return minimums;
  var extra = room - total;
  final short = [
    for (final (i, minimum) in minimums.indexed)
      math.max(0.0, math.min(oneLine[i], maximums[i]) - minimum),
  ];
  final needed = short.sum;
  final toOneLine = needed <= 0 ? 0.0 : math.min(1.0, extra / needed);
  final widths = [
    for (final (i, minimum) in minimums.indexed) minimum + short[i] * toOneLine,
  ];
  extra -= needed * toOneLine;
  // In proportion to their widths, among those below their maximum, until
  // the room is used or every column has stopped.
  while (extra > 0.01) {
    final growing = [
      for (var i = 0; i < widths.length; i++)
        if (widths[i] < maximums[i] - 0.01) i,
    ];
    if (growing.isEmpty) break;
    final sum = growing.map((i) => widths[i]).sum;
    final shares = {
      for (final i in growing)
        i: math.min(extra * widths[i] / sum, maximums[i] - widths[i]),
    };
    for (final MapEntry(key: i, value: share) in shares.entries) {
      widths[i] += share;
    }
    extra -= shares.values.sum;
  }
  return widths;
}

class _Shown {
  const _Shown(this.choices, this.summary, this.groups);

  final Record choices;
  final FormSummary summary;

  /// The level-1 groups, sorted.
  final List<SummaryGroup> groups;

  /// Their lines: with one key, every line but the totals.
  List<SummaryRow> get rows => [for (final group in groups) group.line];
}

/// The keys the summary is grouped by: level 1, and level 2 when set.
typedef _Keys = ({SummaryKey groupBy, SummaryKey? thenBy});

/// What a line of the table is: the one line of a group with one key; with
/// two, a group's header line, or one of its level-2 lines.
enum _LineKind { only, header, child }

/// A line of the table under the totals.
class _Line {
  const _Line(this.row,
      {this.kind = _LineKind.only, this.parent, this.foldable = false});

  final SummaryRow row;
  final _LineKind kind;

  /// A level-2 line's level-1 group: its header line.
  final SummaryRow? parent;

  /// A header line with lines to fold.
  final bool foldable;
}

/// A header line's fold: a chevron toward the reading end while folded
/// (it mirrors in Arabic), down while open, as a disclosure triangle;
/// named «طيّ {group}» or «فتح {group}». A change of no number.
class _FoldChevron extends StatelessWidget {
  const _FoldChevron({
    required this.folded,
    required this.tooltip,
    required this.onPressed,
  });

  final bool folded;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        // 48 dp wide; as tall as the line, 48 dp at most (40 compact).
        constraints: const BoxConstraints(minWidth: 48, maxWidth: 48),
        style:
            const ButtonStyle(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
        icon: Icon(folded ? Icons.chevron_right : Icons.expand_more, size: 24),
      );
}

class _Column {
  const _Column(this.id, this.label, {this.kind, this.option});

  final SummaryColumn id;
  final String label;
  final SummaryValueKind? kind;

  /// A split column's option.
  final GroupValue? option;
}

/// What a summary cell shows where no record of its row holds a value for
/// its column; 0 is a value that adds up to nothing.
const summaryNoValue = '—';

/// A summary cell's text for a column's total: a sum, the youngest and the
/// oldest age, the earliest and the latest date, or the yes rows out of
/// the rows; [summaryNoValue] when no record holds a value, never empty.
///
/// A sum split by a choice shows the [choice]'s part; a record without the
/// split adds to no choice.
String summaryValueText(SummaryValueKind kind, Object? value,
    {String? choice}) {
  if (value == null) return summaryNoValue;
  switch (kind) {
    case SummaryValueKind.sum:
      if (value is SplitSums) {
        final sum = value.sums[choice ?? ''];
        return sum == null ? summaryNoValue : displayNumber(sum);
      }
      if (choice != null && choice.isNotEmpty) return summaryNoValue;
      return value is num ? displayNumber(value) : summaryNoValue;
    case SummaryValueKind.ageRange:
      if (value is! ValueRange) return summaryNoValue;
      final min = displayNumber(value.min as num);
      final max = displayNumber(value.max as num);
      return min == max ? min : '$min–$max';
    case SummaryValueKind.dateRange:
      if (value is! ValueRange) return summaryNoValue;
      final format = DateHelper.uiDateFormat();
      final min = format.format((value.min as DateTime).toLocal());
      final max = format.format((value.max as DateTime).toLocal());
      return min == max ? min : '$min – $max';
    case SummaryValueKind.yesShare:
      // No row to answer: no value, not 0 of 0.
      return value is TrueOfRows && value.rows > 0
          ? '${value.trueRows} / ${value.rows}'
          : summaryNoValue;
  }
}

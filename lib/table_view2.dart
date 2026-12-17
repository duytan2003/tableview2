import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:two_dimensional_scrollables/two_dimensional_scrollables.dart';

import 'core/models/listview_config_model.dart';
import 'core/models/table_column_config.dart';
import 'data_table_view.dart';
import 'fix_aware_horizontal_scrollbar.dart';
import 'fix_aware_vertical_scrollbar.dart';
import 'listview_empty_data.dart';
import 'table_cell.dart';

class TableView2 extends StatefulWidget {
  const TableView2({
    super.key,
    this.empty,
    this.emptyMessage,
    required this.rows,
    this.onSelectAll,
    required this.dataRowHeight,
    required this.headingRowHeight,
    this.groupHeadingRowHeight,
    required this.listViewConfig,
    required this.onConfigUpdated,
    this.onFilter,
    this.sortColumnIndex,
    this.sortAscending,
    this.fixedRowCount = 1,
    this.tableHeaderColor = Colors.blueAccent,
    this.isUseMaxWidth = false,
    this.hoveredIndexNotifier,
    this.sortIconColor = Colors.white,
    this.enableColumnResize = true,
    this.resizeHandleWidth = 14.0,
    this.enableRowResize = true,
    this.resizeHandleHeight = 8.0,
    this.minDataRowHeight = 44.0,
    this.maxDataRowHeight = 400.0,
    this.filterIcon,
    this.widgetTextHeader,
    this.headingTextStyle,
    this.headerCheckboxColor = Colors.blueAccent,
    this.headerCheckboxBorderColor = Colors.grey,
    this.headerCheckboxBorderWidth = 1.5,
    this.checkboxBorderColor = Colors.grey,
    this.checkboxBorderWidth = 1.0,
    this.checkboxCheckColor = Colors.white,
    this.checkboxScale = 1.0,
    this.rowHoverColor = const Color(0x0A000000),
    this.rowSelectedColor = const Color(0x1A448AFF),
  });
  final Widget? empty;
  final String? emptyMessage;
  final List<DataRowTableView> rows;
  final ValueSetter<bool?>? onSelectAll;
  final double dataRowHeight;

  /// Height of each header row (sub-headers when [fixedRowCount] > 1).
  final double headingRowHeight;

  /// Height of the top merged group header row (row 0), e.g. "PRODUCTION
  /// INFORMATION". When null, uses [headingRowHeight]. Only applies when
  /// [fixedRowCount] > 1.
  final double? groupHeadingRowHeight;

  final ListViewConfigModel listViewConfig;
  final Function(TableColumnConfig) onConfigUpdated;
  final void Function(TableColumnConfig)? onFilter;
  final int? sortColumnIndex;
  final bool? sortAscending;
  final int fixedRowCount;
  final Color tableHeaderColor;
  final ValueNotifier<int>? hoveredIndexNotifier;
  final bool isUseMaxWidth;
  final Color sortIconColor;
  final bool enableColumnResize;
  final double resizeHandleWidth;
  final TextStyle? headingTextStyle;
  final Widget Function(BuildContext context, TableColumnConfig column)?
  widgetTextHeader;
  final Widget Function(bool isActiveFilter)? filterIcon;

  /// Drag the bottom border of data rows to change row height (session only).
  final bool enableRowResize;
  final double resizeHandleHeight;
  final double minDataRowHeight;
  final double maxDataRowHeight;

  /// Fill color of the header select-all checkbox when checked.
  final Color headerCheckboxColor;

  /// Border color of the header select-all checkbox when unchecked / hovered.
  final Color headerCheckboxBorderColor;

  /// Border width of the header select-all checkbox.
  final double headerCheckboxBorderWidth;

  /// Border color of data-row checkboxes when unchecked.
  final Color checkboxBorderColor;

  /// Border width of data-row checkboxes.
  final double checkboxBorderWidth;

  /// Color of the checkmark / dash when a checkbox is checked.
  final Color checkboxCheckColor;

  /// Scale factor for header and data-row checkboxes (1.0 = default size).
  final double checkboxScale;

  /// Background when the pointer hovers a data row.
  final Color rowHoverColor;

  /// Background when [DataRowTableView.selected] is true.
  /// Checkbox [DataRowTableView.isChecked] alone does not paint this.
  final Color rowSelectedColor;

  @override
  State<TableView2> createState() => _TableView2State();
  static CheckboxThemeData checkboxTheme(
    BuildContext context, {
    Color checkboxColor = Colors.blueAccent,
    Color borderColor = Colors.grey,
    double borderWidth = 1.0,
  }) => Theme.of(context).checkboxTheme.copyWith(
    side: WidgetStateBorderSide.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return BorderSide(color: checkboxColor, width: borderWidth);
      }
      return BorderSide(color: borderColor, width: borderWidth);
    }),
    fillColor: WidgetStateProperty.resolveWith<Color>((states) {
      if (states.contains(WidgetState.selected)) {
        return checkboxColor;
      }
      return Colors.transparent; // No fill when unchecked
    }),
    // No Material hover / focus / pressed halo around the box.
    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    splashRadius: 0,
    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    visualDensity: VisualDensity.compact,
  );
  static CheckboxThemeData headingCheckboxThemeTwoDimensional(
    BuildContext context,
    bool isSelectedAll, {
    Color checkboxColor = Colors.blueAccent,
    Color borderColor = Colors.grey,
    double borderWidth = 1.5,
  }) => Theme.of(context).checkboxTheme.copyWith(
    side: WidgetStateBorderSide.resolveWith((states) {
      // Checked: hide stroke so fill shows cleanly.
      if (states.contains(WidgetState.selected) && isSelectedAll) {
        return BorderSide.none;
      }
      // Unchecked / indeterminate / hover / focus: use custom border color.
      return BorderSide(color: borderColor, width: borderWidth);
    }),
    fillColor: WidgetStateProperty.resolveWith<Color>((states) {
      if (states.contains(WidgetState.selected)) {
        return isSelectedAll ? checkboxColor : Colors.transparent;
      }
      return Colors.transparent;
    }),
    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    splashRadius: 0,
    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    visualDensity: VisualDensity.compact,
  );

  static Color getSortIconColor(
    int sortColumnIndex,
    int currentIndex,
    bool sortAscending,
    Color sortIconColor,
  ) {
    if (sortColumnIndex == currentIndex && sortAscending) {
      return Colors.orange;
    } else if (sortColumnIndex == currentIndex && !sortAscending) {
      return Colors.orange;
    } else {
      return sortIconColor;
    }
  }
}

class _TableView2State extends State<TableView2> {
  late final ScrollController _horizontalScrollController;
  late final ScrollController _verticalScrollController;
  late final ValueNotifier<ScrollMetrics?> _horizontalMetricsNotifier;
  late final ValueNotifier<ScrollMetrics?> _verticalMetricsNotifier;

  /// Session hover index (also drives [hoveredIndexNotifier] / row [onHover]).
  int _hoveredRow = -1;
  final _RowHighlightController _rowHighlight = _RowHighlightController();

  /// Same [TableViewCell] instance for every vicinity in a merged header.
  final Map<String, TableViewCell> _headerMergeCache = {};
  TableViewCell? _checkboxHeaderCell;
  bool? _checkboxHeaderAllSelected;
  String? _resizingColumnKey;
  TableColumnConfig? _resizingColumnConfig;
  bool _isResizingRowHeight = false;
  int? _resizingDataRowIndex;
  double? _lastHoverLocalDy;

  /// Session-only per-row heights, keyed by data row index.
  final Map<int, double> _localDataRowHeights = {};

  /// Widths while dragging a column. Committed via [onConfigUpdated] on drag end
  /// so parent setState is not called on every pointer move.
  final Map<String, double> _localColumnWidths = {};

  /// Latest table viewport width (from LayoutBuilder).
  double _viewportWidth = 0;

  /// Keep at least this much width for horizontally scrollable (unpinned) area.
  static const double _minHorizontalScrollableArea = 200;

  double _effectiveDataRowHeightAt(int dataRowIndex) {
    return _localDataRowHeights[dataRowIndex] ?? widget.dataRowHeight;
  }

  /// Header row 0 can use [groupHeadingRowHeight]; other header rows use
  /// [headingRowHeight].
  double _headingRowHeightAt(int rowIndex) {
    if (rowIndex == 0 &&
        widget.fixedRowCount > 1 &&
        widget.groupHeadingRowHeight != null) {
      return widget.groupHeadingRowHeight!;
    }
    return widget.headingRowHeight;
  }

  double get _totalHeaderHeight {
    if (widget.fixedRowCount <= 0) return 0;
    var height = 0.0;
    for (var i = 0; i < widget.fixedRowCount; i++) {
      height += _headingRowHeightAt(i);
    }
    return height;
  }

  @override
  void initState() {
    super.initState();
    _horizontalScrollController = ScrollController();
    _verticalScrollController = ScrollController();
    _horizontalMetricsNotifier = ValueNotifier<ScrollMetrics?>(null);
    _verticalMetricsNotifier = ValueNotifier<ScrollMetrics?>(null);
    _verticalScrollController.addListener(_recomputeHoveredRowFromPointer);
    _syncSelectedFromRows();
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncInitialMetrics());
  }

  @override
  void didUpdateWidget(covariant TableView2 oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncSelectedFromRows();
    if (oldWidget.listViewConfig != widget.listViewConfig) {
      // Parent committed new widths — drop local drag overrides.
      if (_resizingColumnKey == null) {
        _localColumnWidths.clear();
      }
    }
    if (oldWidget.listViewConfig != widget.listViewConfig ||
        oldWidget.tableHeaderColor != widget.tableHeaderColor ||
        oldWidget.fixedRowCount != widget.fixedRowCount ||
        oldWidget.headingRowHeight != widget.headingRowHeight ||
        oldWidget.groupHeadingRowHeight != widget.groupHeadingRowHeight ||
        oldWidget.headingTextStyle != widget.headingTextStyle ||
        oldWidget.headerCheckboxColor != widget.headerCheckboxColor ||
        oldWidget.headerCheckboxBorderColor !=
            widget.headerCheckboxBorderColor ||
        oldWidget.headerCheckboxBorderWidth !=
            widget.headerCheckboxBorderWidth ||
        oldWidget.checkboxBorderColor != widget.checkboxBorderColor ||
        oldWidget.checkboxBorderWidth != widget.checkboxBorderWidth ||
        oldWidget.checkboxCheckColor != widget.checkboxCheckColor ||
        oldWidget.checkboxScale != widget.checkboxScale) {
      _headerMergeCache.clear();
      _checkboxHeaderCell = null;
      _checkboxHeaderAllSelected = null;
    }
    if (_hoveredRow >= widget.rows.length) {
      _setHoveredRow(-1);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncInitialMetrics());
  }

  void _syncInitialMetrics() {
    if (!mounted) return;
    if (_horizontalScrollController.hasClients) {
      _horizontalMetricsNotifier.value = _horizontalScrollController.position;
    }
    if (_verticalScrollController.hasClients) {
      _verticalMetricsNotifier.value = _verticalScrollController.position;
    }
  }

  void _applyScrollMetricsForScrollbar(ScrollMetrics metrics) {
    void apply() {
      if (!mounted) return;
      if (metrics.axis == Axis.horizontal) {
        _horizontalMetricsNotifier.value = metrics;
      } else if (metrics.axis == Axis.vertical) {
        _verticalMetricsNotifier.value = metrics;
      }
    }

    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => apply());
    } else {
      apply();
    }
  }

  @override
  void dispose() {
    _verticalScrollController.removeListener(_recomputeHoveredRowFromPointer);
    _horizontalScrollController.dispose();
    _verticalScrollController.dispose();
    _horizontalMetricsNotifier.dispose();
    _verticalMetricsNotifier.dispose();
    _rowHighlight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Isolate from ancestor [SelectionArea]: a nested [SelectionArea] owns
    // gestures over the table (so parent right-click / select-word cannot
    // highlight page chrome), and [SelectionContainer.disabled] blocks body
    // text from joining any registrar. Header cells keep their own nested
    // [SelectionArea] for copy.
    final child = widget.rows.isEmpty
        ? _buildDefaultEmptyState()
        : _buildTableView();
    return SelectionArea(
      // App supplies its own context menus (e.g. row onSecondaryTapDown).
      contextMenuBuilder: (context, selectableRegionState) {
        return const SizedBox.shrink();
      },
      child: SelectionContainer.disabled(child: child),
    );
  }

  Widget _buildDefaultEmptyState() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _buildTableView()),
        Expanded(
          child:
              widget.empty ??
              ListviewEmptyData(
                alignment: Alignment.topCenter,
                size: const Size(double.infinity, double.infinity),
                message: widget.emptyMessage ?? 'Không có dữ liệu',
              ),
        ),
      ],
    );
  }

  Widget _buildTableView() {
    return LayoutBuilder(
      builder: (context, constraints) {
        _viewportWidth = constraints.maxWidth;
        final totalColumns =
            _getTotalColumnsCount() +
            (widget.listViewConfig.isHaveCheckBox ? 1 : 0);
        final rowCount = widget.fixedRowCount + widget.rows.length;
        final headerHeight = _totalHeaderHeight;
        final pinnedWidth = _pinnedColumnsWidth();
        final horizontalScrollbarLeft = math.min(
          pinnedWidth,
          math.max(0.0, _viewportWidth - 48),
        );
        final table = Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: MouseRegion(
            opaque: false,
            onHover: (event) {
              _lastHoverLocalDy = event.localPosition.dy;
              _setHoveredRow(_dataRowIndexFromLocalDy(event.localPosition.dy));
            },
            onExit: (_) {
              _lastHoverLocalDy = null;
              _setHoveredRow(-1);
            },
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                _applyScrollMetricsForScrollbar(notification.metrics);
                return false;
              },
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  scrollbars: false,
                  dragDevices: {
                    PointerDeviceKind.touch,
                    PointerDeviceKind.mouse,
                    PointerDeviceKind.trackpad,
                  },
                ),
                child: TableView.builder(
                  horizontalDetails: ScrollableDetails.horizontal(
                    controller: _horizontalScrollController,
                  ).copyWith(physics: const ClampingScrollPhysics()),
                  verticalDetails: ScrollableDetails.vertical(
                    controller: _verticalScrollController,
                  ).copyWith(physics: const ClampingScrollPhysics()),
                  rowCount: rowCount,
                  columnCount: totalColumns,
                  pinnedRowCount: widget.fixedRowCount,
                  cellBuilder: (context, vicinity) =>
                      _buildCell(context, vicinity),
                  pinnedColumnCount: widget.listViewConfig.fixedLeftColumns,
                  columnBuilder: (int index) => TableSpan(
                    extent: FixedTableSpanExtent(_getColumnWidth(index)),
                    foregroundDecoration: TableSpanDecoration(
                      border: TableSpanBorder(
                        leading: index == 0
                            ? const BorderSide(color: Colors.grey, width: 0.4)
                            : BorderSide.none,
                        trailing: const BorderSide(
                          color: Colors.grey,
                          width: 0.4,
                        ),
                      ),
                    ),
                  ),
                  rowBuilder: (int index) => TableSpan(
                    extent: FixedTableSpanExtent(
                      index < widget.fixedRowCount
                          ? _headingRowHeightAt(index)
                          : _effectiveDataRowHeightAt(
                              index - widget.fixedRowCount,
                            ),
                    ),
                    foregroundDecoration: TableSpanDecoration(
                      border: TableSpanBorder(
                        leading: index == 0
                            ? const BorderSide(color: Colors.grey, width: 0.4)
                            : BorderSide.none,
                        trailing: const BorderSide(
                          color: Colors.grey,
                          width: 0.4,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        if (widget.rows.isEmpty) {
          return table;
        }
        return Stack(
          clipBehavior: Clip.none,
          children: [
            table,
            // Work around two_dimensional_scrollables hit-test bug: unpinned
            // cells scrolled under the pinned band still win hits (paint is
            // clipped, hit tests are not). Overlay keeps pinned header filters
            // tappable. See flutter/flutter#186876.
            if (pinnedWidth > 0 && headerHeight > 0)
              Positioned(
                left: 0,
                top: 0,
                width: pinnedWidth + widget.resizeHandleWidth / 2,
                height: headerHeight,
                child: _buildPinnedHeaderFilterOverlay(),
              ),
            Positioned(
              right: 0,
              top: headerHeight,
              bottom: 16,
              width: 12,
              child: FixedAwareVerticalScrollbar(
                controller: _verticalScrollController,
                metricsListenable: _verticalMetricsNotifier,
              ),
            ),
            Positioned(
              left: horizontalScrollbarLeft,
              right: 0,
              bottom: 0,
              height: 16,
              child: FixedAwareHorizontalScrollbar(
                controller: _horizontalScrollController,
                metricsListenable: _horizontalMetricsNotifier,
              ),
            ),
          ],
        );
      },
    );
  }

  TableViewCell _buildCell(BuildContext context, TableVicinity vicinity) {
    // Handle checkbox column
    if (widget.listViewConfig.isHaveCheckBox && vicinity.column == 0) {
      return _buildCheckboxCell(context, vicinity);
    }

    final adjustedColumnIndex = widget.listViewConfig.isHaveCheckBox
        ? vicinity.column - 1
        : vicinity.column;
    if (adjustedColumnIndex >= _columnList.length) {
      return const TableViewCell(child: ColoredBox(color: Colors.white));
    }

    final columnConfig = _columnList[adjustedColumnIndex];
    final bool isAlignCenter = columnConfig.isCenter;

    // Parent / ungrouped header row
    if (vicinity.row == 0) {
      final groupColumn = _getGroupColumn(adjustedColumnIndex);
      if (groupColumn != null) {
        return _buildGroupParentHeaderCell(
          context: context,
          vicinity: vicinity,
          groupColumn: groupColumn,
        );
      }
      return _buildUngroupedHeaderCell(
        context: context,
        columnConfig: columnConfig,
        columnIndex: vicinity.column,
      );
    }

    // Covered by row-merge from row 0 for ungrouped columns — same merge
    // metadata required for every vicinity in the merged area.
    if (vicinity.row > 0 &&
        vicinity.row < widget.fixedRowCount &&
        !_isGroupedColumn(adjustedColumnIndex)) {
      return _buildUngroupedHeaderCell(
        context: context,
        columnConfig: columnConfig,
        columnIndex: vicinity.column,
      );
    }

    // Sub-headers of grouped columns
    if (vicinity.row == 1 && _isGroupedColumn(adjustedColumnIndex)) {
      return TableViewCell(
        child: _headerCell(
          columnConfig.title,
          context: context,
          columnConfig: columnConfig,
          index: vicinity.column,
          sortIconColor: widget.sortIconColor,
        ),
      );
    }

    TableViewCell cell = const TableViewCell(
      child: ColoredBox(color: Colors.white),
    );
    final int dataRow = vicinity.row - widget.fixedRowCount;
    if (dataRow >= 0 && dataRow < widget.rows.length) {
      final row = widget.rows[dataRow];
      final cellIndex = _cellIndexForVisibleColumn(adjustedColumnIndex);
      final dataChild = (cellIndex >= 0 && cellIndex < row.cells.length)
          ? TableCellWrapper(
              isCenter: isAlignCenter,
              child: row.cells[cellIndex],
            )
          : const SizedBox.shrink();
      Widget content = SelectionContainer.disabled(
        child: _wrapRowHighlight(
          dataRowIndex: dataRow,
          idleColor: Colors.white,
          child: Container(
            alignment: isAlignCenter ? Alignment.center : Alignment.centerLeft,
            child: _wrapDataCellWithRowResizeHandle(
              dataRowIndex: dataRow,
              child: dataChild,
            ),
          ),
        ),
      );
      final hasRowGestures =
          row.onTap != null ||
          row.onSecondaryTapDown != null ||
          row.onDoubleTap != null ||
          row.onLongPress != null;
      if (hasRowGestures) {
        content = InkWell(
          hoverColor: Colors.transparent,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          focusColor: Colors.transparent,
          canRequestFocus: false,
          onTap: row.onTap,
          onSecondaryTapDown: row.onSecondaryTapDown,
          onDoubleTap: row.onDoubleTap,
          onLongPress: row.onLongPress,
          child: content,
        );
      }
      cell = TableViewCell(child: content);
    }
    return cell;
  }

  /// Group title with real column merge. Merge cannot cross the pinned /
  /// unpinned boundary (package assert), so a straddling group is split.
  TableViewCell _buildGroupParentHeaderCell({
    required BuildContext context,
    required TableVicinity vicinity,
    required TableColumnConfig groupColumn,
  }) {
    final checkboxOffset = widget.listViewConfig.isHaveCheckBox ? 1 : 0;
    final groupStart = groupColumn.range!.start + checkboxOffset;
    final groupEnd = groupStart + groupColumn.range!.length - 1;
    final merge = _groupMergeForVicinity(
      groupStart: groupStart,
      groupEnd: groupEnd,
      column: vicinity.column,
    );
    final cacheKey =
        'group_${groupColumn.key}_${merge.start}_${merge.span}'
        '_${groupColumn.range!.groupTitle}';

    return _headerMergeCache.putIfAbsent(cacheKey, () {
      final child = _headerCell(
        groupColumn.range!.groupTitle,
        context: context,
        columnConfig: groupColumn,
        index: merge.start,
        sortIconColor: widget.sortIconColor,
        maxLines: 3,
      );
      if (merge.span <= 1) {
        return TableViewCell(child: child);
      }
      return TableViewCell(
        columnMergeStart: merge.start,
        columnMergeSpan: merge.span,
        child: child,
      );
    });
  }

  ({int start, int span}) _groupMergeForVicinity({
    required int groupStart,
    required int groupEnd,
    required int column,
  }) {
    final pinnedCount = widget.listViewConfig.fixedLeftColumns;
    var start = groupStart;
    var end = groupEnd;
    if (groupStart < pinnedCount && groupEnd >= pinnedCount) {
      if (column < pinnedCount) {
        end = pinnedCount - 1;
      } else {
        start = pinnedCount;
      }
    }
    return (start: start, span: end - start + 1);
  }

  TableViewCell _buildUngroupedHeaderCell({
    required BuildContext context,
    required TableColumnConfig columnConfig,
    required int columnIndex,
  }) {
    final cacheKey = 'ungrouped_${columnConfig.key}_$columnIndex';
    return _headerMergeCache.putIfAbsent(
      cacheKey,
      () => TableViewCell(
        rowMergeStart: 0,
        rowMergeSpan: widget.fixedRowCount,
        child: _headerCell(
          columnConfig.title,
          context: context,
          columnConfig: columnConfig,
          index: columnIndex,
          sortIconColor: widget.sortIconColor,
        ),
      ),
    );
  }

  TableViewCell _buildCheckboxCell(
    BuildContext context,
    TableVicinity vicinity,
  ) {
    if (vicinity.row < widget.fixedRowCount) {
      return _buildHeaderCheckboxCell(context);
    }

    final int dataRow = vicinity.row - widget.fixedRowCount;
    if (dataRow >= 0 && dataRow < widget.rows.length) {
      return _buildDataCheckboxCell(context, widget.rows[dataRow], dataRow);
    }

    return const TableViewCell(child: ColoredBox(color: Colors.white));
  }

  TableViewCell _buildHeaderCheckboxCell(BuildContext context) {
    final allSelected = _areAllSelected();
    if (_checkboxHeaderCell != null &&
        _checkboxHeaderAllSelected == allSelected) {
      return _checkboxHeaderCell!;
    }
    _checkboxHeaderAllSelected = allSelected;
    // Checked or indeterminate — only the checkbox fill changes, not the cell.
    final hasSelection = allSelected != false;
    _checkboxHeaderCell = TableViewCell(
      rowMergeStart: 0,
      rowMergeSpan: widget.fixedRowCount,
      child: Container(
        color: widget.tableHeaderColor,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(8),
        child: Transform.scale(
          scale: widget.checkboxScale,
          child: CheckboxTheme(
            data: TableView2.headingCheckboxThemeTwoDimensional(
              context,
              hasSelection,
              checkboxColor: widget.headerCheckboxColor,
              borderColor: widget.headerCheckboxBorderColor,
              borderWidth: widget.headerCheckboxBorderWidth,
            ),
            child: Checkbox(
              value: allSelected,
              tristate: true,
              checkColor: widget.checkboxCheckColor,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
              splashRadius: 0,
              overlayColor: const WidgetStatePropertyAll(Colors.transparent),
              side: WidgetStateBorderSide.resolveWith((states) {
                if (hasSelection &&
                    (states.contains(WidgetState.selected) ||
                        allSelected == null)) {
                  return BorderSide.none;
                }
                return BorderSide(
                  color: widget.headerCheckboxBorderColor,
                  width: widget.headerCheckboxBorderWidth,
                );
              }),
              fillColor: WidgetStateProperty.resolveWith((states) {
                if (hasSelection) {
                  return widget.headerCheckboxColor;
                }
                return Colors.transparent;
              }),
              onChanged: (value) {
                widget.onSelectAll?.call(value ?? false);
              },
            ),
          ),
        ),
      ),
    );
    return _checkboxHeaderCell!;
  }

  TableViewCell _buildDataCheckboxCell(
    BuildContext context,
    DataRowTableView row,
    int dataRowIndex,
  ) {
    return TableViewCell(
      child: SelectionContainer.disabled(
        child: _wrapDataCellWithRowResizeHandle(
          dataRowIndex: dataRowIndex,
          child: _wrapRowHighlight(
            dataRowIndex: dataRowIndex,
            idleColor: Colors.white,
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.all(8),
              child: Transform.scale(
                scale: widget.checkboxScale,
                child: CheckboxTheme(
                  data: row.enableCheckbox
                      ? TableView2.checkboxTheme(
                          context,
                          borderColor: widget.checkboxBorderColor,
                          borderWidth: widget.checkboxBorderWidth,
                        )
                      : TableView2.checkboxTheme(
                          context,
                          borderColor: widget.checkboxBorderColor,
                          borderWidth: widget.checkboxBorderWidth,
                        ).copyWith(
                          fillColor: WidgetStateProperty.resolveWith<Color>((
                            states,
                          ) {
                            if (states.contains(WidgetState.selected)) {
                              return Colors.grey;
                            }
                            return Colors.transparent;
                          }),
                          checkColor: WidgetStatePropertyAll(
                            widget.checkboxCheckColor,
                          ),
                          side: WidgetStateBorderSide.resolveWith((states) {
                            return BorderSide(
                              color: widget.checkboxBorderColor,
                              width: widget.checkboxBorderWidth,
                            );
                          }),
                        ),
                  child: Checkbox(
                    value: row.enableCheckbox ? row.isChecked : true,
                    checkColor: widget.checkboxCheckColor,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    splashRadius: 0,
                    overlayColor: const WidgetStatePropertyAll(
                      Colors.transparent,
                    ),
                    side: WidgetStateBorderSide.resolveWith((states) {
                      if (states.contains(WidgetState.selected) &&
                          row.enableCheckbox) {
                        return BorderSide(
                          color: Colors.blueAccent,
                          width: widget.checkboxBorderWidth,
                        );
                      }
                      return BorderSide(
                        color: widget.checkboxBorderColor,
                        width: widget.checkboxBorderWidth,
                      );
                    }),
                    onChanged: row.enableCheckbox
                        ? (value) {
                            row.onSelectChanged?.call(value ?? false);
                          }
                        : null,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool? _areAllSelected() {
    if (widget.rows.isEmpty) return false;

    final selectedCount = widget.rows.where((item) => item.isChecked).length;
    if (selectedCount == 0) return false;
    if (selectedCount == widget.rows.length) return true;
    return null; // Indeterminate state
  }

  void _setHoveredRow(int index) {
    final clamped = (index >= 0 && index < widget.rows.length) ? index : -1;
    final previous = _hoveredRow;
    if (previous == clamped) return;
    _hoveredRow = clamped;
    _rowHighlight.setHovered(clamped);
    widget.hoveredIndexNotifier?.value = clamped;
    if (previous >= 0 && previous < widget.rows.length) {
      widget.rows[previous].onHover?.call(false);
    }
    if (clamped >= 0) {
      widget.rows[clamped].onHover?.call(true);
    }
  }

  void _syncSelectedFromRows() {
    final selected = <int>{};
    for (var i = 0; i < widget.rows.length; i++) {
      if (widget.rows[i].selected) {
        selected.add(i);
      }
    }
    _rowHighlight.syncSelected(selected);
  }

  Widget _wrapRowHighlight({
    required int dataRowIndex,
    required Color idleColor,
    required Widget child,
  }) {
    return _RowHighlightBackground(
      controller: _rowHighlight,
      rowIndex: dataRowIndex,
      idleColor: idleColor,
      hoverColor: widget.rowHoverColor,
      selectedColor: widget.rowSelectedColor,
      onEnter: () => _setHoveredRow(dataRowIndex),
      child: child,
    );
  }

  void _recomputeHoveredRowFromPointer() {
    final dy = _lastHoverLocalDy;
    if (dy == null) return;
    _setHoveredRow(_dataRowIndexFromLocalDy(dy));
  }

  int _dataRowIndexFromLocalDy(double localDy) {
    final headerHeight = _totalHeaderHeight;
    if (localDy < headerHeight) return -1;
    final scrollOffset = _verticalScrollController.hasClients
        ? _verticalScrollController.offset
        : 0.0;
    var y = localDy - headerHeight + scrollOffset;
    if (y < 0) return -1;
    if (_localDataRowHeights.isEmpty) {
      final index = y ~/ widget.dataRowHeight;
      if (index < 0 || index >= widget.rows.length) return -1;
      return index;
    }
    for (var i = 0; i < widget.rows.length; i++) {
      final height = _effectiveDataRowHeightAt(i);
      if (y < height) return i;
      y -= height;
    }
    return -1;
  }

  /// Drag the bottom border of a data row to change that row's height only.
  Widget _wrapDataCellWithRowResizeHandle({
    required int dataRowIndex,
    required Widget child,
  }) {
    if (!widget.enableRowResize) return child;
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        // Fill the full cell so content stays vertically centered.
        Positioned.fill(child: child),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: widget.resizeHandleHeight,
          child: MouseRegion(
            cursor: SystemMouseCursors.resizeRow,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onVerticalDragStart: (_) => _onDataRowResizeStart(dataRowIndex),
              onVerticalDragUpdate: (details) =>
                  _onDataRowResizeUpdate(dataRowIndex, details),
              onVerticalDragEnd: (_) => _onDataRowResizeEnd(),
              child: const ColoredBox(color: Colors.transparent),
            ),
          ),
        ),
      ],
    );
  }

  void _onDataRowResizeStart(int dataRowIndex) {
    _isResizingRowHeight = true;
    _resizingDataRowIndex = dataRowIndex;
  }

  void _onDataRowResizeUpdate(int dataRowIndex, DragUpdateDetails details) {
    if (!_isResizingRowHeight || _resizingDataRowIndex != dataRowIndex) return;
    final currentHeight = _effectiveDataRowHeightAt(dataRowIndex);
    final targetHeight = (currentHeight + details.delta.dy).clamp(
      widget.minDataRowHeight,
      widget.maxDataRowHeight,
    );
    if (_localDataRowHeights[dataRowIndex] == targetHeight) return;
    setState(() {
      _localDataRowHeights[dataRowIndex] = targetHeight;
    });
  }

  void _onDataRowResizeEnd() {
    if (!_isResizingRowHeight) return;
    _isResizingRowHeight = false;
    _resizingDataRowIndex = null;
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncInitialMetrics());
  }

  Widget _headerCell(
    String text, {
    required int index,
    required BuildContext context,
    required TableColumnConfig columnConfig,
    required Color sortIconColor,
    int maxLines = 2,
  }) {
    final shouldCenter = columnConfig.isCenter;
    final isFilter = columnConfig.isFilter;
    final canResize =
        widget.enableColumnResize &&
        columnConfig.range == null &&
        columnConfig.maxWidth > columnConfig.minWidth;
    // Stack fills the whole cell so the resize handle sits on the real
    // column border. Filter is inset from the right so it does not cover the
    // resize strip; resize handle stays last so edge-drags always win.
    const filterHitWidth = 22.0;
    final resizeEdge = canResize ? widget.resizeHandleWidth / 2 : 0.0;
    final filterRight = resizeEdge;
    final textRightPad = isFilter ? filterHitWidth + filterRight : 4.0;
    // Header text stays selectable; data cells disable selection separately.
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        ColoredBox(
          color: columnConfig.headerColor ?? widget.tableHeaderColor,
          child: Padding(
            padding: EdgeInsets.fromLTRB(4, 4, textRightPad, 4),
            child: Align(
              alignment: shouldCenter ? Alignment.center : Alignment.centerLeft,
              child: SelectionArea(
                child:
                    widget.widgetTextHeader?.call(context, columnConfig) ??
                    Text(
                      text,
                      style:
                          widget.headingTextStyle ??
                          const TextStyle(color: Colors.white),
                      maxLines: maxLines,
                      overflow: TextOverflow.ellipsis,
                      textAlign: shouldCenter
                          ? TextAlign.center
                          : TextAlign.left,
                    ),
              ),
            ),
          ),
        ),
        if (isFilter)
          Positioned(
            top: 0,
            bottom: 0,
            right: filterRight,
            width: filterHitWidth,
            child: _filterButton(
              onTap: () => widget.onFilter?.call(columnConfig),
              columnConfig: columnConfig,
            ),
          ),
        if (canResize)
          Positioned(
            top: 0,
            bottom: 0,
            right: -(widget.resizeHandleWidth / 2),
            width: widget.resizeHandleWidth,
            child: MouseRegion(
              cursor: SystemMouseCursors.resizeColumn,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragStart: (_) =>
                    _onColumnResizeStart(columnConfig),
                onHorizontalDragUpdate: (details) =>
                    _onColumnResizeUpdate(columnConfig, details),
                onHorizontalDragEnd: (_) => _onColumnResizeEnd(),
                child: const ColoredBox(color: Colors.transparent),
              ),
            ),
          ),
      ],
    );
  }

  void _onColumnResizeStart(TableColumnConfig columnConfig) {
    _resizingColumnKey = columnConfig.key;
    _resizingColumnConfig = columnConfig;
  }

  void _onColumnResizeUpdate(
    TableColumnConfig columnConfig,
    DragUpdateDetails details,
  ) {
    if (_resizingColumnKey != columnConfig.key) return;
    final currentWidth =
        _localColumnWidths[columnConfig.key] ?? columnConfig.width;
    var targetWidth = (currentWidth + details.delta.dx).clamp(
      columnConfig.minWidth,
      columnConfig.maxWidth,
    );

    // Pinned columns must leave room so horizontal scroll still works.
    final tableColumnIndex = _tableColumnIndexForKey(columnConfig.key);
    final pinnedCount = widget.listViewConfig.fixedLeftColumns;
    if (tableColumnIndex != null &&
        tableColumnIndex < pinnedCount &&
        _viewportWidth > 0) {
      var otherPinned = 0.0;
      for (var i = 0; i < pinnedCount; i++) {
        if (i == tableColumnIndex) continue;
        otherPinned += _rawColumnWidth(i);
      }
      final maxAllowed =
          (_viewportWidth - _minHorizontalScrollableArea - otherPinned).clamp(
            columnConfig.minWidth,
            columnConfig.maxWidth,
          );
      targetWidth = targetWidth.clamp(columnConfig.minWidth, maxAllowed);
    }

    if ((_localColumnWidths[columnConfig.key] ?? currentWidth) == targetWidth) {
      return;
    }
    // Local setState only — do not call onConfigUpdated until drag end.
    setState(() {
      _localColumnWidths[columnConfig.key] = targetWidth;
    });
  }

  void _onColumnResizeEnd() {
    final key = _resizingColumnKey;
    final config = _resizingColumnConfig;
    final width = key != null ? _localColumnWidths[key] : null;
    _resizingColumnKey = null;
    _resizingColumnConfig = null;
    if (key == null || config == null || width == null) return;
    widget.onConfigUpdated(config.copyWith(width: width));
  }

  // Tính tổng số cột đang hiển thị (isShow == true)
  int _getTotalColumnsCount() => _columnList.length;

  /// Index trong `row.cells` (flat đầy đủ, kể cả cột ẩn) tương ứng cột visible.
  int _cellIndexForVisibleColumn(int visibleColumnIndex) {
    final indices = _visibleCellIndices;
    if (visibleColumnIndex < 0 || visibleColumnIndex >= indices.length) {
      return visibleColumnIndex;
    }
    return indices[visibleColumnIndex];
  }

  List<int> get _visibleCellIndices {
    final indices = <int>[];
    var cellIndex = 0;
    for (final column in widget.listViewConfig.columns) {
      if (column.range != null && column.range!.columns.isNotEmpty) {
        if (!column.isShow) {
          cellIndex += column.range!.columns.length;
          continue;
        }
        for (final sub in column.range!.columns) {
          if (sub.isShow) indices.add(cellIndex);
          cellIndex++;
        }
      } else {
        if (column.isShow) indices.add(cellIndex);
        cellIndex++;
      }
    }
    return indices;
  }

  TableColumnConfig? _getGroupColumn(int visibleColumnIndex) {
    var visibleIdx = 0;
    for (final column in widget.listViewConfig.columns) {
      if (column.range != null && column.range!.columns.isNotEmpty) {
        if (!column.isShow) continue;
        final visibleSubs = column.range!.columns
            .where((c) => c.isShow)
            .toList();
        if (visibleSubs.isEmpty) continue;
        final start = visibleIdx;
        final end = visibleIdx + visibleSubs.length - 1;
        if (visibleColumnIndex >= start && visibleColumnIndex <= end) {
          return column.copyWith(
            range: column.range!.copyWith(
              start: start,
              end: end,
              columns: visibleSubs,
            ),
          );
        }
        visibleIdx += visibleSubs.length;
      } else if (column.isShow) {
        visibleIdx++;
      }
    }
    return null;
  }

  List<TableColumnConfig> get _columnList {
    final columnList = <TableColumnConfig>[];

    for (final column in widget.listViewConfig.columns) {
      if (column.range != null && column.range!.columns.isNotEmpty) {
        if (!column.isShow) continue;
        for (final sub in column.range!.columns) {
          if (sub.isShow) columnList.add(sub);
        }
      } else if (column.isShow) {
        columnList.add(column);
      }
    }

    return columnList;
  }

  bool _isGroupedColumn(int visibleColumnIndex) =>
      _getGroupColumn(visibleColumnIndex) != null;

  int? _tableColumnIndexForKey(String key) {
    for (var i = 0; i < _columnList.length; i++) {
      if (_columnList[i].key == key) {
        return widget.listViewConfig.isHaveCheckBox ? i + 1 : i;
      }
    }
    return null;
  }

  double _rawColumnWidth(int actualColumnIndex) {
    if (widget.listViewConfig.isHaveCheckBox && actualColumnIndex == 0) {
      return 60.0;
    }

    final adjustedColumnIndex = widget.listViewConfig.isHaveCheckBox
        ? actualColumnIndex - 1
        : actualColumnIndex;
    if (adjustedColumnIndex >= _columnList.length) {
      return 100.0;
    }

    final columnConfig = _columnList[adjustedColumnIndex];
    if (widget.isUseMaxWidth && columnConfig.maxWidth != 1000.0) {
      return columnConfig.maxWidth.clamp(
        columnConfig.minWidth,
        columnConfig.maxWidth,
      );
    }
    return _localColumnWidths[columnConfig.key] ?? columnConfig.width;
  }

  double _getColumnWidth(int actualColumnIndex) {
    final raw = _rawColumnWidth(actualColumnIndex);
    final pinnedCount = widget.listViewConfig.fixedLeftColumns;
    if (_viewportWidth <= 0 || actualColumnIndex >= pinnedCount) {
      return raw;
    }

    var pinnedSum = 0.0;
    for (var i = 0; i < pinnedCount; i++) {
      pinnedSum += _rawColumnWidth(i);
    }
    final maxPinned = math.max(
      pinnedCount * 40.0,
      _viewportWidth - _minHorizontalScrollableArea,
    );
    if (pinnedSum <= maxPinned || pinnedSum <= 0) {
      return raw;
    }
    // Scale pinned columns so unpinned area stays scrollable.
    return raw * (maxPinned / pinnedSum);
  }

  double _pinnedColumnsWidth() {
    double width = 0;
    final pinnedCount = widget.listViewConfig.fixedLeftColumns;
    for (int i = 0; i < pinnedCount; i++) {
      width += _getColumnWidth(i);
    }
    return width;
  }

  /// Filter icon tap target with no hover/splash paint (header stays clean).
  Widget _filterButton({
    required VoidCallback onTap,
    required TableColumnConfig columnConfig,
  }) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child:
              widget.filterIcon?.call(columnConfig.isActiveFilter) ??
              SvgPicture.asset(
                'assets/actions/ico_filter.svg',
                package: 'tableview2',
                width: 14,
                height: 14,
              ),
        ),
      ),
    );
  }

  /// Hit targets for filter icons on pinned headers only. Passes through
  /// everywhere else so text selection still reaches the real header cells.
  /// Resize handles are re-hosted here so column drag still works above the
  /// overlay (which otherwise sits on top of the real header cells).
  Widget _buildPinnedHeaderFilterOverlay() {
    final pinnedCount = widget.listViewConfig.fixedLeftColumns;
    final children = <Widget>[];
    var left = 0.0;

    for (var tableColumn = 0; tableColumn < pinnedCount; tableColumn++) {
      final width = _getColumnWidth(tableColumn);
      final filterColumn = _filterColumnConfigForTableColumn(tableColumn);
      final resizeColumn = _resizeColumnConfigForTableColumn(tableColumn);
      final adjusted = widget.listViewConfig.isHaveCheckBox
          ? tableColumn - 1
          : tableColumn;
      final isGrouped = adjusted >= 0 && _isGroupedColumn(adjusted);

      // Grouped sub-header sits on row 1; ungrouped header merges all header rows.
      final top = isGrouped ? _headingRowHeightAt(0) : 0.0;
      final height = isGrouped ? _headingRowHeightAt(1) : _totalHeaderHeight;
      final resizeEdge = resizeColumn != null
          ? widget.resizeHandleWidth / 2
          : 0.0;

      children.add(
        Positioned(
          left: left,
          top: top,
          width: width,
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              const IgnorePointer(child: SizedBox.expand()),
              if (filterColumn != null)
                Positioned(
                  top: 0,
                  bottom: 0,
                  right: resizeEdge,
                  width: 22,
                  child: _filterButton(
                    onTap: () => widget.onFilter?.call(filterColumn),
                    columnConfig: filterColumn,
                  ),
                ),
              if (resizeColumn != null)
                Positioned(
                  top: 0,
                  bottom: 0,
                  right: -(widget.resizeHandleWidth / 2),
                  width: widget.resizeHandleWidth,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.resizeColumn,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onHorizontalDragStart: (_) =>
                          _onColumnResizeStart(resizeColumn),
                      onHorizontalDragUpdate: (details) =>
                          _onColumnResizeUpdate(resizeColumn, details),
                      onHorizontalDragEnd: (_) => _onColumnResizeEnd(),
                      child: const ColoredBox(color: Colors.transparent),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
      left += width;
    }

    return Stack(clipBehavior: Clip.none, children: children);
  }

  TableColumnConfig? _resizeColumnConfigForTableColumn(int tableColumn) {
    if (!widget.enableColumnResize) return null;
    if (widget.listViewConfig.isHaveCheckBox && tableColumn == 0) {
      return null;
    }
    final adjusted = widget.listViewConfig.isHaveCheckBox
        ? tableColumn - 1
        : tableColumn;
    if (adjusted < 0 || adjusted >= _columnList.length) return null;
    final config = _columnList[adjusted];
    if (config.range != null) return null;
    if (config.maxWidth <= config.minWidth) return null;
    return config;
  }

  /// Visible column config that owns the filter control for [tableColumn], or
  /// null when that pinned column has no filter.
  TableColumnConfig? _filterColumnConfigForTableColumn(int tableColumn) {
    if (widget.listViewConfig.isHaveCheckBox && tableColumn == 0) {
      return null;
    }
    final adjusted = widget.listViewConfig.isHaveCheckBox
        ? tableColumn - 1
        : tableColumn;
    if (adjusted < 0 || adjusted >= _columnList.length) return null;
    final config = _columnList[adjusted];
    return config.isFilter ? config : null;
  }
}

/// Notifies only the rows whose hover/selected highlight actually changed.
class _RowHighlightController {
  int hovered = -1;
  final Set<int> _selected = {};
  final Map<int, ValueNotifier<int>> _tokens = {};

  ValueNotifier<int> tokenFor(int rowIndex) {
    return _tokens.putIfAbsent(rowIndex, () => ValueNotifier<int>(0));
  }

  bool isHovered(int rowIndex) => rowIndex == hovered;

  bool isSelected(int rowIndex) => _selected.contains(rowIndex);

  void setHovered(int index) {
    if (hovered == index) return;
    final previous = hovered;
    hovered = index;
    _bump(previous);
    _bump(index);
  }

  void syncSelected(Set<int> selected) {
    if (_selected.length == selected.length &&
        _selected.containsAll(selected)) {
      return;
    }
    final toNotify = <int>{};
    for (final index in _selected) {
      if (!selected.contains(index)) toNotify.add(index);
    }
    for (final index in selected) {
      if (!_selected.contains(index)) toNotify.add(index);
    }
    _selected
      ..clear()
      ..addAll(selected);
    for (final index in toNotify) {
      _bump(index);
    }
  }

  void _bump(int index) {
    if (index < 0) return;
    final token = _tokens[index];
    if (token != null) token.value++;
  }

  void dispose() {
    for (final token in _tokens.values) {
      token.dispose();
    }
    _tokens.clear();
  }
}

class _RowHighlightBackground extends StatelessWidget {
  const _RowHighlightBackground({
    required this.controller,
    required this.rowIndex,
    required this.idleColor,
    required this.hoverColor,
    required this.selectedColor,
    required this.onEnter,
    required this.child,
  });

  final _RowHighlightController controller;
  final int rowIndex;
  final Color idleColor;
  final Color hoverColor;
  final Color selectedColor;
  final VoidCallback onEnter;
  final Widget child;

  Color _colorForRow() {
    if (controller.isSelected(rowIndex)) return selectedColor;
    if (controller.isHovered(rowIndex)) return hoverColor;
    return idleColor;
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      opaque: false,
      onEnter: (_) => onEnter(),
      child: ValueListenableBuilder<int>(
        valueListenable: controller.tokenFor(rowIndex),
        builder: (context, _, child) {
          return ColoredBox(
            color: _colorForRow(),
            child: SizedBox.expand(child: child),
          );
        },
        child: child,
      ),
    );
  }
}

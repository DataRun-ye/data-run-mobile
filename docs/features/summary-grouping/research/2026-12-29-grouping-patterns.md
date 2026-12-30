# Grouping and pivots on phones: established practice

> **Origin:** research by an agent on 2026-12-29 for the [summary grouping design](../design.md). Sources were read on
> that day; sections [8](#8-added-during-the-designs-revision-2026-12-29) and [9](#9-added-in-the-second-revision-2026-12-29) were added during the design's two revisions the same day. Each claim is marked **a source
> says**, with its link, or **inference**, which is the agent's reasoning. ODK and DHIS2 are not used as references.
> Research is evidence for the design, not authority over it.

## Scope

How spreadsheets, database apps and analytics apps let people group by several keys on a phone; how they lay out
nested groups and cross-tabs; and how data practice stops a total that means nothing. One question runs through it:
what stays usable at 360 dp.

## 1. Spreadsheets on phones

**Numbers (Apple), iPhone.**
- A source says a pivot table has three sections, Columns, Rows and Values. A tap on a field adds it, and "numeric
  fields are added to Values", other fields to Columns or Rows. A field is dragged "within a section to change the order
  of the fields", and one command swaps the column and row fields
  ([Apple: add and arrange pivot table data, iPhone](https://support.apple.com/guide/numbers-iphone/tanab792c2e4/ios)).
- A source says "Totals and Grand Totals are shown by default, but you can hide them", per field. Dates can be grouped
  "by year, year-month-day, or day of week". Values can show as a share of the grand total or as a running total
  ([Apple: change how pivot table data is sorted and grouped, iPhone](https://support.apple.com/guide/numbers-iphone/tan60cc92dcc/ios)).
- *Inference:* the one full pivot editor on a phone puts the field's type to work: a tap places a field where it
  usually belongs, and moving it is a second, rarer step.

**Excel.**
- A source says Excel for Android supports viewing PivotTables, but not refreshing or sorting and filtering them
  ([Microsoft: what's new in Excel on mobile platforms](https://support.microsoft.com/en-us/excel/what-s-new-in-excel-on-mobile-platforms)).
- A source says creating and editing PivotTables came to the iPad in January 2024, "tailored" to "the iPad's smaller
  screen and touch interface", with fields dragged between the sections of a field list. The post does not mention
  phones ([Microsoft Tech Community: introducing PivotTables on iPad](https://techcommunity.microsoft.com/blog/excelblog/introducing-pivottables-on-ipad/4014077)).
- A source says the default compact form "displays items from different row area fields in one column and uses
  indentation to distinguish between the items", leaving more room for numbers, with expand and collapse buttons.
  Subtotals sit at the top of each group by default. Empty cells can show a chosen text or stay blank
  ([Microsoft: design the layout and format of a PivotTable](https://support.microsoft.com/en-us/excel/design-the-layout-and-format-of-a-pivottable)).
- The same source says the tabular form shows one column per field and is easier to copy elsewhere.

**Google Sheets.**
- A source says totals are switched on per row or column group with "Show totals", groups can be sorted by their names
  or by aggregated values, and values can show as a share of a total
  ([Google: customize a pivot table](https://support.google.com/docs/answer/7572895?hl=en)).
- A source says, with Android chosen, that pivot tables are made by going "to sheets.google.com on a computer"
  ([Google: create and use pivot tables, Android](https://support.google.com/docs/answer/1272900?hl=en&co=GENIE.Platform%3DAndroid)).

*Inference:* the large spreadsheet makers leave full pivot editing off phones, or confine it to tablets. A phone
summary that works has to make most of the choices itself (defaults) and keep the person's choices few.

## 2. Database apps

**Airtable.**
- A source says grouping has "a maximum of 3 levels of grouping (1 main group and 2 subgroups)". Each group has a
  summary bar for number fields and a record count. Groups and subgroups collapse. Groups with no records can be shown or
  hidden. Single-select groups follow the option order
  ([Airtable: grouping records](https://support.airtable.com/docs/grouping-records-in-airtable)).
- The same source says grouping by a multi-select makes one group per exact combination of values; only the timeline
  view can split a record into each of its values' groups.
- The same source lists "some basic functionality on iOS and Android mobile apps".

**Notion.**
- A source says a board can add "a second layer of groups, called sub-groups", and empty groups can be hidden with
  "Hide empty groups" ([Notion: views, filters, sorts and groups](https://www.notion.com/help/views-filters-and-sorts);
  [Notion release notes, 2021-10-19](https://www.notion.com/releases/2021-10-19)).

*Inference:* two to three levels is the ceiling these products chose. Option order drives group order. A multi-select
is never a grouping key in a grid, which matches the app's rule
([summary_layout.dart:83-94](https://github.com/DataRun-ye/data-run-mobile/blob/b9a1b292922d4d1b733c3ef1bcf94929f5da738f/lib/features/form_summary/application/summary_layout.dart#L83-L94)).

## 3. Analytics apps on phones (Power BI)

- A source says that on phones "drill actions in matrix and table visuals are enabled through cell values only, not
  through column or row headers", and that a long tap on a value shows its tooltip with the drill actions
  ([Microsoft Learn: explore reports in the Power BI mobile apps](https://learn.microsoft.com/en-us/power-bi/consumer/mobile/mobile-reports-in-the-mobile-apps)).
- A source says some actions are only possible in focus mode on a phone (drill down, sort), "due to screen size
  constraints". "Revert" clears the person's exploration and returns to "the definition set when the report was
  created". "A filled in filter icon indicates there are active filters" ([Microsoft Learn: view reports optimized for
  your phone](https://learn.microsoft.com/en-gb/power-BI/explore-reports/mobile/mobile-apps-view-phone-report)).
- The same source describes "Show next level" (the next level alone) and "Expand to next level" (both levels).
- The first source says the report footer has a reset that returns filters and highlights "to their original state",
  and that bookmarks cannot be created in the mobile apps, only used.

*Inference:* the phone app is a viewer of an author's design. The author sets the shape, and the person explores within
it and can always return to the author's definition. The summary's form configuration plays the author's part.

## 4. Data practice: one aggregation, and totals that mean something

**Group-by, cross-tab and subtotals are one operation.**
- A source says GROUP BY gives only "zero-dimensional or one-dimensional answers". The cube operator generalizes
  group-by, cross-tabulation and subtotals over N dimensions, and marks the aggregated positions with a special `ALL`
  value ([Gray et al., "Data Cube", 1997](https://arxiv.org/abs/cs/0701155)).
- A source says `ROLLUP (e1, e2, …)` stands for every prefix of the list, down to the empty one, and "is commonly used
  for analysis over hierarchical data; e.g., total salary by department, division, and company-wide total"
  ([PostgreSQL: GROUPING SETS, CUBE and ROLLUP](https://www.postgresql.org/docs/current/queries-table-expressions.html)).
- *Inference:* nested groups with subtotals are a rollup over the keys in order, and a cross-tab is the same result with
  the last key turned sideways. One computed result can serve both shapes.

**Some numbers do not add up across every key.**
- A source says additive facts sum across every dimension, and semi-additive facts across some dimensions but not all.
  Balances are the common case: "additive across all dimensions except time"
  ([Kimball Group: additive, semi-additive, non-additive facts](https://www.kimballgroup.com/data-warehouse-business-intelligence-resources/kimball-techniques/dimensional-modeling-techniques/additive-semi-additive-non-additive-fact/)).
- A source says semi-additive measures "do not uniformly aggregate across all dimensions" and occur wherever snapshots
  of balances are kept over time. Analysis Services sets them per measure with functions such as FirstNonEmpty and
  LastNonEmpty (the first or last child along time that holds data). "ByAccount" takes the behaviour from the account
  type, so one measure can behave differently per account
  ([Microsoft Learn: define semiadditive behavior](https://learn.microsoft.com/en-us/analysis-services/multidimensional-models/define-semiadditive-behavior)).
- A source says "the balance of a quarter is not the sum of individual monthly balances", and that a period's balance is
  best taken from the last date that holds data, not the last date of the calendar
  ([SQLBI: semi-additive measures in DAX](https://www.sqlbi.com/articles/semi-additive-measures-in-dax/)).
- *Inference:* the movement form is the account-type case. One quantity field holds a flow for IN and OUT and a balance
  for opening and closing, so the declaration has to be per value of the movement type.

**One grain per table.**
- A source says "the grain establishes exactly what a single fact table row represents" and that "different grains must
  not be mixed in the same fact table"
  ([Kimball Group: grain](https://www.kimballgroup.com/data-warehouse-business-intelligence-resources/kimball-techniques/dimensional-modeling-techniques/grain/)).
- *Inference:* when the summary counts rows, a number from the record's header would be added once per row. It is no
  measure at the row unit.

## 5. Tables on small screens

- A source says horizontal scrolling is "somewhat acceptable for large tables on mobile screens", if "it must be
  apparent that there is more data beyond the horizontal fold"; a cut-off column is a better cue than dots. Sticky
  column headers help, and the leftmost row-header column should also stay fixed. Wordy tables may fit only two columns.
  Letting people choose which rows or columns appear works
  ([NN/g: mobile tables](https://www.nngroup.com/articles/mobile-tables/)).
- A source says "users have difficulty following tables with more than half a dozen columns no matter how big the
  screen", calls horizontal scrolling a poor choice, and recommends showing only enough in each row to choose it, with
  the rest on a detail page ([Hoober, UXmatters: designing mobile tables](https://www.uxmatters.com/mt/archives/2020/07/designing-mobile-tables.php)).
- A source says accordions let people "get the big picture before focusing on details". An expanded section should not
  scroll the page, and a persistent header lets people close it
  ([NN/g: accordions on mobile](https://www.nngroup.com/articles/mobile-accordions/)).
- A source says "the 'sticky header' pattern is helpful when displaying lists of grouped data"
  ([Android Developers: lists in Compose](https://developer.android.com/develop/ui/compose/lists)).

*Inference:* the two sources disagree on sideways scroll, and both hold at the extremes. A cross-tab on a phone stays
usable when its columns are few (a key with few values), the labels and headers are pinned, and the nested shape takes
every case with many values.

## 6. Filters

- A source says the lack of an overview of applied filters slowed people down and disoriented them in testing. On
  mobile the applied filters can sit "in a horizontally scrolling list above the product list", each with its own clear
  control and a "Clear all". 28 % of the sites it benchmarks show no overview
  ([Baymard: how to design applied filters](https://baymard.com/blog/how-to-design-applied-filters)).
- *Inference:* the summary's chips line with its «إعادة الضبط» already follows this. A grouping that differs from the
  form's default belongs in the same line, because it changes what each number means.

## 7. What this means for the design

All inferences, drawn from the sources above:

1. **Keys in order, at most three:** Airtable's cap, and the rollup's prefixes.
2. **Subtotals on the header line:** Excel's compact form saves width for numbers, which a 360 dp screen needs most.
3. **A cross-tab only for a key with few values,** with pinned labels and headers: NN/g and Hoober agree inside that
   limit.
4. **One measure in a cross-tab's cells:** a field in Values, as Numbers starts. Several measures stay in the nested
   shape.
5. **The form sets the default, the person explores, and reset returns to the form's default:** Power BI's revert.
6. **Additivity is declared, per measure and per value of a type:** Kimball's semi-additive facts and Analysis
   Services' account types. Grouping alone cannot stop a meaningless total.
7. **Drill-down from values, never from headers:** Power BI on phones. Headers keep sorting.
8. **One grain at a time:** Kimball. The row unit offers no header numbers.

## 8. Added during the design's revision (2026-12-29)

Read on the same day, for the revision that followed the [design review](2026-12-29-design-review.md). The Material
pages render by script; their text was read from the JSON content files the pages load.

**Additivity, as data practice names it.**
- A source says a semiadditive measure "can be aggregated along some, but not all, dimensions". Its example is "the
  quantity available for inventory", which can be added "along a geography dimension" but "cannot be aggregated along a
  time dimension because the measure represents a periodic snapshot". The aggregate function `None` is "Nonadditive":
  "No aggregation is performed". `FirstNonEmpty` "Retrieves the value of the first non-empty child member", `LastNonEmpty` that of the last, and
  `ByAccount` aggregates "according to the aggregation function assigned to the account type"
  ([Microsoft Learn: use aggregate functions](https://learn.microsoft.com/en-us/analysis-services/multidimensional-models/use-aggregate-functions)).
- A source says "some measures cannot be aggregated over certain dimensions, like time", for example bank balances. A
  measure names them in `non_additive_dimension`, whose `name` is "the time dimension … that the measure should not be
  aggregated over"; `window_choice` (`min` or `max`) and `window_groupings` (entities) pick a first or last value per
  entity ([dbt: measures](https://docs.getdbt.com/docs/build/measures)).
- A source says that in a periodic snapshot "the grain is the period, not the individual transaction"
  ([Kimball Group: periodic snapshot fact table](https://www.kimballgroup.com/data-warehouse-business-intelligence-resources/kimball-techniques/dimensional-modeling-techniques/periodic-snapshot-fact-table/)).
- *Inference:* a count taken at a moment is a snapshot. Kimball keeps snapshots apart from transactions, and every tool
  above declares "not across this dimension" on the measure, not on the values of a type. Taking a first or last value
  per entity needs an entity; the summary has none it can trust (see [the design's rejected options](../design.md#37-considered-and-rejected)).

**Material Design.**
- Data tables: "To reverse the sort order of a column, a user taps the header name or arrow icon"; an arrow next to the
  header's name shows the sorted column; "Pagination menus show a predefined list of options for the quantity of rows
  to display" ([Material 2: data tables](https://m2.material.io/components/data-tables)). Flutter's `DataColumn.onSort`
  is "called when the user asks to sort the table using this column"
  ([Flutter API](https://api.flutter.dev/flutter/material/DataColumn/onSort.html)).
- Chips: "On input chips, the trailing icon is required and must be used to remove the chip"; "Filter chips use tags or
  descriptive words to filter content"; "Input chips can work as custom filter chips"
  ([Material 3: chips](https://m3.material.io/components/chips)).
- Bottom sheets: "A modal bottom sheet … suitable for a menu … to help people focus on their available choices"
  ([Material 3: bottom sheets](https://m3.material.io/components/bottom-sheets)); "Modal bottom sheets present a set of
  choices while blocking interaction with the rest of the screen"
  ([Material 2: bottom sheets](https://m2.material.io/components/sheets-bottom)).
- Right to left: "In RTL languages, directional UI icons, like back and forward, should be mirrored"
  ([Material 3: bidirectionality](https://m3.material.io/foundations/layout/bidirectionality-rtl)). Flutter's
  `chevron_right` mirrors (`matchTextDirection`); `expand_more` does not
  ([Flutter API](https://api.flutter.dev/flutter/widgets/IconData/matchTextDirection.html)).
- Tooltips: "To show a tooltip, hover on the parent element on desktop, or tap and hold the element on mobile"
  ([Material 3: tooltips](https://m3.material.io/components/tooltips)).
- Expanding: Material 3 only says list items "can expand and collapse in a folder-like manner"
  ([Material 3: lists](https://m3.material.io/components/lists)). Flutter's `ExpansionTile` shows its arrow "on the right
  by default in left-to-right languages (i.e. the trailing edge)"
  ([Flutter API](https://api.flutter.dev/flutter/material/ExpansionTile-class.html)). Material 1's expansion panel has
  "an arrow that points down when collapsed and points up when expanded"
  ([Material 1: expansion panels](https://m1.material.io/components/expansion-panels.html), archived).
- Loading and empty: "Use indeterminate indicators to show that a process is happening, but the wait time is unknown"
  ([Material 3: progress indicators](https://m3.material.io/components/progress-indicators)); empty states "can include
  a list without list items, or a search that returns no results"
  ([Material 2: empty states](https://m2.material.io/design/communication/empty-states.html)).

**Group-by in database apps and spreadsheets, as people use it.**
- Airtable: "group your records by multiple fields by clicking the Add subgroup option"; "Delete a particular group or
  subgroup (Trash icon)"; "Collapse or expand all of the groups in the view"; "There is a summary bar at the top of
  every group … These summary bars let you see the subtotals of each grouping"
  ([Airtable: grouping records](https://support.airtable.com/articles/7361540623-grouping-records-in-airtable)).
- Notion: "Group: Group your data by the values in a property"; "Sub-group: Create a second layer of grouping within your
  existing groups"; "Hide empty groups"; to turn grouping off, "Select Remove grouping"
  ([Notion: views, filters, sorts and groups](https://www.notion.com/help/views-filters-and-sorts)). "Each group includes
  a toggle to the left, so you can quickly hide and show groups"
  ([Notion release notes, 2021-10-19](https://www.notion.com/releases/2021-10-19)).
- Excel: "Double-click a field in the values area of the PivotTable"; "The detail data that the value field is based on
  is placed on a new worksheet"; "Select the expand or collapse button next to the item"
  ([Microsoft: expand, collapse, or show details](https://support.microsoft.com/en-us/excel/expand-collapse-or-show-details-in-a-pivottable-or-pivotchart)).
  "The sort order applies to all the cells at the same level in the column that contains the cell"
  ([Microsoft: sort data in a PivotTable](https://support.microsoft.com/en-us/excel/sort-data-in-a-pivottable-or-pivotchart)).
- Google Sheets: "next to "Rows" or "Columns," click Add"; "To remove a field, click Remove"; "Double-click the cell you
  want to look at in more detail. You'll see a new sheet with the cell's source data"
  ([Google: create and use pivot tables](https://support.google.com/docs/answer/1272900?hl=en)).
- Numbers on iPhone: in a categorized table, "the summary row—a special row above each group (where the group name
  appears)"; "Tap the disclosure triangle on the left end of the group's summary row"; "The summary row remains visible
  even when the group is collapsed"
  ([Apple: intro to categories](https://support.apple.com/guide/numbers-iphone/intro-to-categories-tan7e3e9a388/ios);
  [Apple: modify category groups](https://support.apple.com/guide/numbers-iphone/change-category-groups-tan7cfc99b73/ios)).
- *Inference:* the common group-by on a phone or the web is one control to add a level, a delete icon beside each
  level, a summary line above each group that stays when the group is folded, a toggle at the group line's start, and
  a tap (or double-click) on a value that opens the rows behind it.

**Revision notes on [section 7](#7-what-this-means-for-the-design).** Item 1's "at most three" is Airtable's product limit; Notion offers one sub-group
layer, and the design caps part 1 at two keys. Item 7 (drill from values, never from headers) is not followed: the
app's line labels open their records today, and the design keeps that.

## 9. Added in the second revision (2026-12-29)

Read on the same day, for the revision that followed a check of the first.

**What "non-additive" means, and what a tool shows when a measure does not add up.**
- A source says "additive measures can be summed across any of the dimensions", "semi-additive measures can be summed
  across some dimensions, but not all", and "some measures are completely non-additive, such as ratios"
  ([Kimball Group: additive, semi-additive, non-additive facts](https://www.kimballgroup.com/data-warehouse-business-intelligence-resources/kimball-techniques/dimensional-modeling-techniques/additive-semi-additive-non-additive-fact/)).
- A source says "a nonadditive measure cannot be aggregated along any dimension in the measure group that contains the
  measure. Instead, the measure must be individually calculated for each cell". For the function `None`: "No
  aggregation is performed, and all values for leaf and nonleaf members in a dimension are supplied directly from the
  fact table … If no value can be read from the fact table for a member, the value for that member is set to null"
  ([Microsoft Learn: use aggregate functions](https://learn.microsoft.com/en-us/analysis-services/multidimensional-models/use-aggregate-functions)).
  The same page's `FirstNonEmpty` and `LastNonEmpty` retrieve a child's value ([section 8](#8-added-during-the-designs-revision-2026-12-29)).
- *Inference:* in both, *non-additive* means added on no dimension; a measure added on some is *semi-additive*. Neither
  tool blanks a cell because values mix: the semiadditive functions return a first or last value, as dbt's
  `window_choice` does ([section 8](#8-added-during-the-designs-revision-2026-12-29)), and only `None` leaves cells empty, on every dimension, wherever the fact table
  supplies no value. A cell that names a held-back sum has no model in these tools.

**Groups and sorting in Airtable.**
- A source says "Change the sorting order of a group or subgroup by selecting from the dropdown options"; a single
  select's groups follow the order of the options
  ([Airtable: grouping records](https://support.airtable.com/docs/grouping-records-in-airtable)).
- A source says that in a grid with automatic sorting on and records grouped, you "will be unable to manually reorder
  records within a group" ([Airtable: sorting records](https://support.airtable.com/docs/sorting-records-in-airtable-views)).
- *Inference:* the groups keep the order their own menu sets, and a view's sort orders the records inside each group.
  Neither page states the second part.

**Contrast of a component's state.**
- A source says a contrast of at least 3:1 against adjacent colours is needed for "visual information required to
  identify user interface components and states, except for inactive components or where the appearance of the
  component is determined by the user agent and not modified by the author"
  ([W3C: understanding SC 1.4.11 non-text contrast](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html)).
- *Inference:* a resting thumb that says a table scrolls identifies the table's state, so it needs 3:1. The app draws
  its own scrollbar, so the user-agent exception does not apply.

# Grouping and pivots on phones: established practice

> **Origin:** research by an agent on 2026-12-29 for the [summary grouping design](../design.md). Sources were read on
> that day. Each claim is marked **a source says**, with its link, or **inference**, which is the agent's reasoning.
> ODK and DHIS2 are not used as references. Research is evidence for the design, not authority over it.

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

*Inference:* the two views disagree on sideways scroll, and both hold at the extremes. A cross-tab on a phone stays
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
5. **The form sets the default, the person explores, and reset returns to the form's view:** Power BI's revert.
6. **Additivity is declared, per measure and per value of a type:** Kimball's semi-additive facts and Analysis
   Services' account types. Grouping alone cannot stop a meaningless total.
7. **Drill-down from values, never from headers:** Power BI on phones. Headers keep sorting.
8. **One grain at a time:** Kimball. The row unit offers no header numbers.

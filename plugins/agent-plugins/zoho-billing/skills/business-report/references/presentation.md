# The presentation

Used by business-report, Stage 2, after the user picked a connected presentation tool (or a file). Use only numbers from Stage 1.

## Outline

Show this outline first, with the theme, and wait for yes. One idea per slide, each titled with its finding ("Credit notes cancelled out Q4 sales"), not a label:

| # | Slide | Visual |
|---|---|---|
| 1 | **Title**: organization, period label and dates; "Figures from a test organization" if `mode` is test | Title layout |
| 2 | **Summary**: the verdict line and 4 KPIs (net billed, collected, money owed, DSO; MRR and NRR with subscriptions), each with its change | One short text block, one KPI per line |
| 3 | **Billed vs collected by month** | Column chart + takeaway |
| 4 | **Net revenue**: billed, credit notes, refunds, net billed, revenue earned, written off, against last period and last year | Table + takeaway |
| 5 | **Top customers and concentration** (top-5 share) | Table (top 5) + takeaway |
| 6 | **What sold**: top items and plans | Table (top 5) + takeaway |
| 7 | **Money owed as of <date>** by age, labelled a position on that date | Bar chart or table by age + top overdue customers |
| 8 | **Subscriptions** (if any): MRR by month, NRR and GRR, churn split | Line chart of MRR + takeaway |
| 9 | **Expenses** (if recorded) | Text, or table of the top 5 categories |
| 10 | **Findings and actions**, largest money at stake first | Up to 5 lines, each "finding → action" |

Skip a slide whose data is empty and say why. Customer names stay unless the user asks to remove them.

## Make it look professional

- **Theme**: a plain business theme. Offer 2 or 3 whose own description says business, corporate or minimal; never a playful, seasonal, kids' or picture-heavy one.
- **Charts and tables, not text columns**: trends as charts, breakdowns as tables. Pair each with a takeaway of at most 3 short lines (what it means, not the numbers again).
- **Short text**: at most 5 lines per block and about 12 words per line. Detail goes in speaker notes.
- **Numbers**: the same rounding everywhere (138.5M, 94.9%); the currency once, on the title or summary slide.
- **At most 8 table rows** per slide; split or cut to the top 5.
- **No empty boxes**: never use a layout with image or picture areas, since nothing fills them.

## Zoho Show

Tested live 2026-12:

1. **Theme**: call `ZohoShow_getthemes` with `{"query_params": {"fields": "theme_id,theme_name,description"}}`. Recommend **Classic**, whose layouts have no picture areas. Don't use **Corporate**: its multi-box layouts are built around picture placeholders, which stay empty and show through on the slide.
2. **Create**: `ZohoShow_createPresentation` with `{"body": {"file_name": "<organization> · <period label> financial report", "theme_id": "<theme_id>"}}`. Send `theme_id` as a string, because large numbers lose precision. Fill the title slide it returns with `ZohoShow_createSdkPresentationSlidesPopulate`.
3. **Slides**: add every other slide in one `ZohoShow_createSdkPresentationSlidesGenerate` call. Each slide is `{"title", "elements", "notes"}`, and each element holds exactly one of:
   - `{"chart": {"chart_type_hint": "COLUMN", "title": "...", "input": {"raw_text": "Month,Billed,Collected\nJul,55.6,53.2", "first_row_is_header": true}}}`
   - `{"table": {"input": {"raw_text": "Age|Amount|Share\n...", "first_row_is_header": true}}}`
   - `{"text": {"paragraphs": ["...", "..."]}}`

   The server picks the layout from the number of elements: 1 for a full slide, 2 for side by side. Never use `ZohoShow_createSdkPresentationSlidesCreate` with hand-picked layouts: that made empty picture boxes and text boxes stacked on top of each other.
4. **Check**: list every slide's objects in one `ZohoShow_getSdkPresentationDataList` call, with `{"path_variables": {"presentation_id": "<id>"}, "query_params": {"operations": [{"list_objects": {"container": {"slide_id": "<slide_id>"}, "max_results": 20}}, ...]}}`. A slide is broken if:
   - it has an object named "Picture Placeholder",
   - two text objects share the same box,
   - an object reaches past the slide's right or bottom edge, or
   - `result.summary` reported an overflow.

   Rebuild a broken slide, or tell the user which slide and why.

## Other tools and files

Use that tool's own steps, with the same outline and rules: native charts and tables when the tool has them, and no empty placeholders.

## After building

Give the link or file path, the theme, and the result of the check, slide by slide where something is wrong. Say that the layout was checked through the tool, not looked at.

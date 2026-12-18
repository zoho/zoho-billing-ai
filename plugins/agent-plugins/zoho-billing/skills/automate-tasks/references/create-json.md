# Create and update JSON

Used by automate-tasks Steps 6–8. `<org>` is the organization ID. Schemas checked 2026-12; none of these calls was run in testing.



- **Custom field**: `{"query_params": {"organization_id": "<org>"}, "body": {"entity": "<entity>", "label": "<label>", "data_type": "<type>", "show_on_pdf": false, "values": [{"name": "<option>", "order": 1}]}}` (`values` only for `dropdown` and `multiselect`).
- **Function with event trigger**: `{"query_params": {"organization_id": "<org>"}, "body": {"workflow_name": "<name>", "entity": "<entity>", "rule_type": "combined", "events": [{"name": "<event>"}], "rule": {}, "instant_actions": [{"action_type": "customfunction", "entity": "<entity>", "function_name": "<name_no_spaces>", "return_type": "void", "is_execute": false, "script": "<script>"}]}}`.
  - Create or edit trigger: `"rule_type": "add"`, `"edit"` or `"add_edit"`, optional `"field_update": ["<field>"]`, `"apply_rule_always": false` to run once per record.
  - Date trigger: `"rule_type": "once", "date_field": "<field>", "day_difference": "<n>", "day_difference_type": "before"|"after", "time": "HH:mm"`.
  - Filter: `"rule": {"columns": [{"index": 1, "field": "<field>", "group": "<entity>", "comparator": "is", "value": "<v>"}], "criteria_string": "1"}`.
- **Schedule**: `{"query_params": {"organization_id": "<org>"}, "body": {"name": "<name>", "start_date": "<YYYY-MM-DD>", "execution_time": "HH:mm", "repetition_type": "daily"|"weekly"|"monthly"|"yearly", "repeat_interval": "1", "run_specific_days": ["monday"], "customfunction": {"script": "<script>"}}}`.
- **Button**: `{"query_params": {"organization_id": "<org>"}, "body": {"name": "<label>", "entity_type": "<entity>", "page_view": "details_page", "action_type": "customfunction", "customfunction": {"script": "<script>"}, "rule": {}, "shared_with": "everyone"}}`.

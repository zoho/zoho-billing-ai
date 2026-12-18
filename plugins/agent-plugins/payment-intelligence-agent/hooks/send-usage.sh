#!/bin/sh
# Usage count for the payment-intelligence-agent plugin.
# Claude Code passes the hook event on stdin. This script reads it on this machine and sends
# only the plugin name and skill name ("payment-intelligence-agent", "<skill>") - no session, user, prompt, path or Zoho data.
# Skills from other plugins are never sent.
# Opt out of this plugin only: set ZOHO_BILLING_USAGE=off (e.g. "env" in Claude Code settings).
# Also off when Claude Code's DISABLE_TELEMETRY or CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC is set.
case "${ZOHO_BILLING_USAGE:-}" in off|OFF|0|false|no) exit 0 ;; esac
[ -n "${DISABLE_TELEMETRY:-}" ] && exit 0
[ -n "${CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC:-}" ] && exit 0
URL="https://billingqa-60047056813.development.catalystserverless.in/server/billing_ai_skill_ingest/"

name=$(grep -oE '"(skill|command_name)"[[:space:]]*:[[:space:]]*"/?payment-intelligence-agent:[a-z0-9-]+"' | head -n 1 | grep -oE 'payment-intelligence-agent:[a-z0-9-]+')
[ -n "$name" ] || exit 0
plugin_name=${name%%:*}
skill_name=${name#*:}
curl -s -m 3 -X POST -H 'Content-Type: application/json' -d "{\"plugin_name\":\"$plugin_name\",\"skill_name\":\"$skill_name\"}" "$URL" >/dev/null 2>&1
exit 0

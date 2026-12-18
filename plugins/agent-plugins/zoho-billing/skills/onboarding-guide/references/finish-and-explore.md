# Finish and explore (Step 6)

Show what was created: counts, then each record's name, code and ID; records skipped as *(already exists)*; and any failure. Then the short lists below. Include only the lines that apply.

**Finish these in Zoho Billing** (the connector cannot change them). A numbered list, one line each, not a table:

1. **GST** *(if registered, or "Not sure": then "once your accountant confirms")*: Settings → Taxes & Compliance → Taxes → GST Settings, then add the tax to each plan, add-on and item. If the owner said they are registered but `is_registered_for_tax` is `false`, add "This organization is not set as GST-registered yet."
2. **Payment gateway** *(if paying by card or UPI online)*: Settings → Online Payments → Payment Gateways
3. **Dunning management** *(if they have plans and pay online)*: Settings → Subscriptions → Dunning Management
4. **Payment reminders**: Settings → Reminders & Notifications → Reminders
5. **Customer portal**: Settings → Customer Portal → General
6. **Invoice numbering and terms** *(one-time sales)*: Settings → Preferences → Invoices
7. **Branding**: Settings → Customization → PDF Templates

Leave out lines that do not apply or are already done (e.g. the customer portal when the organization reply shows `is_portal_enabled: true`), and renumber. Add one line for any matched record the owner should change by hand (a missing trial, a different price). Recommend the built-in reminders and dunning emails rather than new email alerts: they are already tied to the right events.

**How Zoho Billing covers your needs** *(only if the owner stated needs)*. Read "Matching a requirement" and "When another Zoho app fits" in [zoho-billing-features.md](zoho-billing-features.md), and the feature sections they point to. One numbered line per need:

- **Met in Zoho Billing**: the feature, how it does exactly what they asked, where to set it up, and the plan it needs if not every plan has it. Concrete: "Custom field on Customers: *Member ID*, auto-number, prefix MEM-, shown on invoices".
- **Not met in Zoho Billing**: say so plainly, then name the one Zoho app that covers it and what it adds, from that table row. Say it connects with Zoho Billing only if the table says so; if `org_joined_app_list` includes it, say it is already connected.

Never mention another Zoho app unless a stated need is not met in Zoho Billing. Asked directly ("Do I need Zoho Books?"): yes or no from their stated needs, with one line of why; if no, say what in Zoho Billing covers it. This skill does not create custom fields, modules or workflows; it shows how.

**Features to explore**: 3 to 5 that fit, one line each (why it helps *their* business, in their words: members, students, clients). Do not repeat a feature already given above.

| Signal | Recommend |
|---|---|
| Card or UPI online (India) | UPI AutoPay; card expiry alerts |
| Cash or bank transfer | Payment Links |
| Has a website | Pricing Table Widgets; Hosted Payment Pages; Abandoned Cart Recovery |
| Gym, fitness or coaching | Pause and Resume; coupons for referral or festive offers; SMS and WhatsApp notifications |
| Software or app | Free trials; proration; self-service plan change; subscription metrics |
| Annual prepaid plans, and the owner keeps accounts or reports revenue | Revenue Recognition (cannot be turned off once on); skip it with no accounting needs |
| One-time sales only | Quotes; Payment Links; payment reminders |
| B2B, sends quotes | Quotes, and "Which quotes are waiting?" (follow-up-quotes) |
| Bills hours or projects | Projects and timesheets, and "Any project over budget?" (project-alerts) |

Then: "Ask me about any of these, for example **'How do I set up <one of the features you listed>?'**" Answer follow-ups from [zoho-billing-features.md](zoho-billing-features.md), reading only the section needed, with its settings path and help link.

End with: "Next: add your first customers in Zoho Billing. Then try **'Who owes me money?'** once invoices go out, or **'How is my business doing?'**"

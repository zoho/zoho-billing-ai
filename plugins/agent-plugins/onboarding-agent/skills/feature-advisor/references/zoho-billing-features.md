# Zoho Billing features to recommend

Used in Step 6 to (a) tell the owner where to finish settings this plugin cannot change, and (b) recommend the features that fit their business. Feature names follow zoho.com/in/billing/features. Settings paths follow the Zoho Billing help docs; where a path is not confirmed, say "in Zoho Billing settings" instead of inventing one. Help links are relative to `https://www.zoho.com/in/billing/help`.

**Plugin can** says what this plugin can already do for the feature, so a recommendation can end with something the owner can try right away.

## Contents

- Finish-setup settings (always check these)
- Features by area: catalog, billing, collections, checkout and portal, lifecycle, tax, reports and AI, customization, automation, integrations, projects and quotes
- Matching a requirement
- When another Zoho app fits
- Picking features for a business

---

## Finish-setup settings

| Setting | Why it matters | Where | Help |
|---|---|---|---|
| **GST** (India) | Invoices show tax correctly; required before e-invoicing | Settings → Taxes & Compliance → Taxes → GST Settings | /settings/compliance/taxes.html |
| **Payment gateway** | Lets plans charge cards, UPI or bank automatically. India: Zoho Payments, Razorpay, Paytm, ICICI Bank EazyPay, PayPal, Verifone, Stripe | Settings → Online Payments → Payment Gateways | /online-payments/ |
| **Payment reminders** | Automatic emails before and after the due date | Settings → Reminders & Notifications → Reminders | /settings/notifications/reminders.html |
| **Dunning management** | Retries failed payments (up to 3 times in 30 days), emails the customer, then leaves unpaid, cancels or moves to a free plan | Settings → Subscriptions → Dunning Management | /settings/subscriptions/dunning-management.html |
| **Card expiry alert** | Emails customers before their card expires | Settings → Customization → Email Notifications → Expiry & Cancellation → Card about to Expire | /settings/subscriptions/dunning-management.html |
| **Customer portal** | Customers pay, update payment methods and manage their own subscriptions | Settings → Customer Portal → General (automatic enablement); or per customer: Customers → More → Configure Customer Portal | /settings/customer-portal/customer-portal.html |
| **Branding** | Logo and details on invoices and emails | Settings → Customization → PDF Templates | /settings/customisation/templates.html |

Prefer the built-in reminders, dunning and card-expiry emails over building new email alerts or workflows: they are already wired to the right events.

---

## Features by area

### Catalog

| Feature | What it does | Fits | Where | Plugin can |
|---|---|---|---|---|
| **Pricing Table Widgets** | A pricing table to embed on your website; visitors compare plans and subscribe | Gym, SaaS, coaching | Product Catalog → Pricing Widgets → New (/product-catalog/pricing-widgets/overview.html) | — |
| **Discounts and coupons** | Flat or percentage off, once, for some cycles, or forever | Everyone; launch offers, referrals | Product Catalog → Coupons (/product-catalog/coupons/understanding-coupons.html) | — |
| **Free trials** | Trial days per plan, extensions, trial reminders | SaaS, gym, coaching | On the plan's Pricing tab (/product-catalog/plans/creating-plans.html) | Set at setup: onboarding-guide |
| **Pricing models** | Flat, volume or tiered pricing | SaaS, ISP | On the plan or add-on's Pricing tab (/product-catalog/plans/pricing-models.html) | — |
| **Price lists** | Custom rates for chosen customers | Agencies, B2B | Settings → Product Catalog → Products → Enable Price Lists (/product-catalog/price-lists.html) | — |

### Billing

| Feature | What it does | Fits | Where | Plugin can |
|---|---|---|---|---|
| **Metered billing** | Charges for usage on top of a base fee | ISP, utilities, SaaS/API | Settings → Subscriptions → Billing Preferences → Enable Metered Billing (/settings/preferences/metered-billing.html) | — |
| **Consolidated Billing** | One invoice for a customer's several subscriptions | Agencies, ISP, multi-product | Settings → Subscriptions → Billing Preferences | — |
| **Proration** | Fair charges or credits when a customer upgrades or downgrades mid-cycle | SaaS, ISP | Settings → Subscriptions → General → Prorated Billing (/settings/subscriptions/proration.html) | — |
| **Quotes (CPQ)** | Quotes that turn into subscriptions or invoices once accepted | Agencies, B2B, education | Quotes module (/sales/quote/) | Follow up waiting quotes: follow-up-quotes |
| **Advance Billing** *(early access, some plans)* | Invoices before the renewal date | ISP, education, gym | Settings → Subscriptions → Advance Billing | — |

### Collections

| Feature | What it does | Fits | Where | Plugin can |
|---|---|---|---|---|
| **UPI AutoPay** (India) | Charges subscriptions automatically through a UPI mandate. Works through Zoho Payments and Razorpay; switched on with the gateway and Zoho Billing support | Gym, coaching, media in India | Ask support; then on the subscription, Associate Payment Options (/online-payments/zoho-payments.html) | — |
| **Payment Links** | Collect any amount with a link; needs a gateway | Agencies, coaching | Payment Links (/payments/payment-links/) | — |
| **Record offline payments** | Log cash, cheque or bank transfer against an invoice so balances stay right | Anyone paid at the counter or by transfer | On the invoice: Record Payment | — |
| **Automatic Refunds** | Refunds on cancellation by usage or refund policy | SaaS, gym | Settings → Subscriptions → Automatic Refunds (/settings/subscriptions/automatic-refunds.html) | — |
| **Multi-currency** | Bill customers in their own currency at live rates | Exporters, global SaaS | Settings → Organization → Currencies (/settings/organization/currencies.html) | — |

### Checkout and portal

| Feature | What it does | Fits | Where | Plugin can |
|---|---|---|---|---|
| **Hosted Payment Pages** | Branded, secure checkout pages, embeddable on your site | Gym, SaaS, coaching | Settings → Hosted Payment Pages (/settings/hosted-payment-pages/) | — |
| **Abandoned Cart Recovery** | Emails a resume link to visitors who left checkout | Anyone selling online | Settings → Hosted Payment Pages → More → Enable Tracking (/settings/hosted-payment-pages/abandoned-cart-tracking.html) | — |
| **Self-service plan change** | Customers upgrade or downgrade in the portal | SaaS, gym | Settings → Customer Portal → Subscription Management; tick Plan Change on each plan (/settings/customer-portal/customer-portal-preferences.html) | — |

### Lifecycle

| Feature | What it does | Fits | Where | Plugin can |
|---|---|---|---|---|
| **Pause and Resume** | Pause billing instead of losing the customer | Gym (travel, injury), media, coaching | Settings → Subscriptions → General | — |
| **Cancellation reasons** | Collect why customers leave | Everyone | Settings → Subscriptions → Cancellation Preferences | — |

### Tax (India)

| Feature | What it does | Fits | Where |
|---|---|---|---|
| **e-Invoicing** | Generates IRN-compliant invoices; needs GST first | B2B above the e-invoicing limit | Settings → Taxes & Compliance → e-Invoicing (/sales/e-invoicing/set-up.html) |
| **Revenue Recognition** | Recognises prepaid revenue over the service period. Cannot be turned off once on | SaaS, education with annual prepaid plans | Settings → Module Settings → General → Revenue Recognition (/settings/preferences/revenue-recognition.html) |

### Reports and AI

| Feature | What it does | Fits | Where | Plugin can |
|---|---|---|---|---|
| **Subscription metrics** | MRR, ARR, churn, LTV, retention, dunning reports | SaaS, media, any growing business | Reports module (/reports/mrr-arr.html) | — |
| **AI in Billing (Zia)** | Ask Zia, insights, forecasting, anomaly detection, invoice risk, drafted emails | Everyone | Settings → AI Control Center (/ai/ai-features-overview.html) | — |
| **Mobile app** | Invoices, subscriptions and payments on Android and iOS | Owners on the move | zoho.com/in/billing/mobile | — |

### Customization: make Zoho Billing fit the business

Use these when the owner needs to record or show something the standard screens do not have. Availability and limits depend on the Zoho Billing plan (Standard, Premium, Enterprise); say "on higher plans" rather than promising a feature on every plan.

| Feature | What it is | Solves, for example | Where | Limits |
|---|---|---|---|---|
| **Custom fields** | Extra fields on customers, subscriptions and invoices, quotes, items/plans/add-ons, coupons, payments, credit notes, retainers and expenses. Types: text, long text, number, decimal, amount, percent, date, date-time, checkbox, email, phone, URL, dropdown, multi-select, lookup (link to another record), auto-number (MEM-1, MEM-2), attachment, image. Can be mandatory, unique, shown on the PDF (check it appears in the PDF template), or validated by a pattern | Member ID, student's batch, contract end date, PO number on invoices, "sales channel" dropdown, a signed form as an attachment | In Zoho Billing settings, on the module's own preferences (for a custom module: Settings → Custom Modules → Add Fields) | Standard 59 fields, Premium and Enterprise 135, split by type |
| **Custom modules** | A whole new record type with its own fields (the same types as custom fields, including lookups and attachments), list, permissions, custom views, buttons, validation rules and related lists, linked to customers or subscriptions | Class schedule and attendance, equipment or device register with serial numbers, site or service visits, member health forms, contracts | Settings → Custom Modules | Premium and Enterprise |
| **Custom views** | Saved filtered lists | "Annual members in Chennai", "Quotes over 1 lakh" | The list page's view menu | Standard 50, Premium 100 |
| **Reporting tags** | Tag transactions by branch, department or project to report on them | Profit by branch, sales by region | Settings → Organization Settings → Reporting Tags | Early access |
| **Transaction approvals** | Invoices, quotes or credit notes wait for a manager's approval before they go out | Discounts above a limit, big quotes | Settings → the module (for example Invoices) → Approvals: simple or multi-level | — |
| **Web tabs** | Open another web page or app inside Zoho Billing | A booking calendar or internal dashboard next to billing | Settings → Web Tabs | Premium and Enterprise |
| **Templates and branding** | Invoice, quote and email layouts | Show member ID or contract dates on the invoice | Settings → Customization → PDF Templates | — |

### Automation: let Zoho Billing act on its own

A **workflow rule** watches one module and fires when its trigger matches, then runs one or more **actions**. Settings → Automation.

| Part | What it does | Example |
|---|---|---|
| **Triggers** | A record is created, edited (optionally only when chosen fields change) or deleted; a date on the record is N days before or after (due date, expiry, next renewal, a custom date field); or billing events, and one rule can watch several: subscription created, activated, renewed, upgraded, downgraded, paused, resumed, cancelled, cancelling, expiring, expired, reactivated or unpaid; trial expiring; payment received, declined or refunded; card expiring or expired; invoice sent, updated or voided; customer added or updated | "3 days before a trial ends", "when a subscription is created, upgraded, downgraded or cancelled" |
| **Email alert** (action) | Emails the customer, the team or both from a template | Welcome email to new members; alert the account manager on a cancellation |
| **Field update** (action) | Sets a field's value | Mark a customer "VIP" once lifetime billing passes a value |
| **Webhook** (action) | Sends the record to another system's URL | Give door access when a gym membership starts; tell the app to switch on a plan |
| **Custom function** (action) | A Deluge script: read and change records, call other Zoho apps or APIs | Add a free month after the 12th renewal; create a task in Zoho Projects |
| **In-app notification** | Alerts users inside Zoho Billing | Notify finance about refunds |
| **Schedules** | Run a script daily, weekly, monthly or yearly, not tied to a record | A monthly usage import; a weekly overdue summary to the owner |
| **Custom buttons and links** | A button on a record that runs a script or opens a link | "Send to courier", "Open in our app" |

Limits by plan: Standard has 1 workflow rule per module and 500 webhooks a day; Premium has 10 per module, 1,000 custom-function runs and email alerts a day, 10 schedules; Enterprise is custom. Workflow rules do not run on imported invoices, and customer-created rules do not fire for customers who sign up through hosted payment pages.

Built-in reminders, dunning and card-expiry emails already cover the common payment cases: prefer them to a new workflow.

### Integrations

| Feature | What it does | Fits | Where |
|---|---|---|---|
| **Zoho CRM integration** | Syncs customers, quotes and deals with sales | Sales-led businesses | Settings → Integrations & Marketplace → Zoho Apps (/integrations/zoho-crm.html) |
| **SMS and WhatsApp notifications** | Send customers notifications by SMS or WhatsApp as well as email. Which events can go by WhatsApp depends on the integration: confirm fee or payment reminders there before promising them | Gym, coaching | Settings → Integrations & Marketplace (/integrations/whatsapp/whatsapp-integration.html) |
| **Other integrations** | Zoho Books, Zoho Desk, Zoho Analytics, Zoho Sign (quote signatures), Zapier, Slack and more | Varies | Settings → Integrations & Marketplace (/integrations/) |

### Projects and quotes (plugin skills)

| Feature | What it does | Fits | Plugin can |
|---|---|---|---|
| **Projects and timesheets** | Log hours and expenses against a customer's project, with an hourly rate per project, task or person, and bill them on an invoice next to subscriptions | Agencies, consultants, IT services. Time Tracking → Projects | "Any project over budget? What can I bill?" (project-alerts) |
| **Quotes** | Quotes for a new subscription, an upgrade, a one-time add-on or an invoice; accepted quotes convert | B2B, sales-led SaaS, agencies | "Which quotes are waiting? Follow up on them." (follow-up-quotes) |

---

## Matching a requirement

When the owner states a need, answer it with the **Zoho Billing way first**: the feature, how it solves the need, and where to set it up. Use the tables above. Common needs:

| The owner needs | Zoho Billing way |
|---|---|
| A field the forms do not have (member ID, PO number, contract end) | Custom field on that module; auto-number for IDs |
| A register of something that is not a customer or invoice (classes, devices, sites, contracts) | Custom module, linked to the customer by a lookup |
| Something to happen automatically on a billing event | Workflow rule with an email alert, field update, webhook or custom function; one rule can watch several events |
| A reminder N days before a date (renewal, contract end) | Workflow rule with a date trigger and an email alert; built-in renewal and expiry notifications may already cover it |
| Cash, cheque or bank transfer | Record offline payments; payment reminders |
| Something to happen every week or month | Schedule |
| Another system to know when someone subscribes, pays or cancels | Webhook (or a Zoho integration) |
| A manager to check documents before they go out | Transaction approvals |
| Reports by branch or department | Reporting tags (early access), or a custom field with custom views |
| Usage-based charges | Metered billing |
| Billing hours or project work | Projects and timesheets |
| Quotes and sign-off | Quotes, with Zoho Sign for e-signatures |
| Different prices for some customers | Price lists |
| Stock levels or warehouses, payroll, full accounting, a sales pipeline | Not in Zoho Billing: see "When another Zoho app fits" |

If a need is met only on a higher plan, say which. If Zoho Billing cannot meet it, see the next section.

## When another Zoho app fits

Mention another Zoho app **only** when the owner has a need that Zoho Billing does not cover, never as a general tip, and never for a need Billing already meets. Name one app per need, say in one line what it adds, and note that it connects with Zoho Billing.

| Need Zoho Billing does not cover | Zoho app | Why | Connects with Billing |
|---|---|---|---|
| Full accounting: chart of accounts, bank feeds and reconciliation, balance sheet and profit and loss, bills from suppliers, GST or VAT return filing | Zoho Books | Billing sends invoices and collects payments; Books keeps the books | Yes: invoices and payments sync |
| Stock levels, warehouses, serial or batch numbers, purchase orders, shipping | Zoho Inventory | Billing sells items but does not track stock | Not confirmed: say only that it uses the same Zoho account |
| Salaries and payslips | Zoho Payroll | Billing has no payroll | Not confirmed: same Zoho account only |
| Employee expense claims and travel | Zoho Expense | Billing records expenses to bill customers, not staff claims | Not confirmed: same Zoho account only |
| Leads, deals and a sales pipeline | Zoho CRM | Billing starts when the deal is won; CRM manages the sale before it | Yes: customers, quotes and deals sync |
| An online shop with a product catalog and cart | Zoho Commerce | Billing's hosted pages sell plans, not a full storefront | Not confirmed: same Zoho account only |
| Support tickets | Zoho Desk | Billing has no ticketing | Yes |

If a need is half met (for example serial numbers can be kept in a custom module, but stock levels cannot), give the Billing way for the part it covers and the other app for the rest.

Never mention Zoho Invoice to a Zoho Billing customer: Billing already does everything Invoice does.

---

## Picking features for a business

Recommend **3 to 5** features, never the whole list: a short list that fits gets read, a long one gets skipped. Choose from what the owner told you:

| Signal from the interview | Recommend |
|---|---|
| Pays online by card or UPI (India) | Payment gateway, UPI AutoPay, Dunning management, Card expiry alert |
| Cash or bank transfer | Payment reminders, Payment Links, Customer portal |
| Has a website | Pricing Table Widgets, Hosted Payment Pages, Abandoned Cart Recovery |
| Gym, fitness, coaching | Pause and Resume, Customer portal, Discounts and coupons (referral or festive offers), SMS and WhatsApp notifications |
| Software or app | Free trials, Proration, Self-service plan change, Subscription metrics |
| Usage or metered charges | Metered billing |
| Annual prepaid plans | Revenue Recognition (mention it cannot be turned off) |
| B2B, agency or quotes | Quotes, Price lists, Consolidated Billing |
| Bills hours or projects | Projects and timesheets |
| Customers in other countries | Multi-currency |
| Uses Zoho CRM | Zoho CRM integration |

For each pick, write one line: the feature, why it helps **this** business (use their words: "members", "students", "clients"), and where to turn it on. If the plugin can already do something with it, end with the request to try, for example: "Try: 'Remind members automatically 3 days before the due date'."

Do not claim a feature is on, free or available on every plan. Early-access features say so.

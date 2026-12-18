# Setup plan layout and approval (Step 4)

Map billing periods like this:

| Period | `interval` | `interval_unit` |
|---|---|---|
| Monthly | 1 | `months` |
| Quarterly | 3 | `months` |
| Half-yearly | 6 | `months` |
| Annual | 1 | `years` |

Show the plan in this layout (all prices in the organization's currency; say which once):

> **Setup plan for <business> in <organization> (<mode> mode)**
>
> **Products** · Gym Membership · Personal Training
>
> **Plans** (renew automatically)
>
> | # | Plan | Price | Every | Code |
> |---|---|---|---|---|
> | 1 | Gym Monthly | 1,500 | 1 month | gym-monthly |
> | 2 | Gym Quarterly *(from website)* | 4,000 | 3 months | gym-quarterly |
>
> Joining fee 500 on gym plans · No free trial
>
> **Add-ons** (sold with a plan; one-time or every period)
>
> | # | Add-on | Price | For plans | Code |
> |---|---|---|---|---|
> | 1 | PT 10 Sessions | 5,000 once | All gym plans | pt-10-sessions |
>
> **Items** (sold on their own, on one-time invoices)
>
> | # | Item | Price | Type |
> |---|---|---|---|
> | 1 | Consultation (1 hour) | 2,000 | service |
>
> **Missing:** price for Gym Half-yearly. I'll leave that plan out unless you give one.
>
> **You'll finish these in Zoho Billing settings:** taxes, payment gateway, reminders, customer portal (details after setup).

Items have no code field: never show a code column for them. Plans without a confirmed price go under **Missing**.

Ask for approval. With the multiple-choice tool: "Create this setup?" → `Create all` · `Change something` · `Not now` (after a change, show the updated plan and ask again). Without it:

> **Nothing has been created yet.** Reply with one of these:
> - `create all`: create everything above, in order
> - `change 2 to 4,200`: change an item, then I'll show the plan again
> - `skip 3`: leave an item out
> - `none`: stop here

If `live`, add above the menu: "<organization> is a live organization: these records will be visible to your team and on customer invoices."

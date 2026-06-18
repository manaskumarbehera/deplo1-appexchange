# Deplo1 — Salesforce AppExchange product

> **Separate from the Deplo1 app.** This project (`deplo1-appexchange`) is the **Salesforce managed
> package** that gets listed on the AppExchange and installed into a customer's org. It is **not** part
> of the Deplo1 deployment tool (`../Deplo1-MVP`), and the Deplo1 tool does not depend on it. They meet
> only at the licensing/identity layer described below.
>
> Generated 2026-06-18. Status: **packaging scaffold + first field**, pre-security-review.
>
> **📋 This file is the instruction source for the coding agent (GitHub Copilot) building this package.**
> Read §1–§7 for context and constraints, then execute the tasks in **§8**. Do not deviate from the
> guardrails in §8.1.

---

## 1. What this package is (and is not)

| | This package (`deplo1-appexchange`) | The Deplo1 tool (`Deplo1-MVP`) |
| --- | --- | --- |
| What | A Salesforce **managed package** (AppExchange listing) | A local app + `deplo1` CLI that runs the deploy loop |
| Where it lives | Installed in the customer's org | The developer's machine (localhost + CLI) |
| Purpose | **Licensing + per-user enablement** (and any in-org UI the product needs) | retrieve → commit/PR → validate → deploy, via `sf`/`git`/`gh` |
| Reaches Salesforce via | it *is* Salesforce metadata | the `sf` CLI seam (`lib/sf.ts`) — never direct API |

The two are deliberately decoupled: the tool works against any org the `sf`/`gh` CLIs are authed to;
the package is how the **business** licenses and identifies Deplo1 users inside an org.

## 2. Package contents

Current:
- **`IsDeplo1User__c`** — checkbox on the **User** object, label **"Deplo1 User"**. Marks a Salesforce
  user as a licensed Deplo1 user (a seat). In the managed package this becomes the **namespaced**
  `deplo1__IsDeplo1User__c`.
  - Source: `force-app/main/default/objects/User/fields/IsDeplo1User__c.field-meta.xml`
  - Created (unmanaged, for dev/validation) in Deplo1Partner via the Salesforce DX MCP on 2026-06-18
    (`CustomField User.IsDeplo1User__c`, deploy `0AfWV000008maO40AI`).

Planned (later, as the product needs them):
- A permission set granting access to any package components.
- License-check Apex/UI only if required (kept minimal — see §6).

## 3. Licensing model

- **AppExchange License Management App (LMA)** manages seats/subscriptions for the listing. Licensing is
  **not** custom code — it is delegated to the AppExchange/LMA.
- **`IsDeplo1User__c`** flags which Salesforce users in the installed org are Deplo1 users (per-user
  enablement), complementing the org-level LMA license.

## 4. Identity (how a person becomes a Deplo1 user)

Two complementary layers, bridged by SSO (see `../Deplo1-MVP/docs` + project memory `identity-model`):
- **GitHub** is the identity/authz authority for the Deplo1 **app** (login, users, roles, security
  boundary).
- **This package** (`IsDeplo1User__c` + LMA) is the **Salesforce-org-side** licensing + per-user
  enablement.
- **SSO** maps a GitHub identity ↔ a Salesforce user. *(Open question — see `open-questions` memory; the
  exact mapping is the hardest part and is not yet designed.)*

## 5. Build & packaging (2GP, later)

1. Develop metadata as source in this project (`force-app/`).
2. Dev Hub + a namespace → create a **second-generation managed package**
   (`sf package create` / `sf package version create`).
3. Install package versions into scratch/dev orgs to test.
4. Submit for **AppExchange security review** (see §6) before public listing.

*(Not done yet — this project currently holds the field source + this spec. No package/namespace created.)*

## 6. Constraints carried over from the Deplo1 ethos

- **Keep it tiny.** A ≤6-person team must maintain this; prefer declarative metadata over Apex, and the
  LMA over custom licensing. (See memory `team-and-scale`.)
- **AppExchange security review is a real gate** — weeks of effort; plan for it, don't be surprised.
- **No bloat:** the package contains only what the product genuinely needs (licensing field + minimal
  enablement), not a governance/RBAC system.

## 7. Listing (to be filled in)

- Category, summary, pricing tier, support URL, demo org — TBD with the market positioning
  (`../Deplo1-MVP/docs/MARKET-PHASE-ORDERING.md`).

---

## 8. Instructions for the coding agent (GitHub Copilot)

**Objective:** turn this project into a publishable Deplo1 managed package (2GP), starting from the
`IsDeplo1User__c` field that already exists, doing the *minimum* needed — no more.

### 8.1 Guardrails (do NOT violate)
- **Stay separate from Deplo1.** Work only inside `deplo1-appexchange/`. Never edit, import from, or make
  this package depend on `../Deplo1-MVP`. The Deplo1 tool reaches Salesforce only via its `sf` CLI seam;
  this package is unrelated to that code.
- **Declarative over code.** Prefer metadata; add Apex only if the product genuinely needs it. A ≤6-person
  team must maintain this forever.
- **Licensing = LMA, not custom code.** Do not build a custom license/seat engine. Use the AppExchange
  License Management App; `IsDeplo1User__c` is only the per-user enablement flag.
- **No governance/RBAC/bloat.** Only ship what the product needs (the field + a permission set + minimal
  enablement).
- **Ask before destructive or org-changing actions** (deleting metadata, deploying to a production org).
  Develop against a scratch/dev org, never the partner production org.

### 8.2 Tasks (in order)
1. **Namespace:** register a namespace (e.g. `deplo1`) in the Dev Hub and set it in `sfdx-project.json`.
   The field's API name then becomes `deplo1__IsDeplo1User__c`.
2. **Permission set:** add `force-app/main/default/permissionsets/Deplo1_User.permissionset-meta.xml`
   granting read/edit on `IsDeplo1User__c` (and any future package components).
3. **Scratch org dev loop:** `sf org create scratch` → `sf project deploy start` → verify the field +
   permission set. (Scratch orgs require the Dev Hub.)
4. **Create the managed package:**
   `sf package create --name "Deplo1" --package-type Managed --path force-app`.
5. **Create a version:** `sf package version create --package "Deplo1" --installation-key-bypass --wait 20 --code-coverage`.
6. **Install & test** the version in a fresh scratch org; confirm the namespaced field + permission set.
7. **LMA:** register the package with the License Management App; define the license (seats).
8. **Security review prep:** run Salesforce Code Analyzer (`sf code-analyzer run`) clean; complete the
   AppExchange security review checklist before any public listing.

### 8.3 Acceptance criteria
- A managed 2GP package version installs cleanly into a fresh scratch org.
- It contains `deplo1__IsDeplo1User__c` on User + the `Deplo1_User` permission set, and nothing
  unnecessary.
- LMA license defined; Code Analyzer clean; security-review checklist complete.
- Zero coupling to `../Deplo1-MVP`.

### 8.4 Do NOT
- Do not implement custom licensing/billing (use LMA).
- Do not add Apex unless a task above requires it.
- Do not deploy to or modify the production partner org (`Deplo1Partner`) — the existing unmanaged
  `IsDeplo1User__c` there is intentional dev residue; leave it.
- Do not touch `../Deplo1-MVP`.

---

*This document is the product spec for the AppExchange package. The deployment tool that customers use
day-to-day is the separate Deplo1 app; this package is the licensing/identity layer that makes Deplo1 a
commercial Salesforce product.*

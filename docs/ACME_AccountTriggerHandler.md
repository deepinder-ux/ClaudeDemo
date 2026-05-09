# ACME_AccountTriggerHandler

## Overview

`ACME_AccountTriggerHandler` is the single dispatch point for all Account trigger events in the ACME org. It implements the **trigger handler pattern** mandated by `CLAUDE.md` ("one trigger per object") — `ACME_AccountTrigger` instantiates this class and calls `run()`, which routes to a context-specific method (`beforeInsert`, `afterUpdate`, etc.).

Business logic does **not** live in the handler itself. Each context method is an **extension point** that should call out to `ACME_AccountHelper` (or another service class). This keeps the handler small, predictable, and easy to read as the surface area for new trigger behavior.

- **API version:** 66.0
- **Sharing:** `with sharing`
- **Author:** Claude Code
- **Since:** 2026-05-07
- **Source:** `force-app/main/default/classes/ACME_AccountTriggerHandler.cls`
- **Trigger:** `force-app/main/default/triggers/ACME_AccountTrigger.trigger`

## Architecture

```
ACME_AccountTrigger  ──run()──▶  ACME_AccountTriggerHandler  ──delegate──▶  ACME_AccountHelper
                                          │                                        │
                                          │                                        ▼
                                          ▼                                  validateRequiredFields(...)
                                  context dispatch                          (and future helpers)
```

The handler owns **dispatch only**; the helper owns **rules**. To add a new behavior:

1. Pick the right context method on the handler (e.g., `afterUpdate`).
2. Add a call to a new method on `ACME_AccountHelper`.
3. Implement the rule in the helper, fully bulkified.
4. Cover both layers in `ACME_AccountTriggerHandlerTest`.

## Methods

### `run()`

Entry point invoked by `ACME_AccountTrigger`. Inspects `Trigger.isBefore` / `Trigger.isAfter` and the DML operation flags, then calls the matching context method.

**Known limitation:** calling `run()` outside a trigger context throws `NullPointerException` because `Trigger.isBefore` is `null` (not `false`) when there is no active trigger. This is exercised — and currently fails — by `ACME_AccountTriggerHandlerTest.handler_directInstantiation_noContextDoesNothing`.

### `beforeInsert(List<Account> newAccounts)`

Validates required fields on inserts. Delegates to `ACME_AccountHelper.validateRequiredFields`. Errors are attached to individual records via `addError()` so partial-success inserts (`Database.insert(records, false)`) behave correctly.

| Parameter | Type | Description |
|---|---|---|
| `newAccounts` | `List<Account>` | Records being inserted (typically `Trigger.new`). |

### `beforeUpdate(List<Account> newAccounts, Map<Id, Account> oldMap)`

Re-runs required-field validation on update so users cannot blank out `Industry` or `BillingCountry` after creation. `oldMap` is accepted for future field-change comparisons (e.g., reject Region downgrades).

| Parameter | Type | Description |
|---|---|---|
| `newAccounts` | `List<Account>` | Updated record state (`Trigger.new`). |
| `oldMap` | `Map<Id, Account>` | Pre-update state keyed by Id (`Trigger.oldMap`). |

### `beforeDelete(Map<Id, Account> oldMap)`

Extension point — currently a no-op. Add cross-record blocks here (e.g., refuse delete on `Strategic_Account__c = true`).

### `afterInsert(Map<Id, Account> newMap)`

Extension point — currently a no-op. Typical uses: seed `Health_Snapshot__c` rows, enqueue an integration via `Queueable`.

### `afterUpdate(Map<Id, Account> newMap, Map<Id, Account> oldMap)`

Extension point — currently a no-op. Typical uses: propagate `Region__c` changes to child `Project__c` records, recalc `Health_Score__c` via Queueable.

### `afterDelete(Map<Id, Account> oldMap)`

Extension point — currently a no-op. Use for archival writes or external-system tombstone events.

### `afterUndelete(Map<Id, Account> newMap)`

Extension point — currently a no-op. Use to re-link soft-deleted dependents.

## Examples

### The trigger that drives the handler

```apex
trigger ACME_AccountTrigger on Account (
    before insert, before update, before delete,
    after insert,  after update,  after delete, after undelete
) {
    new ACME_AccountTriggerHandler().run();
}
```

### Adding a new before-update rule

Block clearing `Region__c` once it is set:

```apex
// In ACME_AccountTriggerHandler.beforeUpdate(...)
public void beforeUpdate(List<Account> newAccounts, Map<Id, Account> oldMap) {
    ACME_AccountHelper.validateRequiredFields(newAccounts);
    ACME_AccountHelper.preventRegionClear(newAccounts, oldMap); // new
}
```

```apex
// In ACME_AccountHelper
public static void preventRegionClear(
    List<Account> newAccounts,
    Map<Id, Account> oldMap
) {
    for (Account a : newAccounts) {
        Account prior = oldMap.get(a.Id);
        if (prior != null
            && String.isNotBlank(prior.Region__c)
            && String.isBlank(a.Region__c)) {
            a.Region__c.addError('Region cannot be cleared once set.');
        }
    }
}
```

### Bulk-safety contract

The handler must process a 200-record batch without exceeding governor limits. Tests live in `ACME_AccountTriggerHandlerTest.beforeInsert_bulk200Accounts_allInsert` and the mixed-success variant. Any new logic must be bulkified — no SOQL or DML inside per-record loops.

## Dependencies

| Dependency | Type | Purpose |
|---|---|---|
| `ACME_AccountTrigger` | Apex Trigger | Sole legitimate caller of `run()`. |
| `ACME_AccountHelper` | Apex Class | Owns validation logic; called from `beforeInsert` / `beforeUpdate`. |
| `Account` | Standard SObject | Subject of all dispatch. Custom fields used by extension points: `Region__c`, `Strategic_Account__c`, `Health_Score__c`. |

## Test Coverage

- **Test class:** `ACME_AccountTriggerHandlerTest`
- **Coverage:** 100% (per last `sf apex run test --code-coverage` run)
- **Notable cases:** before-insert validation (blank/null/missing fields), bulk 200-record insert, mixed-success bulk insert, before-update blanking guard, after-update / delete / undelete smoke tests.

## Open Issues

1. `run()` throws `NullPointerException` when invoked outside a trigger context. Suggested fix: guard with `if (!Trigger.isExecuting) { return; }` at the top of the method.
2. `ACME_AccountHelper` lines 35–36 are uncovered (80% coverage) — recommend adding a test that exercises that branch.

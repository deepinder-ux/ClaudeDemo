/**
 * @description Trigger handler for Account. The single ACME_AccountTrigger
 *              dispatches every event to this class via `run()`, which routes
 *              to a context-specific method. Each context method is the
 *              extension point for new behavior — add a call to a method on
 *              ACME_AccountHelper, never put business logic here.
 *
 *              All seven trigger contexts are present so the framework is
 *              ready for future work; currently only beforeInsert and
 *              beforeUpdate do anything (validation).
 *
 * @author      Claude Code
 * @since       2026-05-07
 */
public with sharing class ACME_AccountTriggerHandler {
  /**
   * @description Entry point called by ACME_AccountTrigger. Inspects the
   *              Trigger system context and dispatches to the matching
   *              context method. Direct callers outside a trigger context
   *              will currently de-reference null Trigger flags — this
   *              method is intended to be invoked only by ACME_AccountTrigger.
   * @example
   *   trigger ACME_AccountTrigger on Account (
   *     before insert, before update, before delete,
   *     after insert,  after update,  after delete, after undelete
   *   ) {
   *     new ACME_AccountTriggerHandler().run();
   *   }
   */
  public void run() {
    if (Trigger.isBefore) {
      if (Trigger.isInsert) {
        beforeInsert(Trigger.new);
      } else if (Trigger.isUpdate) {
        beforeUpdate(Trigger.new, (Map<Id, Account>) Trigger.oldMap);
      } else if (Trigger.isDelete) {
        beforeDelete((Map<Id, Account>) Trigger.oldMap);
      }
    } else if (Trigger.isAfter) {
      if (Trigger.isInsert) {
        afterInsert((Map<Id, Account>) Trigger.newMap);
      } else if (Trigger.isUpdate) {
        afterUpdate(
          (Map<Id, Account>) Trigger.newMap,
          (Map<Id, Account>) Trigger.oldMap
        );
      } else if (Trigger.isDelete) {
        afterDelete((Map<Id, Account>) Trigger.oldMap);
      } else if (Trigger.isUndelete) {
        afterUndelete((Map<Id, Account>) Trigger.newMap);
      }
    }
  }

  /**
   * @description before-insert hook. Delegates required-field validation
   *              to ACME_AccountHelper. Errors are added to records via
   *              SObject.addError() and abort the insert for offending rows.
   * @param newAccounts Records being inserted (Trigger.new). Must not be null.
   */
  public void beforeInsert(List<Account> newAccounts) {
    ACME_AccountHelper.validateRequiredFields(newAccounts);
  }

  /**
   * @description before-update hook. Re-runs required-field validation so
   *              users cannot blank out Industry or BillingCountry after
   *              creation. oldMap is accepted for future field-change
   *              comparisons (e.g., block Region downgrades).
   * @param newAccounts Updated record state (Trigger.new).
   * @param oldMap Pre-update record state keyed by Id (Trigger.oldMap).
   */
  public void beforeUpdate(List<Account> newAccounts, Map<Id, Account> oldMap) {
    ACME_AccountHelper.validateRequiredFields(newAccounts);
  }

  /**
   * @description before-delete extension point. Currently a no-op. Add
   *              cross-record checks here — e.g., block Strategic_Account__c
   *              deletion by calling a helper that throws via addError().
   * @param oldMap Records being deleted, keyed by Id (Trigger.oldMap).
   */
  public void beforeDelete(Map<Id, Account> oldMap) {
  }

  /**
   * @description after-insert extension point. Currently a no-op. Use for
   *              child-record creation (e.g., seed Health_Snapshot__c) or
   *              outbound integrations queued via Queueable.
   * @param newMap Inserted records keyed by Id (Trigger.newMap).
   */
  public void afterInsert(Map<Id, Account> newMap) {
  }

  /**
   * @description after-update extension point. Currently a no-op. Typical
   *              uses: propagate Region__c changes to child Project__c
   *              records, recalculate Health_Score__c via Queueable.
   * @param newMap Post-update records keyed by Id (Trigger.newMap).
   * @param oldMap Pre-update records keyed by Id (Trigger.oldMap).
   */
  public void afterUpdate(Map<Id, Account> newMap, Map<Id, Account> oldMap) {
  }

  /**
   * @description after-delete extension point. Currently a no-op. Use for
   *              archival writes or external-system tombstone events.
   * @param oldMap Records that were deleted, keyed by Id (Trigger.oldMap).
   */
  public void afterDelete(Map<Id, Account> oldMap) {
  }

  /**
   * @description after-undelete extension point. Currently a no-op. Use to
   *              re-link soft-deleted dependents or replay external events.
   * @param newMap Restored records keyed by Id (Trigger.newMap).
   */
  public void afterUndelete(Map<Id, Account> newMap) {
  }
}

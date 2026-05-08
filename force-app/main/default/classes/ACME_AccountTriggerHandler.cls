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
   * @description Entry point called by ACME_AccountTrigger. Routes to the
   *              correct context method based on Trigger system context.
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

  public void beforeInsert(List<Account> newAccounts) {
    ACME_AccountHelper.validateRequiredFields(newAccounts);
  }

  public void beforeUpdate(List<Account> newAccounts, Map<Id, Account> oldMap) {
    ACME_AccountHelper.validateRequiredFields(newAccounts);
  }

  public void beforeDelete(Map<Id, Account> oldMap) {
    // Extension point — add cross-record checks (e.g., block strategic
    // account deletion) by calling ACME_AccountHelper from here.
  }

  public void afterInsert(Map<Id, Account> newMap) {
    // Extension point — e.g., create child Health_Snapshot__c records.
  }

  public void afterUpdate(Map<Id, Account> newMap, Map<Id, Account> oldMap) {
    // Extension point — e.g., propagate Region__c changes to child Projects.
  }

  public void afterDelete(Map<Id, Account> oldMap) {
    // Extension point — e.g., archive related records.
  }

  public void afterUndelete(Map<Id, Account> newMap) {
    // Extension point — e.g., re-link soft-deleted dependents.
  }
}

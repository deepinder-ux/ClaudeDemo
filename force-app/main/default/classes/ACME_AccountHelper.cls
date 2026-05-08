/**
 * @description Business logic for the Account trigger framework. Holds the
 *              validation and field-population behaviors invoked by
 *              ACME_AccountTriggerHandler. Pure, stateless, bulkified.
 *
 *              Currently exposes one validator (`validateRequiredFields`) used
 *              on before-insert and before-update. Add new helpers here as
 *              new behaviors are needed; the handler remains the only caller.
 *
 * @author      Claude Code
 * @since       2026-05-07
 */
public with sharing class ACME_AccountHelper {
  /**
   * @description Field-level validation: BillingCountry and Industry must
   *              both be populated. Errors are attached to the record via
   *              `addError` so Salesforce surfaces them inline on the page
   *              layout and the DML save reports them in `SaveResult`.
   *
   * @param accounts The Accounts to validate. Safe to pass null/empty.
   */
  public static void validateRequiredFields(List<Account> accounts) {
    if (accounts == null || accounts.isEmpty()) {
      return;
    }

    for (Account acc : accounts) {
      if (String.isBlank(acc.BillingCountry)) {
        acc.BillingCountry.addError(
          'Billing Country is required and cannot be blank.'
        );
      }

      if (String.isBlank(acc.Industry)) {
        acc.Industry.addError(
          'Industry is required and must be set before saving.'
        );
      }
    }
  }
}

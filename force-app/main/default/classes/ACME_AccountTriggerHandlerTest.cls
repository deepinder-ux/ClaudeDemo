/**
 * @description Tests for the Account trigger framework: ACME_AccountTrigger,
 *              ACME_AccountTriggerHandler, and ACME_AccountHelper.
 *
 *              Covers all seven trigger contexts plus validation edge cases.
 *              Uses @TestSetup so the bulk/edge-case tests share a single set
 *              of valid baseline Accounts; mutation tests work on copies.
 *
 * @author      Claude Code
 * @since       2026-05-07
 */
@IsTest
private class ACME_AccountTriggerHandlerTest {
  @TestSetup
  static void setup() {
    // Seed five valid Accounts so update/delete/undelete tests have data.
    ACME_TestDataFactory.createAccounts(5);
  }

  // ─── beforeInsert validation ────────────────────────────────────────────

  @IsTest
  static void beforeInsert_blankBillingCountry_addsError() {
    Account acc = ACME_TestDataFactory.buildAccounts(1, 'Technology', '')[0];

    Test.startTest();
    Database.SaveResult result = Database.insert(acc, false);
    Test.stopTest();

    Assert.isFalse(result.isSuccess(), 'Blank BillingCountry must fail insert');
    Assert.isTrue(
      result.getErrors()[0].getMessage().containsIgnoreCase('Billing Country'),
      'Error must reference Billing Country'
    );
  }

  @IsTest
  static void beforeInsert_nullBillingCountry_addsError() {
    Account acc = ACME_TestDataFactory.buildAccounts(1, 'Technology', null)[0];

    Test.startTest();
    Database.SaveResult result = Database.insert(acc, false);
    Test.stopTest();

    Assert.isFalse(result.isSuccess(), 'Null BillingCountry must fail insert');
  }

  @IsTest
  static void beforeInsert_blankIndustry_addsError() {
    Account acc = ACME_TestDataFactory.buildAccounts(1, '', 'United States')[0];

    Test.startTest();
    Database.SaveResult result = Database.insert(acc, false);
    Test.stopTest();

    Assert.isFalse(result.isSuccess(), 'Blank Industry must fail insert');
    Assert.isTrue(
      result.getErrors()[0].getMessage().containsIgnoreCase('Industry'),
      'Error must reference Industry'
    );
  }

  @IsTest
  static void beforeInsert_bothFieldsMissing_failsInsert() {
    Account acc = new Account(Name = 'Incomplete');

    Test.startTest();
    Database.SaveResult result = Database.insert(acc, false);
    Test.stopTest();

    Assert.isFalse(result.isSuccess(), 'Missing both fields must fail');
    Assert.isTrue(
      result.getErrors().size() >= 1,
      'At least one error expected'
    );
  }

  @IsTest
  static void beforeInsert_validData_succeeds() {
    Account acc = ACME_TestDataFactory.buildAccounts(
      1,
      'Technology',
      'United States'
    )[0];

    Test.startTest();
    Database.SaveResult result = Database.insert(acc, false);
    Test.stopTest();

    Assert.isTrue(result.isSuccess(), 'Valid Account must insert');
    Assert.areNotEqual(null, result.getId(), 'Inserted record needs an Id');
  }

  // ─── beforeUpdate validation ────────────────────────────────────────────

  @IsTest
  static void beforeUpdate_blankingBillingCountry_addsError() {
    Account acc = [SELECT Id, BillingCountry FROM Account LIMIT 1];
    acc.BillingCountry = '';

    Test.startTest();
    Database.SaveResult result = Database.update(acc, false);
    Test.stopTest();

    Assert.isFalse(
      result.isSuccess(),
      'Update blanking BillingCountry must fail'
    );
  }

  @IsTest
  static void beforeUpdate_validChange_succeeds() {
    Account acc = [SELECT Id FROM Account LIMIT 1];
    acc.Description = 'Updated description';

    Test.startTest();
    Database.SaveResult result = Database.update(acc, false);
    Test.stopTest();

    Assert.isTrue(result.isSuccess(), 'Valid update must succeed');
  }

  // ─── bulk path (CLAUDE.md: "Test bulk operations (200 records)") ───────

  @IsTest
  static void beforeInsert_bulk200Accounts_allInsert() {
    List<Account> accounts = ACME_TestDataFactory.buildAccounts(
      200,
      'Technology',
      'United States'
    );

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(accounts, false);
    Test.stopTest();

    Integer successCount = 0;
    for (Database.SaveResult sr : results) {
      if (sr.isSuccess()) {
        successCount++;
      }
    }
    Assert.areEqual(200, successCount, 'All 200 valid accounts must insert');
  }

  @IsTest
  static void beforeInsert_bulkMixed_partialSuccess() {
    List<Account> accounts = ACME_TestDataFactory.buildAccounts(
      100,
      'Technology',
      'United States'
    );
    // Inject 5 invalid records (missing BillingCountry).
    accounts.addAll(ACME_TestDataFactory.buildAccounts(5, 'Technology', null));

    Test.startTest();
    List<Database.SaveResult> results = Database.insert(accounts, false);
    Test.stopTest();

    Integer successCount = 0;
    Integer failCount = 0;
    for (Database.SaveResult sr : results) {
      if (sr.isSuccess()) {
        successCount++;
      } else {
        failCount++;
      }
    }
    Assert.areEqual(100, successCount, '100 valid records must succeed');
    Assert.areEqual(5, failCount, '5 invalid records must fail');
  }

  // ─── after contexts (smoke tests — handler must run without error) ─────

  @IsTest
  static void afterUpdate_runsWithoutError() {
    List<Account> accounts = [SELECT Id, Description FROM Account];
    for (Account a : accounts) {
      a.Description = 'bulk update';
    }

    Test.startTest();
    update accounts;
    Test.stopTest();

    Assert.areEqual(5, accounts.size(), 'TestSetup seeded 5 accounts');
  }

  @IsTest
  static void delete_runsWithoutError() {
    List<Account> accounts = [SELECT Id FROM Account];

    Test.startTest();
    delete accounts;
    Test.stopTest();

    Assert.areEqual(0, [SELECT COUNT() FROM Account], 'All accounts deleted');
  }

  @IsTest
  static void undelete_runsWithoutError() {
    List<Account> accounts = [SELECT Id FROM Account];
    delete accounts;

    Test.startTest();
    undelete accounts;
    Test.stopTest();

    Assert.areEqual(5, [SELECT COUNT() FROM Account], 'All accounts restored');
  }

  // ─── direct helper invocation (covers null/empty guards) ───────────────

  @IsTest
  static void helper_nullList_doesNotThrow() {
    ACME_AccountHelper.validateRequiredFields(null);
    Assert.isTrue(true, 'Null input must not throw');
  }

  @IsTest
  static void helper_emptyList_doesNotThrow() {
    ACME_AccountHelper.validateRequiredFields(new List<Account>());
    Assert.isTrue(true, 'Empty input must not throw');
  }

  // ─── handler dispatch ──────────────────────────────────────────────────

  @IsTest
  static void handler_directInstantiation_noContextDoesNothing() {
    // Calling run() outside a Trigger context must be a no-op (Trigger.isBefore
    // and Trigger.isAfter are both false), not throw.
    Test.startTest();
    new ACME_AccountTriggerHandler().run();
    Test.stopTest();

    Assert.isTrue(true, 'run() outside trigger context must not throw');
  }
}

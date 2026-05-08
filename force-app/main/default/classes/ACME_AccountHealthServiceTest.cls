/**
 * @description Unit tests for ACME_AccountHealthService. Targets ≥90% coverage
 *              across input guards, the happy path, the rules that exclude
 *              losses and closed cases, the rounding contract, and bulk
 *              behavior.
 *
 *              @TestSetup creates a single "primary" Account with a known
 *              opportunity/case mix so most tests can compute against fixed
 *              expected scores. Tests that need fresh data (rounding, bulk)
 *              create their own Accounts inside the test method.
 *
 * @author      Claude Code
 * @since       2026-05-07
 */
@IsTest
private class ACME_AccountHealthServiceTest {
  @TestSetup
  static void setup() {
    List<Account> accounts = ACME_TestDataFactory.createAccounts(1);
    Id accountId = accounts[0].Id;

    // 2 Closed Won opps × $25,000 = $50,000 in won revenue.
    ACME_TestDataFactory.createOpportunities(2, accountId, 'Closed Won', 25000);
    // 1 Closed Lost — must be excluded from the sum.
    ACME_TestDataFactory.createOpportunities(1, accountId, 'Closed Lost', 999);
    // 1 still-open opp — must also be excluded (only Closed Won counts).
    ACME_TestDataFactory.createOpportunities(1, accountId, 'Prospecting', 7777);
    // 3 open Cases (Status='New') — denominator becomes 3 + 1 = 4.
    ACME_TestDataFactory.createCases(3, accountId, 'New');
    // 1 closed Case — must be excluded from the count.
    ACME_TestDataFactory.createCases(1, accountId, 'Closed');
  }

  private static Id seededAccountId() {
    return [SELECT Id FROM Account LIMIT 1].Id;
  }

  @IsTest
  static void calculateHealthScore_nullInput_returnsEmptyMap() {
    Map<Id, Decimal> result = ACME_AccountHealthService.calculateHealthScore(
      null
    );
    Assert.areEqual(0, result.size(), 'Null input must return empty map');
  }

  @IsTest
  static void calculateHealthScore_emptyInput_returnsEmptyMap() {
    Map<Id, Decimal> result = ACME_AccountHealthService.calculateHealthScore(
      new Set<Id>()
    );
    Assert.areEqual(0, result.size(), 'Empty input must return empty map');
  }

  @IsTest
  static void calculateHealthScore_seededAccount_appliesAllRules() {
    Set<Id> ids = new Set<Id>{ seededAccountId() };

    Test.startTest();
    Map<Id, Decimal> result = ACME_AccountHealthService.calculateHealthScore(
      ids
    );
    Test.stopTest();

    // 50000 / (3 + 1) = 12500.00
    // - Closed Lost ($999) and Prospecting ($7777) excluded from numerator
    // - Closed case excluded from denominator
    Assert.areEqual(
      Decimal.valueOf('12500.00'),
      result.get(seededAccountId()),
      'Score must apply Closed Won and open-case filters'
    );
  }

  @IsTest
  static void calculateHealthScore_noOppsNoCases_returnsZero() {
    Account acc = ACME_TestDataFactory.createAccounts(1)[0];

    Test.startTest();
    Map<Id, Decimal> result = ACME_AccountHealthService.calculateHealthScore(
      new Set<Id>{ acc.Id }
    );
    Test.stopTest();

    Assert.areEqual(
      Decimal.valueOf('0.00'),
      result.get(acc.Id),
      'No revenue / no cases should round to 0.00'
    );
  }

  @IsTest
  static void calculateHealthScore_noCases_dividesByOne() {
    Account acc = ACME_TestDataFactory.createAccounts(1)[0];
    ACME_TestDataFactory.createOpportunities(1, acc.Id, 'Closed Won', 10000);

    Test.startTest();
    Map<Id, Decimal> result = ACME_AccountHealthService.calculateHealthScore(
      new Set<Id>{ acc.Id }
    );
    Test.stopTest();

    // 10000 / (0 + 1) = 10000.00
    Assert.areEqual(
      Decimal.valueOf('10000.00'),
      result.get(acc.Id),
      'Zero open cases must divide by 1'
    );
  }

  @IsTest
  static void calculateHealthScore_roundsToTwoDecimals_halfUp() {
    Account acc = ACME_TestDataFactory.createAccounts(1)[0];
    ACME_TestDataFactory.createOpportunities(1, acc.Id, 'Closed Won', 100);
    ACME_TestDataFactory.createCases(2, acc.Id, 'New');

    Test.startTest();
    Map<Id, Decimal> result = ACME_AccountHealthService.calculateHealthScore(
      new Set<Id>{ acc.Id }
    );
    Test.stopTest();

    // 100 / (2 + 1) = 33.3333... → 33.33 with HALF_UP at 2 decimals.
    Assert.areEqual(
      Decimal.valueOf('33.33'),
      result.get(acc.Id),
      'Result must be rounded to 2 decimals (HALF_UP)'
    );
  }

  @IsTest
  static void calculateHealthScore_roundingHalfUpBoundary() {
    Account acc = ACME_TestDataFactory.createAccounts(1)[0];
    // 5 / (1 + 1) = 2.500 → with HALF_UP at scale 2 → 2.50.
    // Pick a case that exercises the .005 → round-up boundary at 3 decimals:
    // 1 / (1 + 1) = 0.500 → 0.50, no change. Use a value that clearly tests
    // the rounding boundary at the third decimal: 35 / 30 = 1.16666... → 1.17
    ACME_TestDataFactory.createOpportunities(1, acc.Id, 'Closed Won', 35);
    ACME_TestDataFactory.createCases(29, acc.Id, 'New'); // denominator = 30

    Test.startTest();
    Map<Id, Decimal> result = ACME_AccountHealthService.calculateHealthScore(
      new Set<Id>{ acc.Id }
    );
    Test.stopTest();

    Assert.areEqual(
      Decimal.valueOf('1.17'),
      result.get(acc.Id),
      '35 / 30 = 1.16666... must round up to 1.17 (HALF_UP)'
    );
  }

  @IsTest
  static void calculateHealthScore_invalidId_omittedFromResult() {
    Set<Id> ids = new Set<Id>{ '001000000000000AAA' };

    Test.startTest();
    Map<Id, Decimal> result = ACME_AccountHealthService.calculateHealthScore(
      ids
    );
    Test.stopTest();

    Assert.areEqual(
      0,
      result.size(),
      'Non-existent Account Ids must be omitted from result'
    );
  }

  @IsTest
  static void calculateHealthScore_mixedValidAndInvalidIds() {
    Id validId = seededAccountId();
    Set<Id> ids = new Set<Id>{ validId, '001000000000000AAA' };

    Test.startTest();
    Map<Id, Decimal> result = ACME_AccountHealthService.calculateHealthScore(
      ids
    );
    Test.stopTest();

    Assert.areEqual(1, result.size(), 'Only valid Accounts should appear');
    Assert.isTrue(
      result.containsKey(validId),
      'Valid Account must appear in result'
    );
  }

  @IsTest
  static void calculateHealthScore_bulk200Accounts() {
    // Re-use the seeded Account plus 199 fresh ones so we exercise the
    // path with both populated and empty (zero-score) Accounts.
    List<Account> fresh = ACME_TestDataFactory.createAccounts(199);
    Set<Id> ids = new Set<Id>(new Map<Id, Account>(fresh).keySet());
    ids.add(seededAccountId());

    Test.startTest();
    Map<Id, Decimal> result = ACME_AccountHealthService.calculateHealthScore(
      ids
    );
    Test.stopTest();

    Assert.areEqual(200, result.size(), 'All 200 Accounts must be scored');
    Assert.areEqual(
      Decimal.valueOf('12500.00'),
      result.get(seededAccountId()),
      'Seeded Account must keep its expected score in bulk'
    );
    for (Account a : fresh) {
      Assert.areEqual(
        Decimal.valueOf('0.00'),
        result.get(a.Id),
        'Empty Accounts should score 0.00 in bulk'
      );
    }
  }
}

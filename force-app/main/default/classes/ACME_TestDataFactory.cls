/**
 * @description Shared test-data factory for the ACME project. Centralizes
 *              construction of test records so individual test classes don't
 *              duplicate field-population boilerplate.
 *
 *              Currently exposes Lead helpers used by ACME_LeadScoringServiceTest.
 *              Extend with new methods as additional services land.
 *
 * @author      Claude Code
 * @since       2026-05-07
 */
@IsTest
public class ACME_TestDataFactory {
  /**
   * @description Builds (does not insert) a list of Leads with the supplied
   *              field values. LastName and Company are auto-populated with
   *              an incrementing suffix so every record is unique and valid.
   *
   * @param  count             How many Leads to build.
   * @param  industry          Industry value (may be null/blank).
   * @param  numberOfEmployees Employee count (may be null).
   * @param  leadSource        LeadSource value (may be null).
   * @return                   List of unsaved Lead sObjects.
   */
  public static List<Lead> buildLeads(
    Integer count,
    String industry,
    Integer numberOfEmployees,
    String leadSource
  ) {
    List<Lead> leads = new List<Lead>();
    for (Integer i = 0; i < count; i++) {
      leads.add(
        new Lead(
          LastName = 'Test Lead ' + i,
          Company = 'Test Company ' + i,
          Industry = industry,
          NumberOfEmployees = numberOfEmployees,
          LeadSource = leadSource
        )
      );
    }
    return leads;
  }

  /**
   * @description Builds and inserts Leads via {@link buildLeads}.
   *              Convenience for tests that need persisted records (e.g., to
   *              exercise the Set<Id> SOQL path of ACME_LeadScoringService).
   */
  public static List<Lead> createLeads(
    Integer count,
    String industry,
    Integer numberOfEmployees,
    String leadSource
  ) {
    List<Lead> leads = buildLeads(
      count,
      industry,
      numberOfEmployees,
      leadSource
    );
    insert leads;
    return leads;
  }

  /**
   * @description Builds (does not insert) a list of Accounts. By default each
   *              Account satisfies ACME_AccountHelper.validateRequiredFields so
   *              tests that don't care about validation can insert directly.
   *
   * @param count          How many Accounts to build.
   * @param industry       Industry value (may be null/blank to test validation).
   * @param billingCountry BillingCountry value (may be null/blank to test
   *                       validation).
   */
  public static List<Account> buildAccounts(
    Integer count,
    String industry,
    String billingCountry
  ) {
    List<Account> accounts = new List<Account>();
    for (Integer i = 0; i < count; i++) {
      accounts.add(
        new Account(
          Name = 'Test Account ' + i,
          Industry = industry,
          BillingCountry = billingCountry,
          Monthly_Revenue__c = 0
        )
      );
    }
    return accounts;
  }

  /**
   * @description Builds and inserts Accounts via {@link buildAccounts}.
   *              Defaults produce valid records (Industry=Technology,
   *              BillingCountry=United States).
   */
  public static List<Account> createAccounts(Integer count) {
    List<Account> accounts = buildAccounts(
      count,
      'Technology',
      'United States'
    );
    insert accounts;
    return accounts;
  }

  /**
   * @description Builds (does not insert) Opportunities tied to one Account.
   *              All required fields (Name, StageName, CloseDate) are set; the
   *              caller picks the StageName to control IsWon / IsClosed.
   *
   * @param count     How many Opportunities to build.
   * @param accountId The parent Account.
   * @param stageName StageName picklist value (e.g. 'Closed Won', 'Closed Lost',
   *                  'Prospecting'). IsWon/IsClosed are derived from this.
   * @param amount    Amount per Opportunity.
   */
  public static List<Opportunity> buildOpportunities(
    Integer count,
    Id accountId,
    String stageName,
    Decimal amount
  ) {
    List<Opportunity> opps = new List<Opportunity>();
    for (Integer i = 0; i < count; i++) {
      opps.add(
        new Opportunity(
          Name = 'Test Opp ' + i,
          AccountId = accountId,
          StageName = stageName,
          Amount = amount,
          CloseDate = Date.today().addDays(30)
        )
      );
    }
    return opps;
  }

  /**
   * @description Builds and inserts Opportunities via {@link buildOpportunities}.
   */
  public static List<Opportunity> createOpportunities(
    Integer count,
    Id accountId,
    String stageName,
    Decimal amount
  ) {
    List<Opportunity> opps = buildOpportunities(
      count,
      accountId,
      stageName,
      amount
    );
    insert opps;
    return opps;
  }

  /**
   * @description Builds (does not insert) Cases tied to one Account. Status
   *              drives IsClosed: pass 'Closed' for closed cases, 'New' (or
   *              another open status) for open cases.
   */
  public static List<Case> buildCases(
    Integer count,
    Id accountId,
    String status
  ) {
    List<Case> cases = new List<Case>();
    for (Integer i = 0; i < count; i++) {
      cases.add(
        new Case(
          AccountId = accountId,
          Status = status,
          Subject = 'Test Case ' + i,
          Origin = 'Web'
        )
      );
    }
    return cases;
  }

  /**
   * @description Builds and inserts Cases via {@link buildCases}.
   */
  public static List<Case> createCases(
    Integer count,
    Id accountId,
    String status
  ) {
    List<Case> cases = buildCases(count, accountId, status);
    insert cases;
    return cases;
  }
}

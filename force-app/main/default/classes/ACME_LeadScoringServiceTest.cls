/**
 * @description Unit tests for ACME_LeadScoringService and ACME_LeadTrigger.
 *              Asserts every scoring branch (industry weights, employee
 *              threshold, referral bonus, null inputs) plus trigger behavior
 *              on insert, update, and bulk (200-record) operations.
 *
 *              Asserts compare against ACME_LeadScoringService's @TestVisible
 *              constants directly so threshold tweaks don't break the suite.
 *
 * @author      Claude Code
 * @since       2026-05-07
 */
@IsTest
private class ACME_LeadScoringServiceTest {
  @IsTest
  static void scoreLeads_nullInput_returnsEmptyMap() {
    Map<Id, Integer> result = ACME_LeadScoringService.scoreLeads(null);
    Assert.areEqual(0, result.size(), 'Null input should yield empty map');
  }

  @IsTest
  static void scoreLeads_emptyInput_returnsEmptyMap() {
    Map<Id, Integer> result = ACME_LeadScoringService.scoreLeads(new Set<Id>());
    Assert.areEqual(0, result.size(), 'Empty input should yield empty map');
  }

  @IsTest
  static void scoreLeads_validIds_returnsScoredMap() {
    List<Lead> leads = ACME_TestDataFactory.createLeads(
      3,
      'Technology',
      2000,
      'Referral'
    );
    Set<Id> ids = new Map<Id, Lead>(leads).keySet();

    Test.startTest();
    Map<Id, Integer> scores = ACME_LeadScoringService.scoreLeads(ids);
    Test.stopTest();

    Assert.areEqual(3, scores.size(), 'Should score every supplied Lead');
    for (Id leadId : ids) {
      Assert.areEqual(65, scores.get(leadId), 'Max-input Lead should score 65');
    }
  }

  @IsTest
  static void scoreLead_nullInput_returns0() {
    Assert.areEqual(0, ACME_LeadScoringService.scoreLead(null));
  }

  @IsTest
  static void scoreLead_technology_returns30() {
    Lead ld = new Lead(LastName = 'X', Company = 'Y', Industry = 'Technology');
    Assert.areEqual(30, ACME_LeadScoringService.scoreLead(ld));
  }

  @IsTest
  static void scoreLead_healthcare_returns25() {
    Lead ld = new Lead(LastName = 'X', Company = 'Y', Industry = 'Healthcare');
    Assert.areEqual(25, ACME_LeadScoringService.scoreLead(ld));
  }

  @IsTest
  static void scoreLead_finance_returns25() {
    Lead ld = new Lead(LastName = 'X', Company = 'Y', Industry = 'Finance');
    Assert.areEqual(25, ACME_LeadScoringService.scoreLead(ld));
  }

  @IsTest
  static void scoreLead_otherIndustry_returns10() {
    Lead ld = new Lead(
      LastName = 'X',
      Company = 'Y',
      Industry = 'Manufacturing'
    );
    Assert.areEqual(
      ACME_LeadScoringService.OTHER_INDUSTRY_SCORE,
      ACME_LeadScoringService.scoreLead(ld)
    );
  }

  @IsTest
  static void scoreLead_blankIndustry_returns10() {
    Lead ld = new Lead(LastName = 'X', Company = 'Y', Industry = null);
    Assert.areEqual(
      ACME_LeadScoringService.OTHER_INDUSTRY_SCORE,
      ACME_LeadScoringService.scoreLead(ld)
    );
  }

  @IsTest
  static void scoreLead_nullEmployees_noBonus() {
    Lead ld = new Lead(
      LastName = 'X',
      Company = 'Y',
      Industry = 'Technology',
      NumberOfEmployees = null
    );
    Assert.areEqual(
      30,
      ACME_LeadScoringService.scoreLead(ld),
      'Null employees adds nothing; only Technology=30 should score'
    );
  }

  @IsTest
  static void scoreLead_over1000Employees_adds20() {
    Lead ld = new Lead(
      LastName = 'X',
      Company = 'Y',
      Industry = 'Technology',
      NumberOfEmployees = 1001
    );
    Integer expected = 30 + ACME_LeadScoringService.LARGE_COMPANY_BONUS;
    Assert.areEqual(expected, ACME_LeadScoringService.scoreLead(ld));
  }

  @IsTest
  static void scoreLead_exactly1000Employees_noBonus() {
    Lead ld = new Lead(
      LastName = 'X',
      Company = 'Y',
      Industry = 'Technology',
      NumberOfEmployees = 1000
    );
    Assert.areEqual(
      30,
      ACME_LeadScoringService.scoreLead(ld),
      'Threshold is strict greater-than; 1000 employees should not earn the bonus'
    );
  }

  @IsTest
  static void scoreLead_nullLeadSource_noBonus() {
    Lead ld = new Lead(
      LastName = 'X',
      Company = 'Y',
      Industry = 'Technology',
      LeadSource = null
    );
    Assert.areEqual(30, ACME_LeadScoringService.scoreLead(ld));
  }

  @IsTest
  static void scoreLead_referralSource_adds15() {
    Lead ld = new Lead(
      LastName = 'X',
      Company = 'Y',
      Industry = 'Technology',
      LeadSource = 'Referral'
    );
    Integer expected = 30 + ACME_LeadScoringService.REFERRAL_BONUS;
    Assert.areEqual(expected, ACME_LeadScoringService.scoreLead(ld));
  }

  @IsTest
  static void scoreLead_nonReferralSource_noBonus() {
    Lead ld = new Lead(
      LastName = 'X',
      Company = 'Y',
      Industry = 'Technology',
      LeadSource = 'Web'
    );
    Assert.areEqual(30, ACME_LeadScoringService.scoreLead(ld));
  }

  @IsTest
  static void scoreLead_maxCombined_returns65() {
    Lead ld = new Lead(
      LastName = 'X',
      Company = 'Y',
      Industry = 'Technology',
      NumberOfEmployees = 5000,
      LeadSource = 'Referral'
    );
    Assert.areEqual(
      65,
      ACME_LeadScoringService.scoreLead(ld),
      'Tech (30) + >1000 employees (20) + Referral (15) = 65'
    );
  }

  @IsTest
  static void trigger_insertSetsScore() {
    Lead ld = new Lead(
      LastName = 'Trigger',
      Company = 'Insert Co',
      Industry = 'Healthcare',
      NumberOfEmployees = 1500,
      LeadSource = 'Referral'
    );

    Test.startTest();
    insert ld;
    Test.stopTest();

    Lead reloaded = [SELECT Score__c FROM Lead WHERE Id = :ld.Id];
    Assert.areEqual(
      60,
      reloaded.Score__c,
      'Healthcare (25) + >1000 employees (20) + Referral (15) = 60'
    );
  }

  @IsTest
  static void trigger_updateRecalculatesScore() {
    Lead ld = new Lead(
      LastName = 'Trigger',
      Company = 'Update Co',
      Industry = 'Technology'
    );
    insert ld;

    Lead initial = [SELECT Score__c FROM Lead WHERE Id = :ld.Id];
    Assert.areEqual(30, initial.Score__c, 'Starts as Tech only = 30');

    ld.LeadSource = 'Referral';
    ld.NumberOfEmployees = 2000;

    Test.startTest();
    update ld;
    Test.stopTest();

    Lead updated = [SELECT Score__c FROM Lead WHERE Id = :ld.Id];
    Assert.areEqual(
      65,
      updated.Score__c,
      'After update should recalculate to max 65'
    );
  }

  @IsTest
  static void trigger_bulk200Leads_allScored() {
    List<Lead> leads = ACME_TestDataFactory.buildLeads(
      200,
      'Finance',
      5000,
      'Referral'
    );

    Test.startTest();
    insert leads;
    Test.stopTest();

    Set<Id> ids = new Map<Id, Lead>(leads).keySet();
    List<Lead> reloaded = [SELECT Id, Score__c FROM Lead WHERE Id IN :ids];
    Assert.areEqual(200, reloaded.size());
    for (Lead l : reloaded) {
      Assert.areEqual(
        60,
        l.Score__c,
        'Finance (25) + >1000 employees (20) + Referral (15) = 60'
      );
    }
  }
}

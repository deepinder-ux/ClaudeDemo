/**
 * @description Service class that computes a Lead score (0-65) from Industry,
 *              NumberOfEmployees, and LeadSource. The score is written to
 *              Lead.Score__c by ACME_LeadTrigger on before-insert/update.
 *
 *              Scoring rules:
 *                Industry: Technology=30, Healthcare=25, Finance=25, other/blank=10
 *                NumberOfEmployees > 1000: +20
 *                LeadSource = 'Referral': +15
 *
 *              `scoreLead` is the single source of truth for the math.
 *              `scoreLeads(Set<Id>)` is the public API for external callers
 *              (batch jobs, integrations) — it queries the records and
 *              delegates to `scoreLead` per record.
 *
 *              Ordering assumption: this trigger runs before record-triggered
 *              flows by default, so Score__c reflects final field values for
 *              normal saves. A future before-save flow that mutates Industry,
 *              NumberOfEmployees, or LeadSource after this trigger would
 *              produce a stale score.
 *
 * @author      Claude Code
 * @since       2026-05-07
 */
public with sharing class ACME_LeadScoringService {
  @TestVisible
  private static final Map<String, Integer> INDUSTRY_SCORES = new Map<String, Integer>{
    'Technology' => 30,
    'Healthcare' => 25,
    'Finance' => 25
  };

  @TestVisible
  private static final Integer OTHER_INDUSTRY_SCORE = 10;

  @TestVisible
  private static final Integer LARGE_COMPANY_THRESHOLD = 1000;

  @TestVisible
  private static final Integer LARGE_COMPANY_BONUS = 20;

  @TestVisible
  private static final Integer REFERRAL_BONUS = 15;

  /**
   * @description Computes the score for a single in-memory Lead. Used by the
   *              trigger so records already in Trigger.new are not re-queried.
   *
   * @param  ld The Lead to score. Must have Industry, NumberOfEmployees, and
   *            LeadSource populated for an accurate result.
   * @return    The computed score, or 0 if `ld` is null.
   */
  public static Integer scoreLead(Lead ld) {
    if (ld == null) {
      return 0;
    }

    Integer score =
      scoreIndustry(ld.Industry) +
      scoreCompanySize(ld.NumberOfEmployees) +
      scoreLeadSource(ld.LeadSource);

    return score;
  }

  /**
   * @description Scores the supplied Leads on a 0-65 scale. Leads not found
   *              in the org are omitted from the returned map.
   *
   * @param  leadIds The Ids of the Leads to score.
   * @return         Map of Lead Id to computed score. Empty when input is
   *                 null/empty. Never returns null.
   */
  public static Map<Id, Integer> scoreLeads(Set<Id> leadIds) {
    Map<Id, Integer> results = new Map<Id, Integer>();
    if (leadIds == null || leadIds.isEmpty()) {
      return results;
    }

    List<Lead> leads = [
      SELECT Id, Industry, NumberOfEmployees, LeadSource
      FROM Lead
      WHERE Id IN :leadIds
      WITH SECURITY_ENFORCED
    ];

    for (Lead ld : leads) {
      results.put(ld.Id, scoreLead(ld));
    }

    return results;
  }

  private static Integer scoreIndustry(String industry) {
    if (String.isBlank(industry)) {
      return OTHER_INDUSTRY_SCORE;
    }
    Integer points = INDUSTRY_SCORES.get(industry);
    return points == null ? OTHER_INDUSTRY_SCORE : points;
  }

  private static Integer scoreCompanySize(Decimal numberOfEmployees) {
    if (numberOfEmployees == null) {
      return 0;
    }
    return numberOfEmployees > LARGE_COMPANY_THRESHOLD
      ? LARGE_COMPANY_BONUS
      : 0;
  }

  private static Integer scoreLeadSource(String leadSource) {
    return leadSource == 'Referral' ? REFERRAL_BONUS : 0;
  }
}

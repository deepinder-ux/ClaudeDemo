/**
 * @description Computes a "health score" per Account from related sales and
 *              support data. The score rewards revenue and penalizes open
 *              support load:
 *
 *                  score = SUM(Closed Won Opportunity.Amount)
 *                          / (COUNT(Open Cases) + 1)
 *
 *              The +1 keeps the divisor non-zero (an Account with no open
 *              cases gets full credit for its won revenue) and dampens the
 *              effect of a single case.
 *
 *              All math is done in Decimal and the final result is rounded to
 *              two places via HALF_UP. Accounts in the input set that don't
 *              exist (or are not visible under the running user's sharing) are
 *              omitted from the returned map.
 *
 * @author      Claude Code
 * @since       2026-05-07
 */
public with sharing class ACME_AccountHealthService {
  @TestVisible
  private static final Integer SCORE_SCALE = 2;

  /**
   * @description Calculates the health score for each supplied Account.
   *
   * @param  accountIds The Ids of the Accounts to score. Null/empty input
   *                    yields an empty map; the method never returns null.
   * @return            Map of Account Id to health score, rounded to two
   *                    decimal places. Accounts not found in the org are
   *                    omitted.
   */
  public static Map<Id, Decimal> calculateHealthScore(Set<Id> accountIds) {
    Map<Id, Decimal> results = new Map<Id, Decimal>();
    if (accountIds == null || accountIds.isEmpty()) {
      return results;
    }

    Map<Id, Account> accountsById = new Map<Id, Account>(
      [
        SELECT Id
        FROM Account
        WHERE Id IN :accountIds
        WITH SECURITY_ENFORCED
      ]
    );
    if (accountsById.isEmpty()) {
      return results;
    }

    Map<Id, Decimal> wonRevenueByAccount = sumClosedWonAmounts(
      accountsById.keySet()
    );
    Map<Id, Integer> openCaseCountByAccount = countOpenCases(
      accountsById.keySet()
    );

    for (Id accountId : accountsById.keySet()) {
      Decimal wonRevenue = wonRevenueByAccount.containsKey(accountId)
        ? wonRevenueByAccount.get(accountId)
        : 0;
      Integer openCases = openCaseCountByAccount.containsKey(accountId)
        ? openCaseCountByAccount.get(accountId)
        : 0;

      Decimal rawScore = wonRevenue / (openCases + 1);
      results.put(
        accountId,
        rawScore.setScale(SCORE_SCALE, RoundingMode.HALF_UP)
      );
    }

    return results;
  }

  private static Map<Id, Decimal> sumClosedWonAmounts(Set<Id> accountIds) {
    Map<Id, Decimal> sums = new Map<Id, Decimal>();
    for (AggregateResult ar : [
      SELECT AccountId aid, SUM(Amount) total
      FROM Opportunity
      WHERE AccountId IN :accountIds AND IsWon = TRUE
      WITH SECURITY_ENFORCED
      GROUP BY AccountId
    ]) {
      Id aid = (Id) ar.get('aid');
      Decimal total = (Decimal) ar.get('total');
      sums.put(aid, total == null ? 0 : total);
    }
    return sums;
  }

  private static Map<Id, Integer> countOpenCases(Set<Id> accountIds) {
    Map<Id, Integer> counts = new Map<Id, Integer>();
    for (AggregateResult ar : [
      SELECT AccountId aid, COUNT(Id) total
      FROM Case
      WHERE AccountId IN :accountIds AND IsClosed = FALSE
      WITH SECURITY_ENFORCED
      GROUP BY AccountId
    ]) {
      Id aid = (Id) ar.get('aid');
      Integer total = (Integer) ar.get('total');
      counts.put(aid, total);
    }
    return counts;
  }
}

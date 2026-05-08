/**
 * @description Entry-point trigger for Lead SObject events.
 *              Delegates scoring to ACME_LeadScoringService and writes the
 *              result to Lead.Score__c on before-insert/before-update so the
 *              field is persisted in the same save (no extra DML, no recursion).
 */
trigger ACME_LeadTrigger on Lead(before insert, before update) {
  if (Trigger.isBefore && (Trigger.isInsert || Trigger.isUpdate)) {
    for (Lead ld : Trigger.new) {
      ld.Score__c = ACME_LeadScoringService.scoreLead(ld);
    }
  }
}

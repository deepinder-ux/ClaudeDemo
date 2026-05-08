/**
 * @description Single entry-point trigger for Account. Dispatches every event
 *              to ACME_AccountTriggerHandler. Per CLAUDE.md, this is the only
 *              trigger that should exist on Account.
 */
trigger ACME_AccountTrigger on Account(
  before insert,
  before update,
  before delete,
  after insert,
  after update,
  after delete,
  after undelete
) {
  new ACME_AccountTriggerHandler().run();
}

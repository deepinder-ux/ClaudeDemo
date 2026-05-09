# Paste this template (Part 1):

# ACME Corp Salesforce Project

## Project Overview
B2B SaaS company. Production org with Sales Cloud + Service Cloud.
Used by 500+ users globally. Mission-critical.

## Tech Stack
- Salesforce API: 66.0
- Sales Cloud + Service Cloud + Experience Cloud
- LWC only (no Aura, no Visualforce for new work)
- Packaged components for distribution
- SFDX project structure

## Org Aliases
- ClaudeDemo: development sandbox (default for Claude)
- UAT: user acceptance testing
- Production: production org (READ ONLY for Claude)


 

## Apex Coding Standards

### Always:
- Bulkified (no SOQL/DML in loops)
- `with sharing` unless explicitly justified
- Custom exception classes for business logic errors
- ApexDoc on all public methods AND a class-level header with @description, @author, @since
- Trigger handler pattern (one trigger per object)
- Use Map<Id, SObject> for record manipulation
- `WITH SECURITY_ENFORCED` (or `WITH USER_MODE`) on every SOQL query
- `@TestVisible` on private constants/members tests need to verify
- Service entry points: accept `Set<Id>`, return `Map<Id, T>`; return an empty map for null/empty input (don't throw)
- Every `.cls` paired with a `.cls-meta.xml` at the project's API version

### Naming Conventions:
- Classes: ACME_[Domain][Purpose] (e.g., ACME_AccountValidator)
- Triggers: ACME_[Object]Trigger (e.g., ACME_AccountTrigger)
- Test classes: [ClassName]Test
- Methods: camelCase, verb-noun (e.g., calculateScore)

### Forbidden:
- Hardcoded IDs
- SOQL inside loops
- DML inside loops
- @future methods (use Queueable instead)
- System.debug() in production code (use Logger)

 

## Custom Schema

### Account
- Region__c (Picklist: NA, EMEA, APAC, LATAM)
- Health_Score__c (Number, calculated by ACME_AccountHealthService)
- Strategic_Account__c (Checkbox)
- Territory__c (Lookup → Territory__c)

### Custom Objects
- Project__c — Master-Detail to Account
  - Status__c (Picklist: Planning, Active, On Hold, Completed)
  - Budget__c (Currency)
- Health_Snapshot__c — Lookup to Account
  - Score__c (Number)
  - Snapshot_Date__c (Date)
- Territory__c — Standalone
  - Region__c (Picklist matching Account)

### Important Field Behaviors
- Account.Health_Score__c is a NUMBER, not formula
- Calculated daily by batch job ACME_AccountHealthBatch
- Triggers exist on: Account, Opportunity, Case
- Project__c records cascade-delete with Account

 

## Deployment Process

### Standard Deploy Command:
sf project deploy start --source-dir force-app --target-org ClaudeDemo

### Run Tests:
sf apex run test --code-coverage --result-format human --target-org ClaudeDemo

### Coverage Requirements:
- Minimum: 75% (Salesforce requirement)
- Target: 90%+ (our standard)
- Critical classes: 95%+ (services, triggers, integrations)

## Testing Standards
- @TestSetup for shared data
- Use Assert.areEqual (not deprecated System.assertEquals)
- Test bulk operations (200 records)
- Test exception scenarios
- Use TestDataFactory class for setup
- One test method per behavior

## Important Constraints

### NEVER:
- Deploy to Production org from Claude Code
- Paste real customer data
- Hardcode credentials, API keys, OAuth tokens
- Use @future annotation
- Bypass FLS/CRUD checks

### ALWAYS:
- Test in ClaudeDemo first
- Run tests after every deployment
- Use Named Credentials for callouts
- Add System.runAs() for permission tests
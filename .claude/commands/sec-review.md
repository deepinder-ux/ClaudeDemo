Review the currently open files for security issues:

Check for:
1. SOQL/DML inside loops
2. Hardcoded IDs
3. Missing FLS/CRUD checks (use Schema.SObjectType.checkAccess())
4. Sharing keyword (with sharing vs without sharing)
5. SOQL injection vulnerabilities (string concatenation in queries)
6. Insecure DML operations (no FLS check)
7. PII handling concerns
8. Authentication issues in callouts (no Named Credentials)
9. Hardcoded credentials, API keys
10. System.runAs() bypass attempts in tests

For each issue found:
- Severity (Critical/High/Medium/Low)
- File and line number
- Why it's a problem
- Recommended fix with code example
- Reference to Salesforce documentation if applicable

Output as a structured security report:

# Security Review Report
## Critical Issues
[list]

## High Priority
[list]

## Medium Priority
[list]

## Low Priority
[list]

## Summary
- Total issues: X
- Critical: X
- High: X
- Medium: X
- Low: X
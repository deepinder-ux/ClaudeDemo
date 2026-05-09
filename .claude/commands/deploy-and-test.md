Deploy the current SFDX project changes to the default org:

1. Run: sf project deploy start --source-dir force-app
2. Wait for deployment to complete
3. Run: sf apex run test --code-coverage --result-format human
4. Parse the output and report:
   - Deployment status
   - Tests passed/failed
   - Code coverage percentage
   - Any failures with reasons

If deployment fails, analyze the error and propose a fix.
If tests fail, identify the root cause and offer to fix.
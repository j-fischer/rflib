# RFLIB-GOV end-to-end fixtures

Deployed by `e2e/specs/11-access-logging.spec.ts` into the scratch org only; never part of a package.

- `E2E_Account` access log config with a Parent entry (`Account.ParentId`) and a Child entry
  (`Contact.AccountId`, hiding contacts named `E2E Hidden`).
- `rflib_E2E_Account_Record_Page`, an Account record page with the RFLIB Access Log Container, set as the
  org default Account record page.
- The `Governance_SOQL_Audit_Enabled` RFLIB Global Setting, set to `true`.

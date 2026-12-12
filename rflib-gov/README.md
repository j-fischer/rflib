# RFLIB-GOV: access logging extension

Extension package for RFLIB that records who looked at which records. It depends on RFLIB and does not change it.
Every access is stored as an RFLIB Application Event; the event's related record is the main record, and the
IDs of the other records are JSON in the additional details. A payload that is too large is split into parts
that share the same `viewId`.

## Record page access logging

1. Assign the `RFLIB - Enable Access Logging` permission set to users whose views should be logged.
2. Create an `rflib_Access_Log_Page__mdt` record for the page, with the object API name (and an optional event
   name; the default is `rflib-access-view`).
3. Add one `rflib_Access_Log_Related__mdt` record per related list or lookup shown on the page:
    - `Parent`: a lookup field on the main object, for example `Case.AccountId`.
    - `Child`: the related object and its lookup to the main object, for example `Contact.AccountId`, plus
      optional conditions in JSON that mirror the related list's filters, sort order and row limit:

    ```json
    {
        "conditions": [
            { "id": 1, "field": "Status", "operator": "in", "value": ["Open", "Escalated"] },
            { "id": 2, "field": "OwnerId", "operator": "equals", "value": { "ref": "$User.Id" } }
        ],
        "logic": "1 AND 2",
        "orderBy": [{ "field": "CreatedDate", "direction": "DESC" }],
        "limit": 6
    }
    ```

    Operators: `equals`, `notEquals`, `lessThan`, `greaterThan`, `lessOrEqual`, `greaterOrEqual`, `in`, `notIn`,
    `contains`, `startsWith`, `isNull`, `isNotNull`. References: `$User.Id`, `$Record.Id`, `$Record.<Field>`.

4. Add the `RFLIB Access Log Container` component to the record page and set its config name.

Queries run in user mode with sharing, so only records the user can see are logged. Invalid entries are logged
as RFLIB errors and skipped; logging never breaks the page.

## SOQL audit logging

Use `rflib_GovSOQL.of(...)` in place of `rflib_SOQL.of(...)`. The wrapper logs the records a query returns as a
`rflib-access-query` event when the RFLIB Global Setting `Governance_SOQL_Audit_Enabled` is `true`. Without that
setting it behaves exactly like the plain builder.

`rflib_GovSOQL` is generated from the `Queryable` interface of `rflib_SOQL`. After upgrading the SOQL library, run:

```bash
node scripts/gov/generate-gov-soql.js          # regenerate
node scripts/gov/generate-gov-soql.js --check  # fail if out of date
```

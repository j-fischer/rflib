# RFLIB-GOV: access logging extension

Extension package for RFLIB that records who looked at which records. It depends on RFLIB and does not change it.
Every access is written directly to its own Big Object, `rflib_Access_Event__b`, in the format of the RFLIB
application events: one row per view or query, the row's related record is the main record, and the IDs of the
other records are JSON in the additional details. A payload that is too large is split into rows that share the
same `viewId`; `Event_ID__c` (view ID and part number) keeps them apart in the index.

| Field                   | Content                                                                                      |
| ----------------------- | -------------------------------------------------------------------------------------------- |
| `Occurred_On__c`        | When the page was viewed or the query ran. First field of the index.                         |
| `Event_Name__c`         | `rflib-access-view`, the page's own event name, or `rflib-access-query`.                     |
| `Related_Record_ID__c`  | The main record, or `NO_RECORD_ID` for an audited query.                                     |
| `Created_By_ID__c`      | The user.                                                                                    |
| `Event_ID__c`           | View ID and part number, for example `3f9a01bc-1`.                                           |
| `Additional_Details__c` | JSON: `{"v":1,"config":"...","object":"...","viewId":"...","related":{...},"part":1,"of":1}` |

Rows are written asynchronously through RFLIB's Big Object executor, because a Big Object insert cannot share a
transaction with other DML. When a transaction has no queueable job left, the access is logged as an RFLIB error
and dropped.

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

## Access Log Explorer

The `Access Log Explorer` tab (FlexiPage `rflib_Access_Log_Explorer`, component `RFLIB Access Log Explorer`)
answers "who saw this record". Assign the `RFLIB - View Access Logs` permission set to the reviewers.

1. Pick a time range (last hour, last 24 hours, last 7 days, or from and to). The page loads every access event
   of the range in chunks through RFLIB's Big Object query service, in user mode.
2. Narrow by user: find a user by name, or pick one from the users in the time range, whose names are resolved
   from their IDs.
3. Search by record ID: a 15 or 18 character ID matches the main record and every related list, and the
   `Matched In` column names where it appeared.

The search runs in the browser, because a Big Object cannot filter on the JSON details. The component setting
`Maximum Records` (default 50,000) caps one load; pick a shorter range for busier periods.

## SOQL audit logging

Use `rflib_GovSOQL.of(...)` in place of `rflib_SOQL.of(...)`. The wrapper logs the records a query returns as a
`rflib-access-query` event when the RFLIB Global Setting `Governance_SOQL_Audit_Enabled` is `true`. Without that
setting it behaves exactly like the plain builder.

`rflib_GovSOQL` is generated from the `Queryable` interface of `rflib_SOQL`. After upgrading the SOQL library, run:

```bash
node scripts/gov/generate-gov-soql.js          # regenerate
node scripts/gov/generate-gov-soql.js --check  # fail if out of date
```

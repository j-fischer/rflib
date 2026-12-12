import { BrowserContext, expect, Page, test } from '@playwright/test';
import { pollUntil } from '../helpers/polling';
import { orgInfo, runApex, sf, soql, STORAGE_STATE_PATH } from '../helpers/sf';
import { AccessLogExplorerPage } from '../pages/access-log-explorer.page';
import { RecordPage } from '../pages/record.page';

// RFLIB-GOV access logging, end to end: the record page component logs a view as an rflib_Access_Event__b
// row with the configured related record IDs, the governed SOQL builder logs query results when its Global
// Setting is on, and the Access Log Explorer finds a view by user and by a related record ID.
//
// beforeAll deploys e2e/fixtures/rflib-gov (an access log config, an Account record page with the
// container set as the org default, and the audit switch) and seeds the records the page shows.

const VIEW_EVENT = 'rflib-access-view';
const QUERY_EVENT = 'rflib-access-query';
const EVENT_TIMEOUT_MS = 420_000;

interface AccessPayload {
    v: number;
    config?: string;
    object: string;
    viewId: string;
    related: Record<string, string[]>;
    part: number;
    of: number;
}

interface AccessEvent {
    Event_ID__c: string;
    Related_Record_ID__c: string;
    Created_By_ID__c: string;
    payload: AccessPayload;
}

test.describe.configure({ mode: 'serial' });

let context: BrowserContext;
let page: Page;
let recordPage: RecordPage;
let accountId: string;
let parentId: string;
let contactIds: Record<string, string>;
let startedAt: string;

function soqlDateTime(date: Date): string {
    return date.toISOString().replace(/\.\d{3}Z$/, 'Z');
}

// A Big Object can only be filtered on its index fields from the first one, so the query takes the time range
// (Occurred_On__c leads the index) and the event name and record are matched here.
function accessEvents(eventName: string, relatedRecordId?: string): AccessEvent[] {
    return soql(
        'SELECT Occurred_On__c, Event_Name__c, Related_Record_ID__c, Created_By_ID__c, Event_ID__c, ' +
            `Additional_Details__c FROM rflib_Access_Event__b WHERE Occurred_On__c >= ${startedAt}`
    )
        .filter((record) => record.Event_Name__c === eventName)
        .filter((record) => !relatedRecordId || record.Related_Record_ID__c === relatedRecordId)
        .sort((a, b) => Date.parse(a.Occurred_On__c) - Date.parse(b.Occurred_On__c))
        .map((record) => ({
            Event_ID__c: record.Event_ID__c,
            Related_Record_ID__c: record.Related_Record_ID__c,
            Created_By_ID__c: record.Created_By_ID__c,
            payload: JSON.parse(record.Additional_Details__c) as AccessPayload
        }));
}

async function waitForAccessEvents(eventName: string, count: number, relatedRecordId?: string): Promise<AccessEvent[]> {
    return pollUntil(
        async () => accessEvents(eventName, relatedRecordId),
        (events) => events.length >= count,
        { timeoutMs: EVENT_TIMEOUT_MS, intervalMs: 10_000, description: `${count} ${eventName} access event(s)` }
    );
}

test.beforeAll(async ({ browser }) => {
    test.setTimeout(600_000);
    startedAt = soqlDateTime(new Date(Date.now() - 60_000));

    sf(['project', 'deploy', 'start', '--source-dir', 'e2e/fixtures/rflib-gov', '--wait', '20']);
    for (const permissionSet of ['rflib_Enable_Access_Logging', 'rflib_View_Access_Logs']) {
        try {
            sf(['org', 'assign', 'permset', '--name', permissionSet]);
        } catch {
            // Already assigned from an earlier run.
        }
    }
    runApex('scripts/apex/gov/SeedAccessLogData.apex');

    const accounts = soql(
        "SELECT Id, ParentId FROM Account WHERE Name = 'RFLIB E2E Access Account' ORDER BY CreatedDate DESC LIMIT 1"
    );
    accountId = accounts[0].Id;
    parentId = accounts[0].ParentId;
    contactIds = Object.fromEntries(
        soql(`SELECT Id, LastName FROM Contact WHERE AccountId = '${accountId}'`).map((c) => [c.LastName, c.Id])
    );

    context = await browser.newContext({
        storageState: STORAGE_STATE_PATH,
        viewport: { width: 1600, height: 900 }
    });
    page = await context.newPage();
    recordPage = new RecordPage(page);
});

test.afterAll(async () => {
    await context?.close();
});

test('viewing a configured record page logs the record and the related records it shows', async () => {
    test.setTimeout(EVENT_TIMEOUT_MS + 120_000);

    await recordPage.goto('Account', accountId);
    await recordPage.accessLogContainer.waitUntilMounted();

    const [event] = await waitForAccessEvents(VIEW_EVENT, 1, accountId);

    expect(event.payload.v).toBe(1);
    expect(event.payload.config).toBe('E2E_Account');
    expect(event.payload.object).toBe('Account');
    expect(event.payload.viewId).toMatch(/^[0-9a-f]{8}$/);
    expect(event.Event_ID__c).toBe(`${event.payload.viewId}-1`);
    expect([event.payload.part, event.payload.of]).toEqual([1, 1]);
    expect(event.payload.related['Account.ParentId']).toEqual([parentId]);

    // The Contacts entry filters out "E2E Hidden" and sorts by last name, like the related list it mirrors.
    expect(event.payload.related['Contact.AccountId']).toEqual([
        contactIds['E2E Visible One'],
        contactIds['E2E Visible Two']
    ]);
    expect(event.payload.related['Contact.AccountId']).not.toContain(contactIds['E2E Hidden']);
});

test('reloading the page logs a second view with its own view ID', async () => {
    test.setTimeout(EVENT_TIMEOUT_MS + 120_000);

    await recordPage.reload();
    await recordPage.accessLogContainer.waitUntilMounted();

    const events = await waitForAccessEvents(VIEW_EVENT, 2, accountId);
    const viewIds = new Set(events.map((e) => e.payload.viewId));
    expect(viewIds.size).toBe(events.length);
});

test('the Access Log Explorer finds the view by a related record ID and by user', async () => {
    test.setTimeout(240_000);
    const visibleContactId = contactIds['E2E Visible One'];

    const explorerPage = new AccessLogExplorerPage(page);
    await explorerPage.goto();
    const explorer = explorerPage.explorer;
    await explorer.loadTimeRange('Last hour');

    // A related record: the view is listed, and the list names where the ID appeared.
    await explorer.searchRecordId(visibleContactId);
    await expect(explorer.summary).toHaveText(/^Showing [1-9]\d* of \d+ access events$/);
    await expect(explorer.recordList.rows.first()).toContainText(accountId);
    await expect(explorer.recordList.rows.first()).toContainText('Contact.AccountId');

    // A contact the related list filters out was never shown, so no view matches it.
    await explorer.searchRecordId(contactIds['E2E Hidden']);
    await expect(explorer.summary).toHaveText(/^Showing 0 of \d+ access events$/);

    // The user filter lists the names of the users in the time range, resolved from their IDs.
    await explorer.clearFiltersButton.click();
    await explorer.userOptions.select(new RegExp(`^${orgInfo().adminName} \\(\\d+\\)$`));
    await explorer.searchRecordId(visibleContactId);
    await expect(explorer.summary).toHaveText(/^Showing [1-9]\d* of \d+ access events$/);

    // The detail pane shows the related record IDs of the selected view.
    await explorer.recordList.rows.first().click();
    await expect(explorer.viewer.longText('Additional_Details__c')).toContainText(visibleContactId);
});

test('governed SOQL queries log the returned records when the audit switch is on', async () => {
    test.setTimeout(EVENT_TIMEOUT_MS + 60_000);

    runApex('scripts/apex/gov/RunGovernedQuery.apex');

    const events = await pollUntil(
        async () => accessEvents(QUERY_EVENT).filter((e) => e.payload.object === 'Contact'),
        (found) => found.length >= 1,
        { timeoutMs: EVENT_TIMEOUT_MS, intervalMs: 10_000, description: `${QUERY_EVENT} access event for Contact` }
    );

    const loggedIds = events.flatMap((e) => e.payload.related.Contact ?? []);
    expect(loggedIds).toEqual(expect.arrayContaining(Object.values(contactIds)));
    expect(events[0].Related_Record_ID__c).toBe('NO_RECORD_ID');
});

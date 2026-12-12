import { BrowserContext, expect, Page, test } from '@playwright/test';
import { createOpsCenterSession } from '../fixtures';
import { pollUntil } from '../helpers/polling';
import { runApex, sf, soql, STORAGE_STATE_PATH } from '../helpers/sf';
import { ApplicationEventsPage } from '../pages/application-events.page';
import { RecordPage } from '../pages/record.page';
import { TABS } from '../pages/ops-center-app.page';

// RFLIB-GOV access logging, end to end: the record page component logs a view, the platform event
// becomes an rflib_Application_Event__c record with the configured related record IDs, and the
// governed SOQL builder logs query results when its Global Setting is on.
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
    Id: string;
    Related_Record_ID__c: string;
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

function accessEvents(eventName: string, relatedRecordId?: string): AccessEvent[] {
    const relatedFilter = relatedRecordId ? ` AND Related_Record_ID__c = '${relatedRecordId}'` : '';
    return soql(
        `SELECT Id, Related_Record_ID__c, Additional_Details__c FROM rflib_Application_Event__c ` +
            `WHERE Event_Name__c = '${eventName}' AND CreatedDate >= ${startedAt}${relatedFilter} ORDER BY CreatedDate`
    ).map((record) => ({
        Id: record.Id,
        Related_Record_ID__c: record.Related_Record_ID__c,
        payload: JSON.parse(record.Additional_Details__c) as AccessPayload
    }));
}

async function waitForAccessEvents(eventName: string, count: number, relatedRecordId?: string): Promise<AccessEvent[]> {
    return pollUntil(
        async () => accessEvents(eventName, relatedRecordId),
        (events) => events.length >= count,
        { timeoutMs: EVENT_TIMEOUT_MS, intervalMs: 10_000, description: `${count} ${eventName} application event(s)` }
    );
}

test.beforeAll(async ({ browser }) => {
    test.setTimeout(600_000);
    startedAt = soqlDateTime(new Date(Date.now() - 60_000));

    sf(['project', 'deploy', 'start', '--source-dir', 'e2e/fixtures/rflib-gov', '--wait', '20']);
    try {
        sf(['org', 'assign', 'permset', '--name', 'rflib_Enable_Access_Logging']);
    } catch {
        // Already assigned from an earlier run.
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

test('the access view is listed in the Ops Center application events', async ({ browser }) => {
    const session = await createOpsCenterSession(browser, TABS.applicationEvents);
    try {
        const events = new ApplicationEventsPage(session.page);
        await events.gotoAllListView();
        await events.searchList(VIEW_EVENT);
        await expect(events.rowWithText(VIEW_EVENT).first()).toBeVisible({ timeout: 60_000 });
    } finally {
        await session.context.close();
    }
});

test('governed SOQL queries log the returned records when the audit switch is on', async () => {
    test.setTimeout(EVENT_TIMEOUT_MS + 60_000);

    runApex('scripts/apex/gov/RunGovernedQuery.apex');

    const events = await pollUntil(
        async () => accessEvents(QUERY_EVENT).filter((e) => e.payload.object === 'Contact'),
        (found) => found.length >= 1,
        { timeoutMs: EVENT_TIMEOUT_MS, intervalMs: 10_000, description: `${QUERY_EVENT} application event for Contact` }
    );

    const loggedIds = events.flatMap((e) => e.payload.related.Contact ?? []);
    expect(loggedIds).toEqual(expect.arrayContaining(Object.values(contactIds)));
    expect(events[0].Related_Record_ID__c).toBe('NO_RECORD_ID');
});

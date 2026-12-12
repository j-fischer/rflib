/*
 * Copyright (c) 2026 Johannes Fischer <fischer.jh@gmail.com>
 * All rights reserved.
 *
 * Redistribution and use in source and binary forms, with or without
 * modification, are permitted provided that the following conditions are met:
 *
 * 1. Redistributions of source code must retain the above copyright notice,
 *    this list of conditions and the following disclaimer.
 * 2. Redistributions in binary form must reproduce the above copyright
 *    notice, this list of conditions and the following disclaimer in the
 *    documentation and/or other materials provided with the distribution.
 * 3. Neither the name "RFLIB", the name of the copyright holder, nor the names of its
 *    contributors may be used to endorse or promote products derived from
 *    this software without specific prior written permission.
 *
 * THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
 * AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
 * IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
 * ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE
 * LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
 * CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
 * SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
 * INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
 * CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
 * ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
 * POSSIBILITY OF SUCH DAMAGE.
 */
import { createElement } from 'lwc';
import RflibAccessLogExplorer, { toId15, parseDetails, findMatches, MAIN_RECORD_MATCH } from 'c/rflibAccessLogExplorer';
import { getRecords } from 'lightning/uiRecordApi';
import { ShowToastEventName } from 'lightning/platformShowToastEvent';
import describeConfig from '@salesforce/apex/rflib_BigObjectQueryController.describeConfig';
import queryChunk from '@salesforce/apex/rflib_BigObjectQueryController.queryChunk';

jest.mock('c/rflibLogger', () => {
    return {
        createLogger: jest.fn(() => ({
            debug: jest.fn(),
            info: jest.fn(),
            warn: jest.fn(),
            error: jest.fn()
        }))
    };
});

jest.mock('@salesforce/apex/rflib_BigObjectQueryController.describeConfig', () => ({ default: jest.fn() }), {
    virtual: true
});
jest.mock('@salesforce/apex/rflib_BigObjectQueryController.queryChunk', () => ({ default: jest.fn() }), {
    virtual: true
});

const ACCOUNT_ID = '001000000000001AAA';
const PARENT_ID = '001000000000002AAA';
const CONTACT_ID = '003000000000001AAA';
const OTHER_CONTACT_ID = '003000000000002AAA';
const ALICE_ID = '005000000000001AAA';
const BOB_ID = '005000000000002AAA';

function createDescription(overrides = {}) {
    return {
        isValid: true,
        problems: [],
        objectApiName: 'rflib_Access_Event__b',
        objectLabel: 'Access Event',
        fields: [
            { apiName: 'Occurred_On__c', label: 'Occurred On', dataType: 'datetime' },
            { apiName: 'Event_Name__c', label: 'Event Name', dataType: 'text' },
            { apiName: 'Related_Record_ID__c', label: 'Related Record ID', dataType: 'text' },
            { apiName: 'Created_By_ID__c', label: 'Created By ID', dataType: 'text' },
            { apiName: 'Event_ID__c', label: 'Event ID', dataType: 'text' },
            { apiName: 'Additional_Details__c', label: 'Additional Details', dataType: 'longtext' }
        ],
        droppedFields: [],
        ...overrides
    };
}

function createEvent(index, { mainRecordId = ACCOUNT_ID, userId = ALICE_ID, related = {}, details } = {}) {
    return {
        Occurred_On__c: new Date(Date.UTC(2026, 11, 12, 10, 0, index)).toISOString(),
        Event_Name__c: 'rflib-access-view',
        Related_Record_ID__c: mainRecordId,
        Created_By_ID__c: userId,
        Event_ID__c: 'abcd000' + index + '-1',
        Additional_Details__c:
            details !== undefined
                ? details
                : JSON.stringify({
                      v: 1,
                      config: 'Account_Page',
                      object: 'Account',
                      viewId: 'abcd000' + index,
                      related,
                      part: 1,
                      of: 1
                  })
    };
}

function createChunk(records, { isComplete = true, isStuck = false, message = null } = {}) {
    return {
        records,
        cursor: { boundaryValue: null, seenKeys: [], recordsLoaded: records.length },
        isComplete,
        isStuck,
        message
    };
}

const EVENTS = [
    createEvent(1, {
        related: { 'Account.ParentId': [PARENT_ID], 'Contact.AccountId': [CONTACT_ID, OTHER_CONTACT_ID] }
    }),
    createEvent(2, { userId: BOB_ID, related: { 'Contact.AccountId': [OTHER_CONTACT_ID] } }),
    createEvent(3, { mainRecordId: PARENT_ID, userId: BOB_ID, related: { 'Contact.AccountId': [] } })
];

function flush() {
    return new Promise((resolve) => setTimeout(resolve, 0));
}

async function createExplorer(toastHandler) {
    const element = createElement('c-rflib-access-log-explorer', { is: RflibAccessLogExplorer });
    if (toastHandler) {
        element.addEventListener(ShowToastEventName, toastHandler);
    }
    document.body.appendChild(element);
    await flush();
    await flush();
    return element;
}

function query(element, selector) {
    return element.shadowRoot.querySelector(selector);
}

function summary(element) {
    return query(element, '.summary').textContent;
}

function listRecords(element) {
    return query(element, 'c-rflib-big-object-record-list').records;
}

async function changeInput(element, selector, value, detail) {
    const input = query(element, selector);
    input.value = value;
    input.dispatchEvent(new CustomEvent('change', { detail: detail || { value } }));
    await flush();
}

describe('c-rflib-access-log-explorer', () => {
    beforeEach(() => {
        describeConfig.mockResolvedValue(createDescription());
        queryChunk.mockResolvedValue(createChunk(EVENTS));
    });

    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
        queryChunk.mockReset();
    });

    it('loads the access events of the last 24 hours from the access event big object', async () => {
        const element = await createExplorer();

        expect(describeConfig).toHaveBeenCalledTimes(1);
        expect(describeConfig.mock.calls[0][0].config.bigObjectApiName).toBe('rflib_Access_Event__b');

        expect(queryChunk).toHaveBeenCalledTimes(1);
        const { config, cursor } = queryChunk.mock.calls[0][0];
        expect(cursor).toBeNull();
        expect(config.indexFields).toEqual([
            'Occurred_On__c',
            'Event_Name__c',
            'Related_Record_ID__c',
            'Created_By_ID__c',
            'Event_ID__c'
        ]);
        expect(config.indexFilters).toHaveLength(1);
        const filter = config.indexFilters[0];
        expect(filter.fieldName).toBe('Occurred_On__c');
        expect(filter.operator).toBe('RANGE');
        expect(Date.parse(filter.toValue) - Date.parse(filter.fromValue)).toBe(24 * 60 * 60 * 1000);

        expect(summary(element)).toBe('3 access events loaded');
        expect(listRecords(element)).toHaveLength(3);
        expect(listRecords(element)[0].ObjectName).toBe('Account');
        expect(listRecords(element)[0].RelatedCount).toBe(3);
    });

    it('keeps loading chunks until the time range is complete', async () => {
        queryChunk
            .mockResolvedValueOnce(createChunk([EVENTS[0]], { isComplete: false }))
            .mockResolvedValueOnce(createChunk([EVENTS[1], EVENTS[2]], { isComplete: true }));

        const element = await createExplorer();
        await flush();

        expect(queryChunk).toHaveBeenCalledTimes(2);
        expect(queryChunk.mock.calls[1][0].cursor).toEqual({ boundaryValue: null, seenKeys: [], recordsLoaded: 1 });
        expect(summary(element)).toBe('3 access events loaded');
    });

    it('finds a related record ID in the details and names the list it appeared in', async () => {
        const element = await createExplorer();

        await changeInput(element, '.record-id-search', OTHER_CONTACT_ID);

        expect(summary(element)).toBe('Showing 2 of 3 access events');
        expect(listRecords(element).map((row) => row.MatchedIn)).toEqual(['Contact.AccountId', 'Contact.AccountId']);
    });

    it('matches the main record and accepts a 15 character ID', async () => {
        const element = await createExplorer();

        await changeInput(element, '.record-id-search', PARENT_ID.substring(0, 15));

        const rows = listRecords(element);
        expect(rows).toHaveLength(2);
        expect(rows[0].MatchedIn).toBe('Account.ParentId');
        expect(rows[1].MatchedIn).toBe(MAIN_RECORD_MATCH);
    });

    it('shows a hint and does not filter while the record ID is incomplete', async () => {
        const element = await createExplorer();

        await changeInput(element, '.record-id-search', '003000');

        expect(query(element, '.record-id-error')).not.toBeNull();
        expect(listRecords(element)).toHaveLength(3);
    });

    it('resolves the user names of the loaded events and filters by the chosen user', async () => {
        const element = await createExplorer();

        expect(getRecords.getLastConfig()).toEqual({
            records: [{ recordIds: [ALICE_ID, BOB_ID], fields: ['User.Name'] }]
        });
        getRecords.emit({
            results: [
                { statusCode: 200, result: { id: ALICE_ID, fields: { Name: { value: 'Alice Admin' } } } },
                { statusCode: 200, result: { id: BOB_ID, fields: { Name: { value: 'Bob Builder' } } } }
            ]
        });
        await flush();

        const options = query(element, '.user-options').options;
        expect(options.map((option) => option.label)).toEqual(['All users', 'Alice Admin (1)', 'Bob Builder (2)']);
        expect(listRecords(element)[0].UserName).toBe('Alice Admin');

        await changeInput(element, '.user-options', BOB_ID);

        expect(summary(element)).toBe('Showing 2 of 3 access events');
        expect(listRecords(element).every((row) => row.Created_By_ID__c === BOB_ID)).toBe(true);
    });

    it('combines a user found by name with the record ID search, and clears both', async () => {
        const element = await createExplorer();

        await changeInput(element, '.user-picker', ALICE_ID, { recordId: ALICE_ID });
        await changeInput(element, '.record-id-search', OTHER_CONTACT_ID);

        expect(listRecords(element)).toHaveLength(1);
        expect(listRecords(element)[0].Created_By_ID__c).toBe(ALICE_ID);

        query(element, '.clear-filters').click();
        await flush();

        expect(summary(element)).toBe('3 access events loaded');
    });

    it('reloads with a new time range when a quick range is picked', async () => {
        const element = await createExplorer();
        queryChunk.mockClear();

        const lastHour = Array.from(element.shadowRoot.querySelectorAll('.time-ranges lightning-button')).find(
            (button) => button.label === 'Last hour'
        );
        lastHour.click();
        await flush();

        const filter = queryChunk.mock.calls[0][0].config.indexFilters[0];
        expect(Date.parse(filter.toValue) - Date.parse(filter.fromValue)).toBe(60 * 60 * 1000);
    });

    it('reloads the custom range on Load', async () => {
        const element = await createExplorer();
        queryChunk.mockClear();

        await changeInput(element, '.start-date', '2026-12-01T00:00:00.000Z');
        await changeInput(element, '.end-date', '2026-12-02T00:00:00.000Z');
        query(element, '.load-button').click();
        await flush();

        expect(queryChunk.mock.calls[0][0].config.indexFilters[0]).toEqual({
            fieldName: 'Occurred_On__c',
            operator: 'RANGE',
            fromValue: '2026-12-01T00:00:00.000Z',
            toValue: '2026-12-02T00:00:00.000Z'
        });
    });

    it('shows the details of the selected access event', async () => {
        const element = await createExplorer();

        const list = query(element, 'c-rflib-big-object-record-list');
        list.dispatchEvent(
            new CustomEvent('recordselected', { detail: { key: 'k1', record: listRecords(element)[0] } })
        );
        await flush();

        const viewer = query(element, 'c-rflib-big-object-record-viewer');
        expect(viewer).not.toBeNull();
        expect(viewer.title).toBe('Access Event abcd0001-1');
        expect(viewer.fields.map((field) => field.apiName)).toContain('Additional_Details__c');

        viewer.dispatchEvent(new CustomEvent('closeviewer'));
        await flush();
        expect(query(element, 'c-rflib-big-object-record-viewer')).toBeNull();
    });

    it('stops at the record limit and warns', async () => {
        const toastHandler = jest.fn();
        const element = createElement('c-rflib-access-log-explorer', { is: RflibAccessLogExplorer });
        element.maxRecords = 2;
        element.addEventListener(ShowToastEventName, toastHandler);
        document.body.appendChild(element);
        await flush();
        await flush();

        expect(summary(element)).toBe('2 access events loaded');
        expect(toastHandler.mock.calls[0][0].detail.title).toBe('Record limit reached');
    });

    it('stops when the server cannot advance the cursor', async () => {
        queryChunk.mockResolvedValue(createChunk([EVENTS[0]], { isComplete: false, isStuck: true, message: 'Stuck' }));
        const toastHandler = jest.fn();
        await createExplorer(toastHandler);

        expect(queryChunk).toHaveBeenCalledTimes(1);
        expect(toastHandler.mock.calls[0][0].detail.message).toBe('Stuck');
    });

    it('reports a failed load', async () => {
        queryChunk.mockRejectedValue({ body: { message: 'No access' } });
        const toastHandler = jest.fn();
        const element = await createExplorer(toastHandler);

        expect(toastHandler.mock.calls[0][0].detail.message).toBe('No access');
        expect(summary(element)).toBe('0 access events loaded');
    });

    it('lets the user cancel a running load', async () => {
        let resolveChunk;
        queryChunk.mockReturnValue(
            new Promise((resolve) => {
                resolveChunk = resolve;
            })
        );
        const toastHandler = jest.fn();
        const element = await createExplorer(toastHandler);

        query(element, '.cancel-button').click();
        await flush();
        resolveChunk(createChunk(EVENTS));
        await flush();

        expect(toastHandler.mock.calls[0][0].detail.title).toBe('Load cancelled');
        expect(summary(element)).toBe('0 access events loaded');
    });

    it('explains why the access events cannot be read', async () => {
        describeConfig.mockResolvedValue(
            createDescription({ isValid: false, problems: [{ attribute: 'bigObjectApiName', message: 'No access' }] })
        );
        const element = await createExplorer();

        expect(query(element, '.config-problem').textContent).toBe('No access');
        expect(queryChunk).not.toHaveBeenCalled();
    });

    it('reports a failed describe', async () => {
        describeConfig.mockRejectedValue({ body: { message: 'Describe failed' } });
        const element = await createExplorer();

        expect(query(element, '.config-problem').textContent).toBe('Describe failed');
    });

    it('names the fields the user cannot read', async () => {
        describeConfig.mockResolvedValue(createDescription({ droppedFields: ['Additional_Details__c'] }));
        const element = await createExplorer();

        expect(query(element, '.dropped-fields').textContent).toContain('Additional_Details__c');
    });
});

describe('access event helpers', () => {
    it('normalizes record IDs to 15 characters', () => {
        expect(toId15(ACCOUNT_ID)).toBe('001000000000001');
        expect(toId15(' 001000000000001 ')).toBe('001000000000001');
        expect(toId15('not an id')).toBeNull();
        expect(toId15(null)).toBeNull();
    });

    it('reads the related records of the details and tolerates malformed details', () => {
        const details = parseDetails(EVENTS[0].Additional_Details__c);
        expect(details.objectName).toBe('Account');
        expect(details.configName).toBe('Account_Page');
        expect(details.relatedCount).toBe(3);

        const broken = parseDetails('{not json');
        expect(broken.relatedCount).toBe(0);
        expect(broken.objectName).toBeNull();
        expect(parseDetails(null).relatedCount).toBe(0);
        expect(parseDetails(JSON.stringify({ related: { A: 'x', B: ['bad'] } })).relatedCount).toBe(0);
    });

    it('names every place a record ID appears', () => {
        const row = {
            Related_Record_ID__c: ACCOUNT_ID,
            relatedById: parseDetails(JSON.stringify({ related: { A: [ACCOUNT_ID], B: [ACCOUNT_ID, ACCOUNT_ID] } }))
                .relatedById
        };
        expect(findMatches(row, '001000000000001')).toEqual([MAIN_RECORD_MATCH, 'A', 'B']);
        expect(findMatches(row, '003000000000001')).toEqual([]);
    });
});

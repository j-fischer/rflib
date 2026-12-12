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
import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getRecords } from 'lightning/uiRecordApi';
import { createLogger } from 'c/rflibLogger';
import { getValidPageSize } from 'c/rflibPaginator';

import describeConfig from '@salesforce/apex/rflib_BigObjectQueryController.describeConfig';
import queryChunk from '@salesforce/apex/rflib_BigObjectQueryController.queryChunk';

const logger = createLogger('AccessLogExplorer');

export const BIG_OBJECT = 'rflib_Access_Event__b';
export const INDEX_FIELDS = [
    'Occurred_On__c',
    'Event_Name__c',
    'Related_Record_ID__c',
    'Created_By_ID__c',
    'Event_ID__c'
];
const DETAIL_FIELDS = [...INDEX_FIELDS, 'Additional_Details__c'];
const QUERY_DISPLAY_FIELDS = ['Occurred_On__c', 'Event_Name__c', 'Related_Record_ID__c', 'Created_By_ID__c'];
const LIST_DISPLAY_FIELDS = [
    'Occurred_On__c',
    'UserName',
    'Event_Name__c',
    'Related_Record_ID__c',
    'ObjectName',
    'RelatedCount',
    'MatchedIn'
];

const FIELD_LABELS = {
    Occurred_On__c: 'Occurred On',
    Event_Name__c: 'Event',
    Related_Record_ID__c: 'Main Record',
    Created_By_ID__c: 'User ID',
    Event_ID__c: 'Event ID',
    Additional_Details__c: 'Details'
};

// Columns computed in the browser from the queried fields. The record list renders them like any other field.
const DERIVED_FIELDS = [
    { apiName: 'UserName', label: 'User', dataType: 'text' },
    { apiName: 'ObjectName', label: 'Object', dataType: 'text' },
    { apiName: 'ConfigName', label: 'Page Config', dataType: 'text' },
    { apiName: 'RelatedCount', label: 'Related Records', dataType: 'number' },
    { apiName: 'MatchedIn', label: 'Matched In', dataType: 'text' }
];

export const MAIN_RECORD_MATCH = 'Main record';
const DEFAULT_RANGE_HOURS = 24;
const DEFAULT_CHUNK_SIZE = 2000;
const DEFAULT_MAX_RECORDS = 50000;
const DEFAULT_PAGE_SIZE = 25;
// The user names of the loaded events are resolved through Lightning Data Service in one request.
const MAX_RESOLVED_USERS = 100;
const ID_PATTERN = /^[a-zA-Z0-9]{15}([a-zA-Z0-9]{3})?$/;
const HOUR_IN_MS = 60 * 60 * 1000;

export const TIME_RANGES = [
    { label: 'Last hour', hours: 1 },
    { label: 'Last 24 hours', hours: 24 },
    { label: 'Last 7 days', hours: 24 * 7 }
];

/**
 * Returns the case-sensitive 15 character form of a record ID, so 15 and 18 character IDs match each other, or
 * null when the value does not have the shape of a record ID.
 */
export function toId15(value) {
    if (typeof value !== 'string') {
        return null;
    }
    const trimmed = value.trim();
    return ID_PATTERN.test(trimmed) ? trimmed.substring(0, 15) : null;
}

/**
 * Reads the JSON details of an access event. Malformed details never break the page: the event is still listed,
 * with no related records.
 */
export function parseDetails(value) {
    let payload = {};
    try {
        payload = value ? JSON.parse(value) : {};
    } catch (e) {
        payload = {};
    }

    const related = payload && typeof payload.related === 'object' && payload.related ? payload.related : {};
    const relatedById = new Map();
    let relatedCount = 0;
    Object.keys(related).forEach((listName) => {
        const ids = Array.isArray(related[listName]) ? related[listName] : [];
        ids.forEach((recordId) => {
            const id15 = toId15(recordId);
            if (!id15) {
                return;
            }
            relatedCount += 1;
            const lists = relatedById.get(id15) || [];
            if (!lists.includes(listName)) {
                lists.push(listName);
            }
            relatedById.set(id15, lists);
        });
    });

    return {
        objectName: payload.object || null,
        configName: payload.config || null,
        relatedCount,
        relatedById
    };
}

/**
 * Names where a record ID appears in an access event: the main record, and every related list that holds it.
 */
export function findMatches(row, id15) {
    const matches = [];
    if (toId15(row.Related_Record_ID__c) === id15) {
        matches.push(MAIN_RECORD_MATCH);
    }
    const lists = row.relatedById.get(id15);
    if (lists) {
        matches.push(...lists);
    }
    return matches;
}

function reduceError(error) {
    return error?.body?.message || error?.message || JSON.stringify(error);
}

function toInteger(value, fallback) {
    const parsed = parseInt(value, 10);
    return isNaN(parsed) || parsed < 1 ? fallback : parsed;
}

export default class RflibAccessLogExplorer extends LightningElement {
    @api chunkSize = DEFAULT_CHUNK_SIZE;
    @api maxRecords = DEFAULT_MAX_RECORDS;
    @api pageSize = DEFAULT_PAGE_SIZE;

    startDate;
    endDate;

    isDescribing = true;
    problems = [];
    droppedFields = [];
    fieldInfos = [];
    detailFieldInfos = [];

    isLoading = false;
    hasLoaded = false;
    progressText = '';
    loadToken = 0;
    pendingRows = [];

    // All loaded events, enriched with the parsed details. A plain field: only the filtered list is handed on.
    loadedRows = [];
    records = [];

    selectedUserId = null;
    recordIdSearch = '';
    userNames = {};
    userRecordsParameter;
    userCounts = new Map();

    page = 1;
    selectedPageSize;
    numDisplayedRecords = 0;
    selectedKey = null;
    selectedRecord = null;

    userPickerFilter = {
        criteria: [{ fieldPath: 'IsActive', operator: 'eq', value: true }]
    };
    userPickerMatchingInfo = {
        primaryField: { fieldPath: 'Name' },
        additionalFields: [{ fieldPath: 'Username' }]
    };

    connectedCallback() {
        this.setRange(DEFAULT_RANGE_HOURS);
        this.describe();
    }

    get timeRanges() {
        return TIME_RANGES.map((range) => ({ ...range, key: String(range.hours) }));
    }

    get hasProblems() {
        return this.problems.length > 0;
    }

    get isReady() {
        return !this.isDescribing && !this.hasProblems;
    }

    get hasDroppedFields() {
        return this.droppedFields.length > 0;
    }

    get droppedFieldsText() {
        return this.droppedFields.join(', ');
    }

    get listDisplayFields() {
        return LIST_DISPLAY_FIELDS;
    }

    get indexFieldNames() {
        return INDEX_FIELDS;
    }

    get effectivePageSize() {
        return this.selectedPageSize || getValidPageSize(this.pageSize, DEFAULT_PAGE_SIZE);
    }

    get isLoadDisabled() {
        return this.isLoading || !this.startDate || !this.endDate;
    }

    get recordIdError() {
        const term = this.recordIdSearch.trim();
        return term && !toId15(term) ? 'Enter a 15 or 18 character record ID.' : null;
    }

    get hasFilters() {
        return !!this.selectedUserId || !!this.recordIdSearch.trim();
    }

    get isClearDisabled() {
        return !this.hasFilters;
    }

    get summaryText() {
        if (!this.hasLoaded) {
            return 'Pick a time range and load the access events.';
        }
        const total = this.loadedRows.length.toLocaleString();
        if (!this.hasFilters) {
            return total + ' access events loaded';
        }
        return 'Showing ' + this.records.length.toLocaleString() + ' of ' + total + ' access events';
    }

    get userOptions() {
        const options = [{ label: 'All users', value: '' }];
        const users = Array.from(this.userCounts.entries()).map(([userId, count]) => ({
            label: (this.userNames[userId] || userId) + ' (' + count.toLocaleString() + ')',
            value: userId
        }));
        users.sort((a, b) => a.label.localeCompare(b.label));
        return options.concat(users);
    }

    get selectedUserOption() {
        return this.selectedUserId || '';
    }

    get isRecordSelected() {
        return !!this.selectedRecord;
    }

    get selectedRecordTitle() {
        return this.selectedRecord ? 'Access Event ' + this.selectedRecord.Event_ID__c : null;
    }

    @wire(getRecords, { records: '$userRecordsParameter' })
    wiredUsers({ error, data }) {
        if (data) {
            const userNames = { ...this.userNames };
            data.results.forEach((result) => {
                if (result.statusCode === 200 && result.result) {
                    userNames[result.result.id] = result.result.fields.Name.value;
                }
            });
            this.userNames = userNames;
            this.applyUserNames();
        } else if (error) {
            logger.debug('Failed to resolve user names: {0}', JSON.stringify(error));
        }
    }

    setRange(hours) {
        const now = Date.now();
        this.endDate = new Date(now).toISOString();
        this.startDate = new Date(now - hours * HOUR_IN_MS).toISOString();
    }

    createConfig() {
        return {
            bigObjectApiName: BIG_OBJECT,
            indexFields: INDEX_FIELDS,
            sortDirection: 'DESC',
            displayFields: QUERY_DISPLAY_FIELDS,
            detailFields: DETAIL_FIELDS,
            filterableIndexDepth: 1,
            chunkSize: toInteger(this.chunkSize, DEFAULT_CHUNK_SIZE)
        };
    }

    async describe() {
        this.isDescribing = true;
        try {
            const description = await describeConfig({ config: this.createConfig() });
            if (!description.isValid) {
                logger.warn(
                    'Access Log Explorer cannot read the access events: {0}',
                    JSON.stringify(description.problems)
                );
                this.problems = description.problems.map((problem, index) => ({ ...problem, key: index }));
                return;
            }

            const fields = description.fields.map((field) => ({
                ...field,
                label: FIELD_LABELS[field.apiName] || field.label
            }));
            this.fieldInfos = fields.concat(DERIVED_FIELDS);
            this.detailFieldInfos = DETAIL_FIELDS.map((fieldName) =>
                fields.find((field) => field.apiName === fieldName)
            ).filter((field) => field);
            this.droppedFields = description.droppedFields || [];
            this.isDescribing = false;

            this.loadRecords();
        } catch (error) {
            logger.error('Failed to describe the access events: {0}', JSON.stringify(error));
            this.problems = [{ key: 0, attribute: null, message: reduceError(error) }];
        } finally {
            this.isDescribing = false;
        }
    }

    /**
     * Loads every access event of the time range, one chunk per round trip, through the RFLIB Big Object query
     * service. The range is the leading index field, so each chunk is an indexed query. It stops when the range
     * is exhausted, maxRecords is reached, the user cancels, or the server reports that the cursor cannot advance.
     */
    async loadRecords() {
        this.loadToken += 1;
        const token = this.loadToken;
        const maxRecords = toInteger(this.maxRecords, DEFAULT_MAX_RECORDS);
        const config = {
            ...this.createConfig(),
            indexFilters: [
                { fieldName: 'Occurred_On__c', operator: 'RANGE', fromValue: this.startDate, toValue: this.endDate }
            ]
        };

        logger.debug('Starting load {0} from {1} to {2}', token, this.startDate, this.endDate);

        this.pendingRows = [];
        this.isLoading = true;
        this.progressText = 'Loading access events';

        let cursor = null;
        try {
            for (;;) {
                const result = await queryChunk({ config, cursor });
                if (token !== this.loadToken) {
                    logger.debug('Discarding a chunk of the superseded load {0}', token);
                    return;
                }

                const loaded = this.pendingRows;
                result.records.forEach((record) => loaded.push(this.createRow(record)));
                cursor = result.cursor;
                this.progressText = 'Loaded ' + loaded.length.toLocaleString() + ' access events';

                if (loaded.length > maxRecords || (loaded.length === maxRecords && !result.isComplete)) {
                    loaded.length = maxRecords;
                    this.showToast(
                        'Record limit reached',
                        'Loaded the maximum of ' +
                            maxRecords.toLocaleString() +
                            ' access events. Pick a shorter time range to see the rest.',
                        'warning'
                    );
                    break;
                }
                if (result.isStuck) {
                    this.showToast('Load stopped', result.message, 'warning');
                    break;
                }
                if (result.isComplete) {
                    break;
                }
            }
        } catch (error) {
            if (token !== this.loadToken) {
                return;
            }
            logger.error('Failed to load access events: {0}', JSON.stringify(error));
            this.showToast('Failed to load access events', reduceError(error), 'error');
        }

        this.finishLoad();
    }

    createRow(record) {
        const details = parseDetails(record.Additional_Details__c);
        return {
            ...record,
            UserName: this.userNames[record.Created_By_ID__c] || record.Created_By_ID__c,
            ObjectName: details.objectName,
            ConfigName: details.configName,
            RelatedCount: details.relatedCount,
            MatchedIn: null,
            relatedById: details.relatedById
        };
    }

    finishLoad() {
        this.loadedRows = this.pendingRows;
        this.pendingRows = [];
        this.isLoading = false;
        this.hasLoaded = true;
        this.selectedKey = null;
        this.selectedRecord = null;
        this.page = 1;

        const userCounts = new Map();
        this.loadedRows.forEach((row) => {
            userCounts.set(row.Created_By_ID__c, (userCounts.get(row.Created_By_ID__c) || 0) + 1);
        });
        this.userCounts = userCounts;
        this.updateUserRecordsParameter();
        this.applyFilters();
    }

    updateUserRecordsParameter() {
        const recordIds = Array.from(this.userCounts.keys())
            .filter((userId) => toId15(userId) && !this.userNames[userId])
            .slice(0, MAX_RESOLVED_USERS);
        // An undefined parameter keeps the wire from firing when every name is known.
        this.userRecordsParameter = recordIds.length > 0 ? [{ recordIds, fields: ['User.Name'] }] : undefined;
    }

    applyUserNames() {
        this.loadedRows.forEach((row) => {
            row.UserName = this.userNames[row.Created_By_ID__c] || row.Created_By_ID__c;
        });
        this.applyFilters();
    }

    /**
     * Narrows the loaded events down to the chosen user and record ID. The record ID is looked up in the parsed
     * details, so it matches the main record and every related list, and 15 and 18 character IDs alike.
     */
    applyFilters() {
        const userId15 = toId15(this.selectedUserId);
        const recordId15 = toId15(this.recordIdSearch);

        this.records = this.loadedRows.filter((row) => {
            if (userId15 && toId15(row.Created_By_ID__c) !== userId15) {
                return false;
            }
            if (!recordId15) {
                row.MatchedIn = null;
                return true;
            }
            const matches = findMatches(row, recordId15);
            row.MatchedIn = matches.length > 0 ? matches.join(', ') : null;
            return matches.length > 0;
        });
        this.page = 1;
        logger.debug('Showing {0} of {1} access events', this.records.length, this.loadedRows.length);
    }

    handleStartDateChange(event) {
        this.startDate = event.target.value;
    }

    handleEndDateChange(event) {
        this.endDate = event.target.value;
    }

    handleTimeRange(event) {
        this.setRange(Number(event.target.dataset.hours));
        this.loadRecords();
    }

    handleLoad() {
        this.loadRecords();
    }

    handleCancel() {
        logger.debug('Cancelling load {0}', this.loadToken);
        this.loadToken += 1;
        this.finishLoad();
        this.showToast('Load cancelled', this.summaryText + '.', 'info');
    }

    handleUserPicked(event) {
        this.selectedUserId = event.detail.recordId || null;
        this.applyFilters();
    }

    handleUserOptionChange(event) {
        this.selectedUserId = event.detail.value || null;
        this.applyFilters();
    }

    handleRecordIdChange(event) {
        this.recordIdSearch = event.target.value || '';
        this.applyFilters();
    }

    handleClearFilters() {
        this.selectedUserId = null;
        this.recordIdSearch = '';
        this.applyFilters();
    }

    handleRefreshed(event) {
        const details = JSON.parse(event.detail);
        this.page = details.currentPage;
        this.numDisplayedRecords = details.numDisplayedRecords;
    }

    get totalPages() {
        return Math.max(1, Math.ceil(this.numDisplayedRecords / this.effectivePageSize));
    }

    handlePrevious() {
        if (this.page > 1) {
            this.page -= 1;
        }
    }

    handleNext() {
        if (this.page < this.totalPages) {
            this.page += 1;
        }
    }

    handleFirst() {
        this.page = 1;
    }

    handleLast() {
        this.page = this.totalPages;
    }

    handleGoToPage(event) {
        this.page = event.detail;
    }

    handlePageSizeChanged(event) {
        this.page = 1;
        this.selectedPageSize = event.detail;
    }

    handleRecordSelected(event) {
        this.selectedKey = event.detail.key;
        this.selectedRecord = event.detail.record;
    }

    handleCloseViewer() {
        this.selectedKey = null;
        this.selectedRecord = null;
    }

    showToast(title, message, variant) {
        if (!import.meta.env.SSR) {
            this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
        }
    }
}

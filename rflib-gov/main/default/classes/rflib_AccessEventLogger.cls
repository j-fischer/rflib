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

/**
 * @group Governance
 * @description Writes record access to the `rflib_Access_Event__b` big object. The format follows the RFLIB
 *              application events: the main record, if any, is the row's related record, and the IDs of the
 *              other records are stored as JSON in the additional details. A payload that does not fit into
 *              the additional details field is split into rows that share the same `viewId`; `Event_ID__c`
 *              (view ID and part number) keeps those rows apart in the index.
 *
 *              Rows are written asynchronously through RFLIB's big object executor, because big object inserts
 *              cannot share a transaction with other DML. When the transaction has no queueable job left, the
 *              access is logged as an RFLIB error and dropped, so the caller never fails.
 *
 *              Payload: `{"v":1,"config":"...","object":"Case","viewId":"...","related":{"<list>":["<id>",...]},"part":1,"of":1}`
 */
@SuppressWarnings('PMD.ClassNamingConventions')
public inherited sharing class rflib_AccessEventLogger {

    public static final String VIEW_EVENT_NAME = 'rflib-access-view';
    public static final String QUERY_EVENT_NAME = 'rflib-access-query';

    public static final Integer PAYLOAD_VERSION = 1;

    /** Related record ID of audited queries, which have no main record. Same value as RFLIB application events. */
    public static final String NO_RECORD_ID = 'NO_RECORD_ID';

    private static final rflib_Logger LOGGER = rflib_LoggerUtil.getFactory().createLogger('rflib_AccessEventLogger');

    // Stays below the 32,768 character limit of rflib_Access_Event__b.Additional_Details__c.
    @TestVisible
    private static Integer maxPayloadSize = 32000;

    @TestVisible
    private static rflib_BigObjectDatabaseExecutor bigObjectExecutor {
        get {
            if (bigObjectExecutor == null) {
                bigObjectExecutor = new rflib_DefaultBigObjectDatabaseExecutor();
            }
            return bigObjectExecutor;
        }
        set;
    }

    // Allows a test to simulate a transaction that has used up its queueable jobs.
    @TestVisible
    private static Integer queueableJobsLeft {
        get {
            return queueableJobsLeft ?? Limits.getLimitQueueableJobs() - Limits.getQueueableJobs();
        }
        set;
    }

    /**
     * @description Log one access, split into as many rows as the payload size requires.
     * @param  eventName    `rflib-access-view`, the event name configured for the page, or `rflib-access-query`.
     * @param  mainRecordId The record the access is about, or null when there is none.
     * @param  configName   The access log page configuration, or null when the access was not a page view.
     * @param  objectName   API name of the object of the main record or of the query.
     * @param  related      Record IDs by list name, in the order they should appear in the payload.
     */
    public static void logAccess(
        String eventName,
        Id mainRecordId,
        String configName,
        String objectName,
        Map<String, List<Id>> related
    ) {
        if (queueableJobsLeft <= 0) {
            LOGGER.error(
                'No queueable job left in this transaction, access to {0} ({1}) was not written',
                new List<Object>{ mainRecordId != null ? String.valueOf(mainRecordId) : objectName, eventName }
            );
            return;
        }

        String viewId = EncodingUtil.convertToHex(Crypto.generateAesKey(128)).left(8);
        Datetime occurredOn = Datetime.now();
        String relatedRecordId = mainRecordId != null ? String.valueOf(mainRecordId) : NO_RECORD_ID;

        List<Map<String, List<Id>>> parts = split(configName, objectName, viewId, related);

        List<rflib_Access_Event__b> rows = new List<rflib_Access_Event__b>();
        for (Integer i = 0; i < parts.size(); i++) {
            String payload = JSON.serialize(createPayload(configName, objectName, viewId, parts[i], i + 1, parts.size()), true);
            rows.add(
                new rflib_Access_Event__b(
                    Occurred_On__c = occurredOn,
                    Event_Name__c = eventName,
                    Related_Record_ID__c = relatedRecordId,
                    Created_By_ID__c = UserInfo.getUserId(),
                    Event_ID__c = viewId + '-' + (i + 1),
                    Additional_Details__c = payload
                )
            );
        }

        bigObjectExecutor.insertImmediate(rows);
    }

    private static List<Map<String, List<Id>>> split(
        String configName,
        String objectName,
        String viewId,
        Map<String, List<Id>> related
    ) {
        // Largest possible envelope: an empty related map and generous part numbers.
        Integer envelopeSize = JSON.serialize(
            createPayload(configName, objectName, viewId, new Map<String, List<Id>>(), 99999, 99999),
            true
        ).length();

        List<Map<String, List<Id>>> parts = new List<Map<String, List<Id>>>();
        Map<String, List<Id>> current = new Map<String, List<Id>>();
        Integer currentSize = envelopeSize;

        for (String listName : related.keySet()) {
            List<Id> recordIds = related.get(listName) ?? new List<Id>();
            Integer listSize = JSON.serialize(listName).length() + 4; // "name":[],

            if (recordIds.isEmpty()) {
                if (currentSize + listSize > maxPayloadSize && !current.isEmpty()) {
                    parts.add(current);
                    current = new Map<String, List<Id>>();
                    currentSize = envelopeSize;
                }
                current.put(listName, new List<Id>());
                currentSize += listSize;
                continue;
            }

            for (Id recordId : recordIds) {
                Integer idSize = String.valueOf(recordId).length() + 3; // "id",
                Integer added = current.containsKey(listName) ? idSize : idSize + listSize;

                if (currentSize + added > maxPayloadSize && !current.isEmpty()) {
                    parts.add(current);
                    current = new Map<String, List<Id>>();
                    currentSize = envelopeSize;
                    added = idSize + listSize;
                }

                if (!current.containsKey(listName)) {
                    current.put(listName, new List<Id>());
                }
                current.get(listName).add(recordId);
                currentSize += added;
            }
        }

        parts.add(current);
        return parts;
    }

    private static Map<String, Object> createPayload(
        String configName,
        String objectName,
        String viewId,
        Map<String, List<Id>> related,
        Integer part,
        Integer partCount
    ) {
        return new Map<String, Object>{
            'v' => PAYLOAD_VERSION,
            'config' => configName,
            'object' => objectName,
            'viewId' => viewId,
            'related' => related,
            'part' => part,
            'of' => partCount
        };
    }
}

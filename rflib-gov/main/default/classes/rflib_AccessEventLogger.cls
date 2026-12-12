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
 * @description Logs record access as RFLIB application events. The main record, if any, is the event's
 *              related record; the IDs of the other records are stored as JSON in the additional details.
 *              A payload that does not fit into the additional details field is split into parts that
 *              share the same `viewId`, because the application event service would otherwise cut off
 *              the start of the JSON.
 *
 *              Payload: `{"v":1,"config":"...","object":"Case","viewId":"...","related":{"<list>":["<id>",...]},"part":1,"of":1}`
 */
@SuppressWarnings('PMD.ClassNamingConventions')
public inherited sharing class rflib_AccessEventLogger {

    public static final String VIEW_EVENT_NAME = 'rflib-access-view';
    public static final String QUERY_EVENT_NAME = 'rflib-access-query';

    public static final Integer PAYLOAD_VERSION = 1;

    // Stays below rflib_DefaultApplicationEventService.MAX_ADDITIONAL_DETAIL_SIZE, which truncates values
    // of that size or larger.
    @TestVisible
    private static Integer maxPayloadSize = 32000;

    @TestVisible
    private static rflib_ApplicationEventLogger appEventLogger {
        get {
            if (appEventLogger == null) {
                appEventLogger = rflib_LoggerUtil.getApplicationEventLogger();
            }
            return appEventLogger;
        }
        set;
    }

    /**
     * @description Log one access, split into as many application events as the payload size requires.
     * @param  eventName    Name of the application event.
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
        String viewId = EncodingUtil.convertToHex(Crypto.generateAesKey(128)).left(8);

        List<Map<String, List<Id>>> parts = split(configName, objectName, viewId, related);

        List<rflib_ApplicationEventDetails> events = new List<rflib_ApplicationEventDetails>();
        for (Integer i = 0; i < parts.size(); i++) {
            String payload = JSON.serialize(createPayload(configName, objectName, viewId, parts[i], i + 1, parts.size()), true);
            events.add(new rflib_ApplicationEventDetails(eventName, mainRecordId, payload));
        }

        appEventLogger.logApplicationEvents(events);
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

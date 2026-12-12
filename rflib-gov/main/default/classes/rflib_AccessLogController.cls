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
 * @description Controller of the `rflibAccessLogContainer` component. Logs one application event per record
 *              view that holds the viewed record and the IDs of the related records the page showed, as
 *              configured in `rflib_Access_Log_Page__mdt` and `rflib_Access_Log_Related__mdt`.
 *
 *              All record queries run in user mode with sharing, so only records the user can see are logged.
 *              They use the plain `rflib_SOQL` builder, not `rflib_GovSOQL`, so the rows are not logged twice.
 *              An invalid related entry is logged as an RFLIB error and skipped; logging never fails the page.
 */
@SuppressWarnings('PMD.ClassNamingConventions')
public with sharing class rflib_AccessLogController {

    public static final String MAIN_RECORD_MOCK_ID = 'rflib_AccessLog.mainRecord';
    public static final String RELATED_MOCK_ID_PREFIX = 'rflib_AccessLog.';

    private static final String RELATION_TYPE_PARENT = 'Parent';

    private static final rflib_Logger LOGGER = rflib_LoggerUtil.getFactory().createLogger('rflib_AccessLogController');

    @TestVisible
    private static rflib_Access_Log_Page__mdt pageOverride;

    @TestVisible
    private static List<rflib_Access_Log_Related__mdt> relatedOverride;

    /**
     * @description Log that the current user viewed a record on a page configured for access logging.
     * @param  configName DeveloperName of the `rflib_Access_Log_Page__mdt` record of the page.
     * @param  recordId   The record shown on the page.
     */
    @AuraEnabled
    public static void logView(String configName, Id recordId) {
        try {
            LOGGER.debug('logView({0}, {1})', new Object[] { configName, recordId });
            new ViewLogger(configName, recordId).log();
        } catch (Exception ex) {
            LOGGER.error('Failed to log the view of record {0} for access log config {1}', new Object[] { recordId, configName }, ex);
        }
    }

    private static rflib_Access_Log_Page__mdt getPage(String configName) {
        if (pageOverride != null) {
            return pageOverride;
        }
        return String.isBlank(configName) ? null : rflib_Access_Log_Page__mdt.getInstance(configName);
    }

    private static List<rflib_Access_Log_Related__mdt> getRelatedEntries(String configName) {
        if (relatedOverride != null) {
            return relatedOverride;
        }
        return [
            SELECT DeveloperName, Relation_Type__c, Object_API_Name__c, Lookup_Field__c, Conditions__c, Sort_Order__c
            FROM rflib_Access_Log_Related__mdt
            WHERE Access_Log_Page__r.DeveloperName = :configName
            ORDER BY Sort_Order__c, DeveloperName
        ];
    }

    private class ViewLogger {
        private final String configName;
        private final Id recordId;
        private final SObjectType mainType;
        private final String mainObjectName;
        private final Map<String, SObjectField> mainFields;

        private final Set<String> mainRecordFields = new Set<String>{ 'Id' };
        private final List<Entry> entries = new List<Entry>();

        public ViewLogger(String configName, Id recordId) {
            this.configName = configName;
            this.recordId = recordId;
            this.mainType = recordId.getSObjectType();
            DescribeSObjectResult describe = mainType.getDescribe();
            this.mainObjectName = describe.getName();
            this.mainFields = describe.fields.getMap();
        }

        public void log() {
            rflib_Access_Log_Page__mdt page = getPage(configName);
            if (page == null) {
                LOGGER.warn('Access log config {0} does not exist', new Object[] { configName });
                return;
            }
            if (!page.Is_Active__c) {
                LOGGER.debug('Access log config {0} is not active', new Object[] { configName });
                return;
            }
            if (!mainObjectName.equalsIgnoreCase(page.Object_API_Name__c)) {
                LOGGER.warn(
                    'Access log config {0} is for {1}, but record {2} is a {3}',
                    new Object[] { configName, page.Object_API_Name__c, recordId, mainObjectName }
                );
                return;
            }

            for (rflib_Access_Log_Related__mdt config : getRelatedEntries(configName)) {
                prepare(config);
            }

            SObject mainRecord = rflib_SOQL.of(mainObjectName)
                .with(mainRecordFields)
                .byId(recordId)
                .userMode()
                .withSharing()
                .mockId(MAIN_RECORD_MOCK_ID)
                .toObject();

            if (mainRecord == null) {
                LOGGER.warn('Record {0} is not accessible for the current user; no access is logged', new Object[] { recordId });
                return;
            }

            Map<String, List<Id>> related = new Map<String, List<Id>>();
            for (Entry entry : entries) {
                try {
                    related.put(entry.key, entry.isParent ? readParent(entry, mainRecord) : queryChildren(entry, mainRecord));
                } catch (Exception ex) {
                    LOGGER.error('Failed to read access log entry {0}; skipping it', new Object[] { entry.config.DeveloperName }, ex);
                }
            }

            rflib_AccessEventLogger.logAccess(
                String.isBlank(page.Event_Name__c) ? rflib_AccessEventLogger.VIEW_EVENT_NAME : page.Event_Name__c,
                recordId,
                page.DeveloperName,
                mainObjectName,
                related
            );
        }

        private void prepare(rflib_Access_Log_Related__mdt config) {
            try {
                Entry entry = new Entry(config);
                if (entry.isParent) {
                    DescribeFieldResult lookup = describeField(mainFields, config.Lookup_Field__c, mainObjectName);
                    if (lookup.getType() != Schema.DisplayType.REFERENCE) {
                        throw new rflib_AccessLogConditions.ConfigException('Field ' + lookup.getName() + ' is not a lookup');
                    }
                    if (!lookup.isAccessible()) {
                        LOGGER.debug('User cannot read {0}.{1}; skipping entry {2}', new Object[] { mainObjectName, lookup.getName(), config.DeveloperName });
                        return;
                    }
                    entry.lookupField = lookup.getName();
                    entry.key = mainObjectName + '.' + entry.lookupField;
                    mainRecordFields.add(entry.lookupField);
                } else {
                    DescribeSObjectResult child = Schema.describeSObjects(new List<String>{ config.Object_API_Name__c })[0];
                    if (!child.isAccessible()) {
                        LOGGER.debug('User cannot read {0}; skipping entry {1}', new Object[] { child.getName(), config.DeveloperName });
                        return;
                    }

                    DescribeFieldResult lookup = describeField(child.fields.getMap(), config.Lookup_Field__c, child.getName());
                    if (!lookup.getReferenceTo().contains(mainType)) {
                        throw new rflib_AccessLogConditions.ConfigException(
                            'Field ' + child.getName() + '.' + lookup.getName() + ' does not point to ' + mainObjectName
                        );
                    }

                    entry.childObjectName = child.getName();
                    entry.lookupField = lookup.getName();
                    entry.key = entry.childObjectName + '.' + entry.lookupField;
                    entry.conditions = new rflib_AccessLogConditions(child.getSObjectType(), mainType, config.Conditions__c);

                    for (String fieldName : entry.conditions.getRecordFieldReferences()) {
                        if (!mainFields.get(fieldName.toLowerCase()).getDescribe().isAccessible()) {
                            LOGGER.debug('User cannot read {0}.{1}; skipping entry {2}', new Object[] { mainObjectName, fieldName, config.DeveloperName });
                            return;
                        }
                    }
                    mainRecordFields.addAll(entry.conditions.getRecordFieldReferences());
                }
                entries.add(entry);
            } catch (Exception ex) {
                LOGGER.error('Invalid access log entry {0}; skipping it', new Object[] { config.DeveloperName }, ex);
            }
        }

        private List<Id> readParent(Entry entry, SObject mainRecord) {
            Id parentId = (Id) mainRecord.get(entry.lookupField);
            return parentId == null ? new List<Id>() : new List<Id>{ parentId };
        }

        private List<Id> queryChildren(Entry entry, SObject mainRecord) {
            rflib_SOQL.Queryable query = rflib_SOQL.of(entry.childObjectName)
                .with('Id')
                .userMode()
                .withSharing()
                .mockId(RELATED_MOCK_ID_PREFIX + entry.config.DeveloperName);

            List<Id> result = new List<Id>();
            for (SObject record : entry.conditions.apply(query, entry.lookupField, mainRecord).toList()) {
                result.add(record.Id);
            }
            return result;
        }

        private DescribeFieldResult describeField(Map<String, SObjectField> fields, String fieldName, String objectName) {
            SObjectField field = String.isBlank(fieldName) ? null : fields.get(fieldName.toLowerCase());
            if (field == null) {
                throw new rflib_AccessLogConditions.ConfigException('Field does not exist: ' + objectName + '.' + fieldName);
            }
            return field.getDescribe();
        }
    }

    private class Entry {
        public final rflib_Access_Log_Related__mdt config;
        public final Boolean isParent;
        public String key;
        public String childObjectName;
        public String lookupField;
        public rflib_AccessLogConditions conditions;

        public Entry(rflib_Access_Log_Related__mdt config) {
            this.config = config;
            this.isParent = config.Relation_Type__c == RELATION_TYPE_PARENT;
        }
    }
}

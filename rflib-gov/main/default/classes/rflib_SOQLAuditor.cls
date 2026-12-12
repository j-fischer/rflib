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
 * @description Logs the records that `rflib_GovSOQL` queries returned as accessed, in an application event
 *              named `rflib-access-query`. Auditing is off unless the `Governance_SOQL_Audit_Enabled`
 *              RFLIB Global Setting is set to `true`, so the wrapper behaves exactly like the plain builder
 *              by default. Auditing never fails a query: any error is logged and swallowed.
 */
@SuppressWarnings('PMD.ClassNamingConventions')
public inherited sharing class rflib_SOQLAuditor {

    public static final String SWITCH_SETTING_NAME = 'Governance_SOQL_Audit_Enabled';

    private static final rflib_Logger LOGGER = rflib_LoggerUtil.getFactory().createLogger('rflib_SOQLAuditor');

    @TestVisible
    private static Boolean switchLoaded = false;

    @TestVisible
    private static rflib_Global_Setting__mdt switchSetting;

    /**
     * @description Whether auditing is switched on. Reads the Global Setting once per transaction.
     */
    public static Boolean isEnabled {
        get {
            if (!switchLoaded) {
                switchSetting = rflib_Global_Setting__mdt.getInstance(SWITCH_SETTING_NAME);
                switchLoaded = true;
            }
            return switchSetting != null && Boolean.valueOf(switchSetting.Value__c?.trim()) == true;
        }
    }

    /**
     * @description Log the given records as accessed. Rows without an ID, such as aggregate results, are skipped.
     * @param  objectName API name of the queried object.
     * @param  records    The records the query returned.
     */
    public static void audit(String objectName, List<SObject> records) {
        if (!isEnabled || records == null || records.isEmpty()) {
            return;
        }

        try {
            Set<Id> recordIds = new Set<Id>();
            for (SObject record : records) {
                if (record != null && !(record instanceof AggregateResult) && record.Id != null) {
                    recordIds.add(record.Id);
                }
            }
            log(objectName, recordIds);
        } catch (Exception ex) {
            LOGGER.error('Failed to audit query on {0}', new Object[] { objectName }, ex);
        }
    }

    /**
     * @description Log the given record IDs as accessed.
     * @param  objectName API name of the queried object.
     * @param  recordIds  The IDs of the records the query returned.
     */
    public static void audit(String objectName, Set<Id> recordIds) {
        if (!isEnabled || recordIds == null || recordIds.isEmpty()) {
            return;
        }

        try {
            Set<Id> nonNullIds = recordIds.clone();
            nonNullIds.remove(null);
            log(objectName, nonNullIds);
        } catch (Exception ex) {
            LOGGER.error('Failed to audit query on {0}', new Object[] { objectName }, ex);
        }
    }

    private static void log(String objectName, Set<Id> recordIds) {
        if (recordIds.isEmpty()) {
            return;
        }

        rflib_AccessEventLogger.logAccess(
            rflib_AccessEventLogger.QUERY_EVENT_NAME,
            null,
            null,
            objectName,
            new Map<String, List<Id>>{ objectName => new List<Id>(recordIds) }
        );
    }
}

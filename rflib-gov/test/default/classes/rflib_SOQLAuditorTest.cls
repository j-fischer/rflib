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
@IsTest
@SuppressWarnings('PMD.ClassNamingConventions')
private class rflib_SOQLAuditorTest {

    private static rflib_GovMockApplicationEventLogger setupMockLogger() {
        rflib_GovMockApplicationEventLogger mockLogger = new rflib_GovMockApplicationEventLogger();
        rflib_AccessEventLogger.appEventLogger = mockLogger;
        return mockLogger;
    }

    private static void setSwitch(String value) {
        rflib_SOQLAuditor.switchLoaded = true;
        rflib_SOQLAuditor.switchSetting = value == null
            ? null
            : new rflib_Global_Setting__mdt(DeveloperName = rflib_SOQLAuditor.SWITCH_SETTING_NAME, Value__c = value);
    }

    private static Id fakeId(String prefix, Integer num) {
        return Id.valueOf(prefix + String.valueOf(num).leftPad(12, '0'));
    }

    @IsTest
    private static void testIsEnabledReadsGlobalSettingOnce() {
        Boolean expected = rflib_Global_Setting__mdt.getInstance(rflib_SOQLAuditor.SWITCH_SETTING_NAME)?.Value__c?.trim() == 'true';

        Assert.areEqual(expected, rflib_SOQLAuditor.isEnabled);
        Assert.isTrue(rflib_SOQLAuditor.switchLoaded);
    }

    @IsTest
    private static void testIsEnabledValues() {
        setSwitch(null);
        Assert.isFalse(rflib_SOQLAuditor.isEnabled, 'Missing setting means off');

        setSwitch('false');
        Assert.isFalse(rflib_SOQLAuditor.isEnabled);

        setSwitch('anything');
        Assert.isFalse(rflib_SOQLAuditor.isEnabled);

        setSwitch(' TRUE ');
        Assert.isTrue(rflib_SOQLAuditor.isEnabled);
    }

    @IsTest
    private static void testAuditDoesNothingWhenSwitchedOff() {
        rflib_GovMockApplicationEventLogger mockLogger = setupMockLogger();
        setSwitch('false');

        rflib_SOQLAuditor.audit('Account', new List<SObject>{ new Account(Id = fakeId('001', 1)) });
        rflib_SOQLAuditor.audit('Account', new Set<Id>{ fakeId('001', 1) });

        Assert.areEqual(0, mockLogger.capturedEvents.size());
    }

    @IsTest
    private static void testAuditRecords() {
        rflib_GovMockApplicationEventLogger mockLogger = setupMockLogger();
        setSwitch('true');

        rflib_SOQLAuditor.audit('Account', new List<SObject>{
            new Account(Id = fakeId('001', 1)),
            new Account(Name = 'No Id'),
            null,
            new Account(Id = fakeId('001', 2)),
            new Account(Id = fakeId('001', 1))
        });

        Assert.areEqual(1, mockLogger.capturedEvents.size());
        Assert.areEqual(rflib_AccessEventLogger.QUERY_EVENT_NAME, mockLogger.capturedEvents[0].eventName);
        Assert.isNull(mockLogger.capturedEvents[0].relatedRecordId);
        Assert.areEqual('Account', mockLogger.payload(0).get('object'));

        List<Object> loggedIds = (List<Object>) mockLogger.related(0).get('Account');
        Assert.areEqual(2, loggedIds.size(), 'Rows without ID are skipped and duplicates logged once');
    }

    @IsTest
    private static void testAuditIds() {
        rflib_GovMockApplicationEventLogger mockLogger = setupMockLogger();
        setSwitch('true');

        rflib_SOQLAuditor.audit('Account', new Set<Id>{ fakeId('001', 1), null });

        Assert.areEqual(1, mockLogger.capturedEvents.size());
        Assert.areEqual(1, ((List<Object>) mockLogger.related(0).get('Account')).size());
    }

    @IsTest
    private static void testAuditSkipsEmptyResults() {
        rflib_GovMockApplicationEventLogger mockLogger = setupMockLogger();
        setSwitch('true');

        rflib_SOQLAuditor.audit('Account', (List<SObject>) null);
        rflib_SOQLAuditor.audit('Account', new List<SObject>());
        rflib_SOQLAuditor.audit('Account', new List<SObject>{ new Account(Name = 'No Id') });
        rflib_SOQLAuditor.audit('Account', (Set<Id>) null);
        rflib_SOQLAuditor.audit('Account', new Set<Id>());
        rflib_SOQLAuditor.audit('Account', new Set<Id>{ null });

        Assert.areEqual(0, mockLogger.capturedEvents.size());
    }

    @IsTest
    private static void testAuditNeverThrows() {
        rflib_AccessEventLogger.appEventLogger = new rflib_GovMockApplicationEventLogger(new DmlException('Simulated failure'));
        setSwitch('true');

        Test.startTest();
        rflib_SOQLAuditor.audit('Account', new List<SObject>{ new Account(Id = fakeId('001', 1)) });
        rflib_SOQLAuditor.audit('Account', new Set<Id>{ fakeId('001', 1) });
        Test.stopTest();

        Assert.isTrue(true, 'Errors while auditing must not fail the query');
    }
}

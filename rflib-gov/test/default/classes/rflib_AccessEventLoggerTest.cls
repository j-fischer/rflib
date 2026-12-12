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
private class rflib_AccessEventLoggerTest {

    private static final Id CASE_ID = fakeId('500', 1);

    private static rflib_GovMockBigObjectExecutor setupMockLogger() {
        rflib_GovMockBigObjectExecutor mockLogger = new rflib_GovMockBigObjectExecutor();
        rflib_AccessEventLogger.bigObjectExecutor = mockLogger;
        return mockLogger;
    }

    private static Id fakeId(String prefix, Integer num) {
        return Id.valueOf(prefix + String.valueOf(num).leftPad(12, '0'));
    }

    private static List<Id> fakeIds(String prefix, Integer count) {
        List<Id> result = new List<Id>();
        for (Integer i = 1; i <= count; i++) {
            result.add(fakeId(prefix, i));
        }
        return result;
    }

    @IsTest
    private static void testLogAccessSinglePart() {
        rflib_GovMockBigObjectExecutor mockLogger = setupMockLogger();

        Test.startTest();
        rflib_AccessEventLogger.logAccess(
            rflib_AccessEventLogger.VIEW_EVENT_NAME,
            CASE_ID,
            'Case_Record_Page',
            'Case',
            new Map<String, List<Id>>{
                'Case.ParentId' => fakeIds('500', 2),
                'Case.AccountId' => new List<Id>{ fakeId('001', 1) },
                'CaseComment.ParentId' => new List<Id>()
            }
        );
        Test.stopTest();

        Assert.areEqual(1, mockLogger.rows.size());
        Assert.areEqual(rflib_AccessEventLogger.VIEW_EVENT_NAME, mockLogger.rows[0].Event_Name__c);
        Assert.areEqual(String.valueOf(CASE_ID), mockLogger.rows[0].Related_Record_ID__c);
        Assert.areEqual(UserInfo.getUserId(), mockLogger.rows[0].Created_By_ID__c);
        Assert.isNotNull(mockLogger.rows[0].Occurred_On__c);

        Map<String, Object> payload = mockLogger.payload(0);
        Assert.areEqual(payload.get('viewId') + '-1', mockLogger.rows[0].Event_ID__c);
        Assert.areEqual(1, payload.get('v'));
        Assert.areEqual('Case_Record_Page', payload.get('config'));
        Assert.areEqual('Case', payload.get('object'));
        Assert.areEqual(8, ((String) payload.get('viewId')).length());
        Assert.areEqual(1, payload.get('part'));
        Assert.areEqual(1, payload.get('of'));

        Map<String, Object> related = mockLogger.related(0);
        Assert.areEqual(2, ((List<Object>) related.get('Case.ParentId')).size());
        Assert.areEqual(String.valueOf(fakeId('001', 1)), ((List<Object>) related.get('Case.AccountId'))[0]);
        Assert.areEqual(0, ((List<Object>) related.get('CaseComment.ParentId')).size(), 'Lists without rows are kept');
    }

    @IsTest
    private static void testLogAccessOmitsMissingConfigAndRecord() {
        rflib_GovMockBigObjectExecutor mockLogger = setupMockLogger();

        rflib_AccessEventLogger.logAccess(
            rflib_AccessEventLogger.QUERY_EVENT_NAME,
            null,
            null,
            'Account',
            new Map<String, List<Id>>{ 'Account' => fakeIds('001', 1) }
        );

        Assert.areEqual(1, mockLogger.rows.size());
        Assert.areEqual(rflib_AccessEventLogger.NO_RECORD_ID, mockLogger.rows[0].Related_Record_ID__c);
        Assert.isFalse(mockLogger.payload(0).containsKey('config'));
    }

    @IsTest
    private static void testLogAccessSplitsLargePayload() {
        rflib_GovMockBigObjectExecutor mockLogger = setupMockLogger();
        rflib_AccessEventLogger.maxPayloadSize = 400;

        List<Id> childIds = fakeIds('500', 30);
        List<Id> contactIds = fakeIds('003', 5);

        rflib_AccessEventLogger.logAccess(
            rflib_AccessEventLogger.VIEW_EVENT_NAME,
            CASE_ID,
            'Case_Record_Page',
            'Case',
            new Map<String, List<Id>>{ 'Case.ParentId' => childIds, 'Contact.Case__c' => contactIds }
        );

        Integer partCount = mockLogger.rows.size();
        Assert.isTrue(partCount > 1, 'Expected the payload to be split, got ' + partCount + ' part(s)');

        String viewId = (String) mockLogger.payload(0).get('viewId');
        List<Object> loggedChildIds = new List<Object>();
        List<Object> loggedContactIds = new List<Object>();
        for (Integer i = 0; i < partCount; i++) {
            Assert.isTrue(mockLogger.rows[i].Additional_Details__c.length() <= 400, 'Part ' + (i + 1) + ' is too large');
            Assert.areEqual(String.valueOf(CASE_ID), mockLogger.rows[i].Related_Record_ID__c);
            Assert.areEqual(viewId + '-' + (i + 1), mockLogger.rows[i].Event_ID__c, 'Each part has its own index key');
            Assert.areEqual(mockLogger.rows[0].Occurred_On__c, mockLogger.rows[i].Occurred_On__c);

            Map<String, Object> payload = mockLogger.payload(i);
            Assert.areEqual(viewId, payload.get('viewId'));
            Assert.areEqual(i + 1, payload.get('part'));
            Assert.areEqual(partCount, payload.get('of'));

            Map<String, Object> related = mockLogger.related(i);
            if (related.containsKey('Case.ParentId')) {
                loggedChildIds.addAll((List<Object>) related.get('Case.ParentId'));
            }
            if (related.containsKey('Contact.Case__c')) {
                loggedContactIds.addAll((List<Object>) related.get('Contact.Case__c'));
            }
        }

        Assert.areEqual(JSON.serialize(childIds), JSON.serialize(loggedChildIds), 'Every ID is logged once, in order');
        Assert.areEqual(JSON.serialize(contactIds), JSON.serialize(loggedContactIds), 'Every ID is logged once, in order');
    }

    @IsTest
    private static void testLogAccessDropsRowsWhenNoQueueableJobIsLeft() {
        rflib_GovMockBigObjectExecutor mockLogger = setupMockLogger();
        rflib_AccessEventLogger.queueableJobsLeft = 0;

        rflib_AccessEventLogger.logAccess(
            rflib_AccessEventLogger.VIEW_EVENT_NAME,
            CASE_ID,
            'Case_Record_Page',
            'Case',
            new Map<String, List<Id>>()
        );

        Assert.areEqual(0, mockLogger.rows.size());
    }

    @IsTest
    private static void testDefaultsUseTheTransactionLimitsAndTheRflibExecutor() {
        Assert.isTrue(rflib_AccessEventLogger.queueableJobsLeft > 0);
        Assert.isTrue(rflib_AccessEventLogger.bigObjectExecutor instanceof rflib_DefaultBigObjectDatabaseExecutor);
    }
}

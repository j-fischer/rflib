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
private class rflib_AccessLogControllerTest {

    private static final Id ACCOUNT_ID = rflib_SOQL.IdGenerator.get(Account.SObjectType);
    private static final Id PARENT_ID = rflib_SOQL.IdGenerator.get(Account.SObjectType);

    private static rflib_GovMockApplicationEventLogger setupMockLogger() {
        rflib_GovMockApplicationEventLogger mockLogger = new rflib_GovMockApplicationEventLogger();
        rflib_AccessEventLogger.appEventLogger = mockLogger;
        return mockLogger;
    }

    private static rflib_Access_Log_Page__mdt page(String objectName, Boolean isActive, String eventName) {
        rflib_Access_Log_Page__mdt result = new rflib_Access_Log_Page__mdt(
            DeveloperName = 'Account_Page',
            Object_API_Name__c = objectName,
            Is_Active__c = isActive,
            Event_Name__c = eventName
        );
        rflib_AccessLogController.pageOverride = result;
        return result;
    }

    private static rflib_Access_Log_Related__mdt entry(String name, String relationType, String objectName, String lookupField, String conditions) {
        return new rflib_Access_Log_Related__mdt(
            DeveloperName = name,
            Relation_Type__c = relationType,
            Object_API_Name__c = objectName,
            Lookup_Field__c = lookupField,
            Conditions__c = conditions
        );
    }

    private static void mockMainRecord(SObject record) {
        rflib_SOQL.mock(rflib_AccessLogController.MAIN_RECORD_MOCK_ID)
            .thenReturn(record == null ? new List<SObject>() : new List<SObject>{ record });
    }

    private static void mockChildren(String entryName, List<SObject> records) {
        rflib_SOQL.mock(rflib_AccessLogController.RELATED_MOCK_ID_PREFIX + entryName).thenReturn(records);
    }

    @IsTest
    private static void testLogViewWithRelatedRecords() {
        rflib_GovMockApplicationEventLogger mockLogger = setupMockLogger();
        page('Account', true, null);
        rflib_AccessLogController.relatedOverride = new List<rflib_Access_Log_Related__mdt>{
            entry('Parent_Account', 'Parent', 'Account', 'parentid', null),
            entry('Contacts', 'Child', 'Contact', 'AccountId', null),
            entry('Open_Opportunities', 'Child', 'Opportunity', 'AccountId',
                '{"conditions":[{"id":1,"field":"IsClosed","operator":"equals","value":false},' +
                '{"id":2,"field":"OwnerId","operator":"equals","value":{"ref":"$Record.OwnerId"}}],' +
                '"logic":"1 AND 2","orderBy":[{"field":"CloseDate"}],"limit":10}'),
            entry('Wrong_Lookup', 'Child', 'Contact', 'ReportsToId', null),
            entry('Not_A_Lookup', 'Parent', 'Account', 'Name', null),
            entry('Missing_Field', 'Child', 'Contact', 'Nope__c', null),
            entry('Bad_Conditions', 'Child', 'Contact', 'AccountId', '{"conditions":[{"id":1,"field":"Nope__c","operator":"isNull"}]}')
        };

        Id contactId1 = rflib_SOQL.IdGenerator.get(Contact.SObjectType);
        Id contactId2 = rflib_SOQL.IdGenerator.get(Contact.SObjectType);
        Id opportunityId = rflib_SOQL.IdGenerator.get(Opportunity.SObjectType);
        mockMainRecord(new Account(Id = ACCOUNT_ID, ParentId = PARENT_ID, OwnerId = UserInfo.getUserId()));
        mockChildren('Contacts', new List<SObject>{ new Contact(Id = contactId1), new Contact(Id = contactId2) });
        mockChildren('Open_Opportunities', new List<SObject>{ new Opportunity(Id = opportunityId) });

        Test.startTest();
        rflib_AccessLogController.logView('Account_Page', ACCOUNT_ID);
        Test.stopTest();

        Assert.areEqual(1, mockLogger.capturedEvents.size());
        Assert.areEqual(rflib_AccessEventLogger.VIEW_EVENT_NAME, mockLogger.capturedEvents[0].eventName);
        Assert.areEqual(String.valueOf(ACCOUNT_ID), mockLogger.capturedEvents[0].relatedRecordId);

        Map<String, Object> payload = mockLogger.payload(0);
        Assert.areEqual('Account_Page', payload.get('config'));
        Assert.areEqual('Account', payload.get('object'));

        Map<String, Object> related = mockLogger.related(0);
        Assert.areEqual(new Set<String>{ 'Account.ParentId', 'Contact.AccountId', 'Opportunity.AccountId' }, related.keySet(), 'Invalid entries are skipped');
        Assert.areEqual(String.valueOf(PARENT_ID), ((List<Object>) related.get('Account.ParentId'))[0]);
        Assert.areEqual(2, ((List<Object>) related.get('Contact.AccountId')).size());
        Assert.areEqual(String.valueOf(opportunityId), ((List<Object>) related.get('Opportunity.AccountId'))[0]);
    }

    @IsTest
    private static void testLogViewWithEmptyParentAndCustomEventName() {
        rflib_GovMockApplicationEventLogger mockLogger = setupMockLogger();
        page('account', true, 'custom-account-view');
        rflib_AccessLogController.relatedOverride = new List<rflib_Access_Log_Related__mdt>{
            entry('Parent_Account', 'Parent', 'Account', 'ParentId', null)
        };
        mockMainRecord(new Account(Id = ACCOUNT_ID));

        rflib_AccessLogController.logView('Account_Page', ACCOUNT_ID);

        Assert.areEqual(1, mockLogger.capturedEvents.size());
        Assert.areEqual('custom-account-view', mockLogger.capturedEvents[0].eventName);
        Assert.areEqual(0, ((List<Object>) mockLogger.related(0).get('Account.ParentId')).size());
    }

    @IsTest
    private static void testLogViewReadsRelatedEntriesFromCustomMetadata() {
        rflib_GovMockApplicationEventLogger mockLogger = setupMockLogger();
        page('Account', true, null);
        mockMainRecord(new Account(Id = ACCOUNT_ID));

        rflib_AccessLogController.logView('Account_Page_That_Does_Not_Exist_In_Metadata', ACCOUNT_ID);

        Assert.areEqual(1, mockLogger.capturedEvents.size());
        Assert.isTrue(mockLogger.related(0).isEmpty());
    }

    @IsTest
    private static void testNothingIsLoggedForInactiveConfig() {
        rflib_GovMockApplicationEventLogger mockLogger = setupMockLogger();
        page('Account', false, null);
        mockMainRecord(new Account(Id = ACCOUNT_ID));

        rflib_AccessLogController.logView('Account_Page', ACCOUNT_ID);

        Assert.areEqual(0, mockLogger.capturedEvents.size());
    }

    @IsTest
    private static void testNothingIsLoggedForAnotherObject() {
        rflib_GovMockApplicationEventLogger mockLogger = setupMockLogger();
        page('Case', true, null);
        mockMainRecord(new Account(Id = ACCOUNT_ID));

        rflib_AccessLogController.logView('Account_Page', ACCOUNT_ID);

        Assert.areEqual(0, mockLogger.capturedEvents.size());
    }

    @IsTest
    private static void testNothingIsLoggedForMissingConfig() {
        rflib_GovMockApplicationEventLogger mockLogger = setupMockLogger();

        rflib_AccessLogController.logView('Config_That_Does_Not_Exist', ACCOUNT_ID);
        rflib_AccessLogController.logView(null, ACCOUNT_ID);

        Assert.areEqual(0, mockLogger.capturedEvents.size());
    }

    @IsTest
    private static void testNothingIsLoggedWhenTheRecordIsNotAccessible() {
        rflib_GovMockApplicationEventLogger mockLogger = setupMockLogger();
        page('Account', true, null);
        mockMainRecord(null);

        rflib_AccessLogController.logView('Account_Page', ACCOUNT_ID);

        Assert.areEqual(0, mockLogger.capturedEvents.size());
    }

    @IsTest
    private static void testErrorsNeverReachThePage() {
        page('Account', true, null);
        rflib_AccessEventLogger.appEventLogger = new rflib_GovMockApplicationEventLogger(new DmlException('Simulated failure'));
        mockMainRecord(new Account(Id = ACCOUNT_ID));

        Test.startTest();
        rflib_AccessLogController.logView('Account_Page', ACCOUNT_ID);
        rflib_AccessLogController.logView('Account_Page', null);
        Test.stopTest();

        Assert.isTrue(true, 'logView must swallow every error');
    }
}

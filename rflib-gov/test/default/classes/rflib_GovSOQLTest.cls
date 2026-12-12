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
 * @description Proves that rflib_GovSOQL behaves exactly like the plain rflib_SOQL builder, and that it only
 *              logs access when the Governance_SOQL_Audit_Enabled switch is on.
 */
@IsTest
@SuppressWarnings('PMD.ClassNamingConventions')
private class rflib_GovSOQLTest {

    private static rflib_GovMockBigObjectExecutor setupMockLogger() {
        rflib_GovMockBigObjectExecutor mockLogger = new rflib_GovMockBigObjectExecutor();
        rflib_AccessEventLogger.bigObjectExecutor = mockLogger;
        return mockLogger;
    }

    private static void setSwitch(Boolean enabled) {
        rflib_SOQLAuditor.switchLoaded = true;
        rflib_SOQLAuditor.switchSetting = new rflib_Global_Setting__mdt(
            DeveloperName = rflib_SOQLAuditor.SWITCH_SETTING_NAME,
            Value__c = String.valueOf(enabled)
        );
    }

    private static List<Account> insertAccounts() {
        List<Account> accounts = new List<Account>{
            new Account(Name = 'Gov Test 1', Industry = 'Technology'),
            new Account(Name = 'Gov Test 2', Industry = 'Banking'),
            new Account(Name = 'Gov Test 3', Industry = 'Technology')
        };
        insert accounts;
        return accounts;
    }

    private static rflib_SOQL.Queryable configure(rflib_SOQL.Queryable query) {
        return query
            .with(Account.Name, Account.Industry)
            .with('Owner', User.Name)
            .whereAre(
                rflib_SOQL.FilterGroup
                    .add(rflib_SOQL.Filter.with(Account.Name).startsWith('Gov'))
                    .add(rflib_SOQL.Filter.with(Account.Industry).isIn(new List<String>{ 'Technology', 'Banking' }))
                    .add(rflib_SOQL.Filter.with(Account.AnnualRevenue).isNull())
                    .conditionLogic('1 AND (2 OR 3)')
            )
            .orderBy(Account.Name)
            .sortDesc()
            .setLimit(50)
            .offset(0)
            .systemMode()
            .withoutSharing();
    }

    private static String describe(rflib_SOQL.Queryable query) {
        // toString() resets the shared bind variables, so read them right after building the query
        String soql = query.toString();
        return soql + ' | ' + JSON.serialize(query.binding());
    }

    @IsTest
    private static void testBuildsTheSameQueryAsThePlainBuilder() {
        String plain = describe(configure(rflib_SOQL.of(Account.SObjectType)));
        String governed = describe(configure(rflib_GovSOQL.of(Account.SObjectType)));
        String governedByName = describe(configure(rflib_GovSOQL.of('Account')));

        Assert.areEqual(plain, governed);
        Assert.areEqual(plain, governedByName);

        Assert.areEqual(
            rflib_SOQL.of(Account.SObjectType).count().with(Account.Industry).groupBy(Account.Industry).toString(),
            rflib_GovSOQL.of(Account.SObjectType).count().with(Account.Industry).groupBy(Account.Industry).toString()
        );
    }

    @IsTest
    private static void testPassesFormulaConditionsThrough() {
        String plain = rflib_SOQL.of(Account.SObjectType)
            .whereAre(rflib_SOQL.Formula('NumberOfEmployees * 2').greaterThan(10))
            .toString();
        String governed = rflib_GovSOQL.of(Account.SObjectType)
            .whereAre(rflib_SOQL.Formula('NumberOfEmployees * 2').greaterThan(10))
            .toString();

        Assert.areEqual(plain, governed);
        Assert.isTrue(governed.contains('FORMULA('), governed);
    }

    @IsTest
    private static void testReturnsTheSameResultsAsThePlainBuilder() {
        setupMockLogger();
        setSwitch(true);
        insertAccounts();

        Assert.areEqual(
            JSON.serialize(configure(rflib_SOQL.of(Account.SObjectType)).toList()),
            JSON.serialize(configure(rflib_GovSOQL.of(Account.SObjectType)).toList())
        );
        Assert.areEqual(
            rflib_SOQL.of(Account.SObjectType).toIds(),
            rflib_GovSOQL.of(Account.SObjectType).toIds()
        );
        Assert.areEqual(
            rflib_SOQL.of(Account.SObjectType).with(Account.Name).toMap().keySet(),
            rflib_GovSOQL.of(Account.SObjectType).with(Account.Name).toMap().keySet()
        );
        Assert.areEqual(
            rflib_SOQL.of(Account.SObjectType).toInteger(),
            rflib_GovSOQL.of(Account.SObjectType).toInteger()
        );
        Assert.areEqual(
            rflib_SOQL.of(Account.SObjectType).with(Account.Industry).toValuesOf(Account.Industry),
            rflib_GovSOQL.of(Account.SObjectType).with(Account.Industry).toValuesOf(Account.Industry)
        );
        Assert.areEqual(
            rflib_SOQL.of(Account.SObjectType).doExist(),
            rflib_GovSOQL.of(Account.SObjectType).doExist()
        );
    }

    @IsTest
    private static void testDoesNotLogWhenSwitchedOff() {
        rflib_GovMockBigObjectExecutor mockLogger = setupMockLogger();
        setSwitch(false);
        List<Account> accounts = insertAccounts();

        rflib_GovSOQL.of(Account.SObjectType).toList();
        rflib_GovSOQL.of(Account.SObjectType).byId(accounts[0].Id).toObject();
        rflib_GovSOQL.of(Account.SObjectType).toIds();
        rflib_GovSOQL.of(Account.SObjectType).toMap();

        Assert.areEqual(0, mockLogger.rows.size());
    }

    @IsTest
    private static void testLogsReturnedRecordsWhenSwitchedOn() {
        rflib_GovMockBigObjectExecutor mockLogger = setupMockLogger();
        setSwitch(true);
        List<Account> accounts = insertAccounts();

        Test.startTest();
        rflib_GovSOQL.of(Account.SObjectType).toList();
        rflib_GovSOQL.of(Account.SObjectType).byId(accounts[0].Id).toObject();
        rflib_GovSOQL.of(Account.SObjectType).byId(accounts[1].Id).toId();
        rflib_GovSOQL.of(Account.SObjectType).toIds();
        rflib_GovSOQL.of(Account.SObjectType).toMap();
        rflib_GovSOQL.of(Account.SObjectType).toIdMapBy(Account.Id);
        rflib_GovSOQL.of(Account.SObjectType).with(Account.Name).toMap(Account.Name);
        rflib_GovSOQL.of(Account.SObjectType).with(Account.Industry).toAggregatedMap(Account.Industry);
        rflib_GovSOQL.of(Account.SObjectType).with(Account.OwnerId).toAggregatedIdMapBy(Account.OwnerId);
        Test.stopTest();

        Assert.areEqual(9, mockLogger.rows.size());
        Assert.areEqual(3, ((List<Object>) mockLogger.related(0).get('Account')).size(), 'toList');
        Assert.areEqual(String.valueOf(accounts[0].Id), ((List<Object>) mockLogger.related(1).get('Account'))[0], 'toObject');
        Assert.areEqual(String.valueOf(accounts[1].Id), ((List<Object>) mockLogger.related(2).get('Account'))[0], 'toId');
        for (Integer i = 3; i < 9; i++) {
            Assert.areEqual(rflib_AccessEventLogger.QUERY_EVENT_NAME, mockLogger.rows[i].Event_Name__c);
            Assert.areEqual(3, ((List<Object>) mockLogger.related(i).get('Account')).size(), 'Result method #' + i);
        }
    }

    @IsTest
    private static void testDoesNotLogAggregatesOrEmptyResults() {
        rflib_GovMockBigObjectExecutor mockLogger = setupMockLogger();
        setSwitch(true);

        rflib_GovSOQL.of(Account.SObjectType).toList();
        rflib_GovSOQL.of(Account.SObjectType).toObject();
        rflib_GovSOQL.of(Account.SObjectType).toInteger();
        rflib_GovSOQL.of(Account.SObjectType).count().toAggregated();

        Assert.areEqual(0, mockLogger.rows.size());
    }

    @IsTest
    private static void testMockedQueriesAreLogged() {
        rflib_GovMockBigObjectExecutor mockLogger = setupMockLogger();
        setSwitch(true);
        rflib_SOQL.mock('govQuery').thenReturn(new List<SObject>{
            new Account(Id = rflib_SOQL.IdGenerator.get(Account.SObjectType), Name = 'Mock 1'),
            new Account(Id = rflib_SOQL.IdGenerator.get(Account.SObjectType), Name = 'Mock 2')
        });

        List<SObject> result = rflib_GovSOQL.of(Account.SObjectType).with(Account.Name).mockId('govQuery').toList();

        Assert.areEqual(2, result.size());
        Assert.areEqual(1, mockLogger.rows.size());
        Assert.areEqual(2, ((List<Object>) mockLogger.related(0).get('Account')).size());
    }
}

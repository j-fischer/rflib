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
private class rflib_AccessLogConditionsTest {

    private static final Id ACCOUNT_ID = Id.valueOf('001' + '1'.leftPad(12, '0'));
    private static final Id OWNER_ID = Id.valueOf('005' + '2'.leftPad(12, '0'));

    private static String build(rflib_AccessLogConditions conditions, SObject mainRecord) {
        rflib_SOQL.Queryable query = conditions.apply(rflib_SOQL.of(Contact.SObjectType).with('Id'), 'AccountId', mainRecord);
        return query.toString() + ' | ' + JSON.serialize(query.binding());
    }

    private static void assertInvalid(String conditionsJson, String expectedMessagePart) {
        try {
            new rflib_AccessLogConditions(Contact.SObjectType, Account.SObjectType, conditionsJson);
            Assert.fail('Expected a ConfigException for ' + conditionsJson);
        } catch (rflib_AccessLogConditions.ConfigException ex) {
            Assert.isTrue(
                ex.getMessage().contains(expectedMessagePart),
                'Expected "' + expectedMessagePart + '" in "' + ex.getMessage() + '" for ' + conditionsJson
            );
        }
    }

    @IsTest
    private static void testBlankConditionsOnlyFilterByLookup() {
        rflib_AccessLogConditions conditions = new rflib_AccessLogConditions(Contact.SObjectType, Account.SObjectType, '  ');

        String result = build(conditions, new Account(Id = ACCOUNT_ID));

        Assert.isTrue(conditions.getRecordFieldReferences().isEmpty());
        Assert.isTrue(result.contains('WHERE AccountId = :v1'), result);
        Assert.isTrue(result.contains('LIMIT ' + rflib_AccessLogConditions.MAX_ROWS), result);
        Assert.isTrue(result.contains(String.valueOf(ACCOUNT_ID)), result);
    }

    @IsTest
    private static void testFullConditions() {
        String conditionsJson = JSON.serialize(new Map<String, Object>{
            'conditions' => new List<Object>{
                new Map<String, Object>{ 'id' => 1, 'field' => 'LastName', 'operator' => 'in', 'value' => new List<Object>{ 'Smith', 'Jones' } },
                new Map<String, Object>{ 'id' => 2, 'field' => 'OwnerId', 'operator' => 'equals', 'value' => new Map<String, Object>{ 'ref' => '$User.Id' } },
                new Map<String, Object>{ 'id' => 3, 'field' => 'OwnerId', 'operator' => 'notEquals', 'value' => new Map<String, Object>{ 'ref' => '$Record.OwnerId' } },
                new Map<String, Object>{ 'id' => 4, 'field' => 'Email', 'operator' => 'isNotNull' }
            },
            'logic' => '(1 and 2) OR (3 AND 4)',
            'orderBy' => new List<Object>{
                new Map<String, Object>{ 'field' => 'createddate', 'direction' => 'desc' },
                new Map<String, Object>{ 'field' => 'LastName' }
            },
            'limit' => 6
        });
        rflib_AccessLogConditions conditions = new rflib_AccessLogConditions(Contact.SObjectType, Account.SObjectType, conditionsJson);

        String result = build(conditions, new Account(Id = ACCOUNT_ID, OwnerId = OWNER_ID));

        Assert.areEqual(new Set<String>{ 'OwnerId' }, conditions.getRecordFieldReferences());
        Assert.isTrue(result.contains('AccountId = :v1'), result);
        Assert.isTrue(result.contains('LastName IN :v2'), result);
        Assert.isTrue(result.contains('Email != :v'), result);
        Assert.isTrue(result.contains('ORDER BY CreatedDate DESC'), result);
        Assert.isTrue(result.contains('LIMIT 6'), result);
        Assert.isTrue(result.contains('Smith'), result);
        Assert.isTrue(result.contains(UserInfo.getUserId()), result);
        Assert.isTrue(result.contains(String.valueOf(OWNER_ID)), result);
    }

    @IsTest
    private static void testRecordIdReferenceIsNotARecordField() {
        rflib_AccessLogConditions conditions = new rflib_AccessLogConditions(
            Account.SObjectType,
            Account.SObjectType,
            '{"conditions":[{"id":1,"field":"Id","operator":"notEquals","value":{"ref":"$Record.Id"}}]}'
        );

        Assert.isTrue(conditions.getRecordFieldReferences().isEmpty());
    }

    @IsTest
    private static void testValuesAreConvertedToTheFieldType() {
        String conditionsJson = JSON.serialize(new Map<String, Object>{
            'conditions' => new List<Object>{
                new Map<String, Object>{ 'id' => 1, 'field' => 'Birthdate', 'operator' => 'greaterOrEqual', 'value' => '2020-01-31' },
                new Map<String, Object>{ 'id' => 2, 'field' => 'CreatedDate', 'operator' => 'lessThan', 'value' => '2026-01-01T00:00:00Z' },
                new Map<String, Object>{ 'id' => 3, 'field' => 'DoNotCall', 'operator' => 'equals', 'value' => true },
                new Map<String, Object>{ 'id' => 4, 'field' => 'ReportsToId', 'operator' => 'notIn', 'value' => new List<Object>{ '003000000000003' } },
                new Map<String, Object>{ 'id' => 5, 'field' => 'Title', 'operator' => 'contains', 'value' => 'Manager' },
                new Map<String, Object>{ 'id' => 6, 'field' => 'Phone', 'operator' => 'startsWith', 'value' => '+1' },
                new Map<String, Object>{ 'id' => 7, 'field' => 'Department', 'operator' => 'isNull' }
            }
        });
        rflib_AccessLogConditions conditions = new rflib_AccessLogConditions(Contact.SObjectType, Account.SObjectType, conditionsJson);

        String result = build(conditions, new Account(Id = ACCOUNT_ID));

        Assert.isTrue(result.contains('"v2":"2020-01-31"'), result);
        Assert.isTrue(result.contains('"v3":"2026-01-01T00:00:00.000Z"'), result);
        Assert.isTrue(result.contains('"v4":true'), result);
        Assert.isTrue(result.contains('Manager'), result);
        Assert.isTrue(result.contains('Department = :v'), result);
    }

    @IsTest
    private static void testNumberValuesAreConverted() {
        rflib_AccessLogConditions conditions = new rflib_AccessLogConditions(
            Account.SObjectType,
            Account.SObjectType,
            '{"conditions":[{"id":1,"field":"NumberOfEmployees","operator":"greaterThan","value":"10"},' +
            '{"id":2,"field":"AnnualRevenue","operator":"lessOrEqual","value":1000.5}]}'
        );

        rflib_SOQL.Queryable query = conditions.apply(rflib_SOQL.of(Account.SObjectType), 'ParentId', new Account(Id = ACCOUNT_ID));
        query.toString();
        Map<String, Object> binding = query.binding();

        Assert.areEqual(10, binding.get('v2'));
        Assert.areEqual(1000.5, binding.get('v3'));
    }

    @IsTest
    private static void testInvalidConditions() {
        assertInvalid('not json', 'not a valid JSON object');
        assertInvalid('{"conditions":"oops"}', 'unexpected shape');
        assertInvalid('{"conditions":[{"field":"LastName","operator":"equals","value":"x"}]}', 'whole number id');
        assertInvalid('{"conditions":[{"id":1,"field":"LastName","operator":"equals","value":"x"},{"id":1,"field":"LastName","operator":"equals","value":"y"}]}', 'more than once');
        assertInvalid('{"conditions":[{"id":2,"field":"LastName","operator":"equals","value":"x"}]}', 'condition 1 is missing');
        assertInvalid('{"conditions":[{"id":1,"field":"Nope__c","operator":"equals","value":"x"}]}', 'Field does not exist');
        assertInvalid('{"conditions":[{"id":1,"field":"Description","operator":"equals","value":"x"}]}', 'cannot be filtered');
        assertInvalid('{"conditions":[{"id":1,"field":"LastName","operator":"like","value":"x"}]}', 'unknown operator');
        assertInvalid('{"conditions":[{"id":1,"field":"Birthdate","operator":"contains","value":"x"}]}', 'does not suit field');
        assertInvalid('{"conditions":[{"id":1,"field":"DoNotCall","operator":"greaterThan","value":true}]}', 'does not suit field');
        assertInvalid('{"conditions":[{"id":1,"field":"LastName","operator":"equals"}]}', 'needs a value');
        assertInvalid('{"conditions":[{"id":1,"field":"LastName","operator":"in","value":"x"}]}', 'needs a list of values');
        assertInvalid('{"conditions":[{"id":1,"field":"LastName","operator":"equals","value":["x"]}]}', 'needs a single value');
        assertInvalid('{"conditions":[{"id":1,"field":"OwnerId","operator":"equals","value":{"ref":"$Org.Id"}}]}', 'unknown reference');
        assertInvalid('{"conditions":[{"id":1,"field":"OwnerId","operator":"equals","value":{"ref":"$Record.Nope__c"}}]}', 'Field does not exist');
        assertInvalid('{"conditions":[{"id":1,"field":"Birthdate","operator":"equals","value":"yesterday"}]}', 'does not suit field');
        assertInvalid('{"conditions":[{"id":1,"field":"LastName","operator":"equals","value":"x"}],"logic":"1 XOR 1"}', 'Logic may only contain');
        assertInvalid('{"conditions":[{"id":1,"field":"LastName","operator":"equals","value":"x"}],"logic":"1 OR 2"}', 'condition 2, which does not exist');
        assertInvalid('{"orderBy":[{"field":"Description"}]}', 'cannot be sorted');
        assertInvalid('{"orderBy":[{"field":"LastName","direction":"UP"}]}', 'ASC or DESC');
        assertInvalid('{"limit":0}', 'Limit must be');
        assertInvalid('{"limit":2001}', 'Limit must be');
        assertInvalid('{"limit":"5"}', 'Limit must be');
    }
}

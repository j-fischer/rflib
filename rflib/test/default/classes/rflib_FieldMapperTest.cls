/*
 * Copyright (c) 2025 Johannes Fischer <fischer.jh@gmail.com>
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
private class rflib_FieldMapperTest {
    
    private static final String SOURCE_OBJECT_TYPE = 'rflib_Log_Event__e';
    private static final String TARGET_OBJECT_TYPE = 'rflib_Application_Event__c';
    private static final String INVALID_TARGET_TYPE = 'InvalidObject';
    
    @IsTest
    static void testMapFields_Success() {
        // Arrange
        rflib_Log_Event__e sourceLogEvent = new rflib_Log_Event__e(
            Context__c = 'Test Context',
            Log_Level__c = 'ERROR',
            Log_Messages__c = 'Test Log Messages',
            Request_ID__c = 'TEST-REQ-001',
            Source_System_ID__c = 'TEST_SYSTEM'
        );
        
        // Setup mock field mapping rules
        List<rflib_Field_Mapping_Rule__mdt> mappingRules = new List<rflib_Field_Mapping_Rule__mdt>{
            createMappingRule(TARGET_OBJECT_TYPE, 'Event_Name__c', 'Context__c', true),
            createMappingRule(TARGET_OBJECT_TYPE, 'Additional_Details__c', 'Log_Messages__c', true),
            createMappingRule(TARGET_OBJECT_TYPE, 'Created_By_ID__c', 'Source_System_ID__c', true),
            createMappingRule(TARGET_OBJECT_TYPE, 'Related_Record_ID__c', 'Request_ID__c', true)
        };
        
        // Set up mock response for SOQL query
        rflib_SOQL.mock('FieldMappingRule.getRules').thenReturn(mappingRules);
        
        // Act
        Test.startTest();
        rflib_Application_Event__c mappedEvent = (rflib_Application_Event__c)rflib_FieldMapper.mapFields(sourceLogEvent, TARGET_OBJECT_TYPE);
        Test.stopTest();
        
        // Assert
        System.assertEquals('Test Context', mappedEvent.Event_Name__c);
        System.assertEquals('Test Log Messages', mappedEvent.Additional_Details__c);
        System.assertEquals('TEST_SYSTEM', mappedEvent.Created_By_ID__c);
        System.assertEquals('TEST-REQ-001', mappedEvent.Related_Record_ID__c);
    }
    
    @IsTest
    static void testMapFields_NullSourceObject() {
        // Arrange
        rflib_Log_Event__e sourceLogEvent = null;
        
        // Set up mock - even though it won't be used due to null check happening first
        List<rflib_Field_Mapping_Rule__mdt> mappingRules = new List<rflib_Field_Mapping_Rule__mdt>{
            createMappingRule(TARGET_OBJECT_TYPE, 'Event_Name__c', 'Context__c', true)
        };
        rflib_SOQL.mock('FieldMappingRule.getRules').thenReturn(mappingRules);
        
        // Act & Assert
        Test.startTest();
        try {
            rflib_FieldMapper.mapFields(sourceLogEvent, TARGET_OBJECT_TYPE);
            System.assert(false, 'Expected exception was not thrown');
        } catch (rflib_FieldMapper.FieldMappingException ex) {
            System.assertEquals('Source object cannot be null', ex.getMessage());
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testMapFields_InvalidTargetObject() {
        // Arrange
        rflib_Log_Event__e sourceLogEvent = new rflib_Log_Event__e(
            Context__c = 'Test Context',
            Log_Level__c = 'ERROR'
        );
        
        // Set up mock for mapping rules
        List<rflib_Field_Mapping_Rule__mdt> mappingRules = new List<rflib_Field_Mapping_Rule__mdt>{
            createMappingRule(INVALID_TARGET_TYPE, 'Some_Field__c', 'Context__c', true)
        };
        rflib_SOQL.mock('FieldMappingRule.getRules').thenReturn(mappingRules);
        
        // Act & Assert
        Test.startTest();
        try {
            rflib_FieldMapper.mapFields(sourceLogEvent, INVALID_TARGET_TYPE);
            System.assert(false, 'Expected exception was not thrown');
        } catch (rflib_FieldMapper.FieldMappingException ex) {
            System.assertEquals('Invalid target object type: ' + INVALID_TARGET_TYPE, ex.getMessage(),
                'Expected specific error message about invalid object type');
        }
        Test.stopTest();
    }

    @IsTest
    static void testMapFields_BlankTargetObject() {
        // Arrange
        rflib_Log_Event__e sourceLogEvent = new rflib_Log_Event__e(
            Context__c = 'Test Context',
            Log_Level__c = 'ERROR'
        );
        
        // Act & Assert
        Test.startTest();
        try {
            rflib_FieldMapper.mapFields(sourceLogEvent, '');
            System.assert(false, 'Expected exception was not thrown');
        } catch (rflib_FieldMapper.FieldMappingException ex) {
            System.assertEquals('Target object type cannot be null or empty', ex.getMessage());
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testMapFields_NoMappingRules() {
        // Arrange
        rflib_Log_Event__e sourceLogEvent = new rflib_Log_Event__e(
            Context__c = 'Test Context',
            Log_Level__c = 'ERROR'
        );
        
        // Set up mock with empty list of mapping rules
        List<rflib_Field_Mapping_Rule__mdt> mappingRules = new List<rflib_Field_Mapping_Rule__mdt>();
        rflib_SOQL.mock('FieldMappingRule.getRules').thenReturn(mappingRules);
        
        // Act
        Test.startTest();
        rflib_Application_Event__c mappedEvent = (rflib_Application_Event__c)rflib_FieldMapper.mapFields(sourceLogEvent, TARGET_OBJECT_TYPE);
        Test.stopTest();
        
        // Assert
        // Should return an empty target object
        System.assertNotEquals(null, mappedEvent);
        System.assertEquals(null, mappedEvent.Event_Name__c);
        System.assertEquals(null, mappedEvent.Additional_Details__c);
    }
    
    @IsTest
    static void testMapFields_SimpleFieldCopy_MissingField() {
        // Arrange
        rflib_Log_Event__e sourceLogEvent = new rflib_Log_Event__e(
            Context__c = 'Test Context',
            Log_Level__c = 'ERROR'
        );
        
        // Setup mock mapping rule with a non-existent field
        List<rflib_Field_Mapping_Rule__mdt> mappingRules = new List<rflib_Field_Mapping_Rule__mdt>{
            createMappingRule(TARGET_OBJECT_TYPE, 'Event_Name__c', 'NonExistentField', true)
        };
        rflib_SOQL.mock('FieldMappingRule.getRules').thenReturn(mappingRules);
        
        // Act
        Test.startTest();
        rflib_Application_Event__c mappedEvent = (rflib_Application_Event__c)rflib_FieldMapper.mapFields(sourceLogEvent, TARGET_OBJECT_TYPE);
        Test.stopTest();
        
        // Assert
        // Should not throw an exception but field should be null
        System.assertEquals(null, mappedEvent.Event_Name__c);
    }
    
    @IsTest
    static void testMapFields_TransformationFormula_Invalid() {
        // Arrange
        rflib_Log_Event__e sourceLogEvent = new rflib_Log_Event__e(
            Context__c = 'Test Context',
            Log_Level__c = 'ERROR'
        );
        
        // Setup mock mapping rule with an invalid formula
        List<rflib_Field_Mapping_Rule__mdt> mappingRules = new List<rflib_Field_Mapping_Rule__mdt>{
            createMappingRule(TARGET_OBJECT_TYPE, 'Event_Name__c', 'NonExistentField + 123', false)
        };
        rflib_SOQL.mock('FieldMappingRule.getRules').thenReturn(mappingRules);
        
        // Act & Assert
        Test.startTest();
        try {
            rflib_FieldMapper.mapFields(sourceLogEvent, TARGET_OBJECT_TYPE);
            System.assert(false, 'Expected exception was not thrown');
        } catch (Exception ex) {
            // Should throw a formula evaluation exception
            System.assert(ex.getMessage().contains('Error evaluating formula') || 
                          ex.getMessage().contains('Field does not exist'), 
                          'Expected formula error but got: ' + ex.getMessage());
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testMapFields_VariousFieldTypes() {
        // Arrange
        rflib_Log_Event__e sourceLogEvent = new rflib_Log_Event__e(
            Context__c = 'Test Context',
            Log_Level__c = 'ERROR',
            Log_Messages__c = 'Detailed Log Information',
            Request_ID__c = 'TEST-REQ-001',
            Source_System_ID__c = 'TEST_SYSTEM'
        );
        
        // Setup mock mapping rules for different field types
        List<rflib_Field_Mapping_Rule__mdt> mappingRules = new List<rflib_Field_Mapping_Rule__mdt>{
            createMappingRule(TARGET_OBJECT_TYPE, 'Event_Name__c', 'Context__c', false), // String with formula
            createMappingRule(TARGET_OBJECT_TYPE, 'Additional_Details__c', 'Log_Messages__c', true), // Text Area - must use simple field copy
            createMappingRule(TARGET_OBJECT_TYPE, 'Occurred_On__c', 'NOW()', false), // DateTime with formula
            createMappingRule(TARGET_OBJECT_TYPE, 'Related_Record_ID__c', 'IF(Log_Level__c = "ERROR", Request_ID__c, "NO-ID")', false) // Conditional formula
        };
        rflib_SOQL.mock('FieldMappingRule.getRules').thenReturn(mappingRules);
        
        // Act
        Test.startTest();
        rflib_Application_Event__c mappedEvent = (rflib_Application_Event__c)rflib_FieldMapper.mapFields(sourceLogEvent, TARGET_OBJECT_TYPE);
        Test.stopTest();
        
        // Assert
        System.assertEquals('Test Context', mappedEvent.Event_Name__c);
        System.assertEquals('Detailed Log Information', mappedEvent.Additional_Details__c);
        System.assertNotEquals(null, mappedEvent.Occurred_On__c); // NOW() will be the current time
        System.assertEquals('TEST-REQ-001', mappedEvent.Related_Record_ID__c);
    }
    
    @IsTest
    static void testMapFields_FormulaReturnTypes() {
        // Arrange
        rflib_Log_Event__e sourceLogEvent = new rflib_Log_Event__e(
            Context__c = 'Test Context',
            Log_Level__c = 'ERROR'
        );

        // Mocks for one mock ID form a stack that the queries use in order, so all rules are mocked up front
        mockRule('Account', 'NumberOfEmployees', '42');
        mockRule('Opportunity', 'TotalOpportunityQuantity', '1.5');
        mockRule('Opportunity', 'IsPrivate', 'Log_Level__c = "ERROR"');
        mockRule('Opportunity', 'CloseDate', 'DATE(2026, 1, 15)');
        mockRule('BusinessHours', 'MondayStartTime', 'TIMEVALUE("10:30:00.000")');

        // Act
        Test.startTest();
        Account account = (Account) rflib_FieldMapper.mapFields(sourceLogEvent, 'Account');
        Opportunity opportunity = (Opportunity) rflib_FieldMapper.mapFields(sourceLogEvent, 'Opportunity');
        Opportunity privateOpportunity = (Opportunity) rflib_FieldMapper.mapFields(sourceLogEvent, 'Opportunity');
        Opportunity datedOpportunity = (Opportunity) rflib_FieldMapper.mapFields(sourceLogEvent, 'Opportunity');
        BusinessHours businessHours = (BusinessHours) rflib_FieldMapper.mapFields(sourceLogEvent, 'BusinessHours');
        Test.stopTest();

        // Assert
        Assert.areEqual(42, account.NumberOfEmployees, 'Integer formula should be mapped');
        Assert.areEqual(1.5, opportunity.TotalOpportunityQuantity, 'Decimal formula should be mapped');
        Assert.isTrue(privateOpportunity.IsPrivate, 'Boolean formula should be mapped');
        Assert.areEqual(Date.newInstance(2026, 1, 15), datedOpportunity.CloseDate, 'Date formula should be mapped');
        Assert.areEqual(Time.newInstance(10, 30, 0, 0), businessHours.MondayStartTime, 'Time formula should be mapped');
    }

    @IsTest
    static void testMapFields_UnsupportedTargetFieldType() {
        rflib_Log_Event__e sourceLogEvent = new rflib_Log_Event__e(Context__c = 'Test Context');

        Test.startTest();
        try {
            mapWithFormula(sourceLogEvent, 'Opportunity', 'Amount', '100');
            Assert.fail('Expected exception was not thrown');
        } catch (rflib_FieldMapper.FieldMappingException ex) {
            Assert.isTrue(ex.getMessage().contains('Unsupported field type for formula evaluation: CURRENCY'),
                'Expected unsupported field type error but got: ' + ex.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testMapFields_FormulaTargetFieldNotFound() {
        rflib_Log_Event__e sourceLogEvent = new rflib_Log_Event__e(Context__c = 'Test Context');

        Test.startTest();
        try {
            mapWithFormula(sourceLogEvent, TARGET_OBJECT_TYPE, 'Does_Not_Exist__c', 'Context__c');
            Assert.fail('Expected exception was not thrown');
        } catch (rflib_FieldMapper.FieldMappingException ex) {
            Assert.areEqual('Target field Does_Not_Exist__c not found on target object', ex.getMessage(),
                'Expected missing target field error');
        }
        Test.stopTest();
    }

    @IsTest
    static void testMapFields_SimpleFieldCopy_IncompatibleTargetField() {
        rflib_Log_Event__e sourceLogEvent = new rflib_Log_Event__e(Context__c = 'Test Context');

        rflib_SOQL.mock('FieldMappingRule.getRules').thenReturn(new List<rflib_Field_Mapping_Rule__mdt>{
            createMappingRule(TARGET_OBJECT_TYPE, 'Occurred_On__c', 'Context__c', true)
        });

        Test.startTest();
        try {
            rflib_FieldMapper.mapFields(sourceLogEvent, TARGET_OBJECT_TYPE);
            Assert.fail('Expected exception was not thrown');
        } catch (rflib_FieldMapper.FieldMappingException ex) {
            Assert.isTrue(ex.getMessage().startsWith('Error during field mapping: '),
                'Expected a wrapped mapping error but got: ' + ex.getMessage());
        }
        Test.stopTest();
    }

    private static SObject mapWithFormula(SObject sourceObject, String targetObject, String targetField, String formula) {
        mockRule(targetObject, targetField, formula);
        return rflib_FieldMapper.mapFields(sourceObject, targetObject);
    }

    private static void mockRule(String targetObject, String targetField, String formula) {
        rflib_SOQL.mock('FieldMappingRule.getRules').thenReturn(new List<rflib_Field_Mapping_Rule__mdt>{
            createMappingRule(targetObject, targetField, formula, false)
        });
    }

    // Helper method to create a mapping rule
    private static rflib_Field_Mapping_Rule__mdt createMappingRule(
        String targetObject, 
        String targetField, 
        String transformationFormula, 
        Boolean isSimpleFieldCopy
    ) {
        return new rflib_Field_Mapping_Rule__mdt(
            Target_Object__c = targetObject,
            Target_Field__c = targetField,
            Transformation_Formula__c = transformationFormula,
            Simple_Field_Copy__c = isSimpleFieldCopy
        );
    }
}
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
 * @description Parses and validates the `Conditions__c` JSON of an `rflib_Access_Log_Related__mdt` Child entry
 *              and applies it to a query built with `rflib_SOQL`. Conditions follow the list view pattern:
 *              numbered conditions plus an optional logic string. Values are always bound, never concatenated.
 *
 *              {
 *                "conditions": [
 *                  { "id": 1, "field": "Status", "operator": "in", "value": ["Open", "Escalated"] },
 *                  { "id": 2, "field": "OwnerId", "operator": "equals", "value": { "ref": "$User.Id" } }
 *                ],
 *                "logic": "1 AND 2",
 *                "orderBy": [{ "field": "CreatedDate", "direction": "DESC" }],
 *                "limit": 6
 *              }
 *
 *              References: `$Record.Id`, `$Record.<Field>` (a field on the main record) and `$User.Id`.
 */
@SuppressWarnings('PMD.ClassNamingConventions,PMD.CyclomaticComplexity,PMD.CognitiveComplexity')
public inherited sharing class rflib_AccessLogConditions {

    public class ConfigException extends Exception {}

    public static final Integer MAX_ROWS = 2000;

    private static final Set<String> OPERATORS = new Set<String>{
        'equals', 'notequals', 'lessthan', 'greaterthan', 'lessorequal', 'greaterorequal',
        'in', 'notin', 'contains', 'startswith', 'isnull', 'isnotnull'
    };
    private static final Set<String> NO_VALUE_OPERATORS = new Set<String>{ 'isnull', 'isnotnull' };
    private static final Set<String> LIST_OPERATORS = new Set<String>{ 'in', 'notin' };
    private static final Set<String> TEXT_OPERATORS = new Set<String>{ 'contains', 'startswith' };
    private static final Set<String> RANGE_OPERATORS = new Set<String>{ 'lessthan', 'greaterthan', 'lessorequal', 'greaterorequal' };

    private static final Set<Schema.DisplayType> TEXT_TYPES = new Set<Schema.DisplayType>{
        Schema.DisplayType.STRING, Schema.DisplayType.EMAIL, Schema.DisplayType.PHONE,
        Schema.DisplayType.URL, Schema.DisplayType.PICKLIST, Schema.DisplayType.COMBOBOX
    };
    private static final Set<Schema.DisplayType> NON_RANGE_TYPES = new Set<Schema.DisplayType>{
        Schema.DisplayType.BOOLEAN, Schema.DisplayType.REFERENCE, Schema.DisplayType.ID,
        Schema.DisplayType.MULTIPICKLIST
    };

    private static final String RECORD_PREFIX = '$Record.';
    private static final String USER_ID_REF = '$User.Id';

    private final Map<String, SObjectField> childFields;
    private final Map<String, SObjectField> mainFields;

    private final List<Condition> conditions = new List<Condition>();
    private final List<SortSpec> orderBys = new List<SortSpec>();
    private String logic;
    private Integer rowLimit = MAX_ROWS;

    /**
     * @description Parse and validate the conditions. Throws a `ConfigException` that names the problem
     *              when the JSON or any part of it is invalid.
     * @param  childType      The related object that is queried.
     * @param  mainType       The object of the record page.
     * @param  conditionsJson The `Conditions__c` value; blank means no conditions.
     */
    public rflib_AccessLogConditions(SObjectType childType, SObjectType mainType, String conditionsJson) {
        this.childFields = childType.getDescribe().fields.getMap();
        this.mainFields = mainType.getDescribe().fields.getMap();

        if (String.isBlank(conditionsJson)) {
            return;
        }

        Map<String, Object> spec;
        try {
            spec = (Map<String, Object>) JSON.deserializeUntyped(conditionsJson);
        } catch (Exception ex) {
            throw new ConfigException('Conditions are not a valid JSON object: ' + ex.getMessage());
        }

        try {
            parseConditions((List<Object>) spec.get('conditions'));
            parseLogic((String) spec.get('logic'));
            parseOrderBy((List<Object>) spec.get('orderBy'));
            parseLimit(spec.get('limit'));
        } catch (ConfigException ex) {
            throw ex;
        } catch (Exception ex) {
            throw new ConfigException('Conditions have an unexpected shape: ' + ex.getMessage());
        }
    }

    /**
     * @description The fields of the main record that `$Record.<Field>` references need, `Id` excluded.
     */
    public Set<String> getRecordFieldReferences() {
        Set<String> result = new Set<String>();
        for (Condition c : conditions) {
            if (c.recordField != null && c.recordField != 'Id') {
                result.add(c.recordField);
            }
        }
        return result;
    }

    /**
     * @description Add the lookup filter, the configured conditions, sort order and row limit to the query.
     * @param  query       A query on the related object.
     * @param  lookupField The field on the related object that points to the main record.
     * @param  mainRecord  The main record, with any fields that `getRecordFieldReferences()` returned.
     * @return             The same query.
     */
    public rflib_SOQL.Queryable apply(rflib_SOQL.Queryable query, String lookupField, SObject mainRecord) {
        rflib_SOQL.FilterGroup outerGroup = rflib_SOQL.FilterGroup.add(rflib_SOQL.Filter.with(lookupField).equal(mainRecord.Id));

        if (!conditions.isEmpty()) {
            rflib_SOQL.FilterGroup innerGroup = rflib_SOQL.FilterGroup;
            for (Condition c : conditions) {
                innerGroup.add(c.toFilter(mainRecord));
            }
            if (String.isNotBlank(logic)) {
                innerGroup.conditionLogic(logic);
            }
            outerGroup.add(innerGroup);
        }

        query.whereAre(outerGroup);
        for (SortSpec o : orderBys) {
            query.orderBy(o.field, o.direction);
        }
        return query.setLimit(rowLimit);
    }

    private void parseConditions(List<Object> rawConditions) {
        if (rawConditions == null) {
            return;
        }

        Map<Integer, Condition> byId = new Map<Integer, Condition>();
        for (Object raw : rawConditions) {
            Condition c = new Condition((Map<String, Object>) raw, childFields, mainFields);
            if (byId.containsKey(c.conditionNumber)) {
                throw new ConfigException('Condition ' + c.conditionNumber + ' is defined more than once');
            }
            byId.put(c.conditionNumber, c);
        }

        // Numbered like list view filters: 1 to n, so that the logic string refers to positions.
        for (Integer i = 1; i <= byId.size(); i++) {
            if (!byId.containsKey(i)) {
                throw new ConfigException('Conditions must be numbered 1 to ' + byId.size() + '; condition ' + i + ' is missing');
            }
            conditions.add(byId.get(i));
        }
    }

    private void parseLogic(String rawLogic) {
        if (String.isBlank(rawLogic)) {
            return;
        }

        String remainder = rawLogic.toUpperCase().replaceAll('\\b(AND|OR|NOT)\\b', ' ').replaceAll('[\\s()]', '');
        if (!remainder.isNumeric()) {
            throw new ConfigException('Logic may only contain condition numbers, AND, OR, NOT and parentheses: ' + rawLogic);
        }

        Matcher numbers = Pattern.compile('\\d+').matcher(rawLogic);
        while (numbers.find()) {
            Integer num = Integer.valueOf(numbers.group());
            if (num < 1 || num > conditions.size()) {
                throw new ConfigException('Logic refers to condition ' + num + ', which does not exist');
            }
        }
        logic = rawLogic.toUpperCase();
    }

    private void parseOrderBy(List<Object> rawOrderBy) {
        if (rawOrderBy == null) {
            return;
        }

        for (Object raw : rawOrderBy) {
            Map<String, Object> entry = (Map<String, Object>) raw;
            DescribeFieldResult field = describe(childFields, (String) entry.get('field'));
            if (!field.isSortable()) {
                throw new ConfigException('Field ' + field.getName() + ' cannot be sorted');
            }

            String direction = String.isBlank((String) entry.get('direction')) ? 'ASC' : ((String) entry.get('direction')).toUpperCase();
            if (direction != 'ASC' && direction != 'DESC') {
                throw new ConfigException('Sort direction must be ASC or DESC: ' + direction);
            }
            orderBys.add(new SortSpec(field.getName(), direction));
        }
    }

    private void parseLimit(Object rawLimit) {
        if (rawLimit == null) {
            return;
        }
        if (!(rawLimit instanceof Integer) || (Integer) rawLimit < 1 || (Integer) rawLimit > MAX_ROWS) {
            throw new ConfigException('Limit must be a whole number from 1 to ' + MAX_ROWS + ': ' + rawLimit);
        }
        rowLimit = (Integer) rawLimit;
    }

    private static DescribeFieldResult describe(Map<String, SObjectField> fields, String fieldName) {
        SObjectField field = String.isBlank(fieldName) ? null : fields.get(fieldName.toLowerCase());
        if (field == null) {
            throw new ConfigException('Field does not exist: ' + fieldName);
        }
        return field.getDescribe();
    }

    private class SortSpec {
        public final String field;
        public final String direction;

        public SortSpec(String field, String direction) {
            this.field = field;
            this.direction = direction;
        }
    }

    private class Condition {
        public final Integer conditionNumber;
        public String recordField { get; private set; }
        private final DescribeFieldResult field;
        private final String operator;
        private Object value;
        private Boolean isUserRef = false;

        public Condition(Map<String, Object> raw, Map<String, SObjectField> childFields, Map<String, SObjectField> mainFields) {
            if (!(raw.get('id') instanceof Integer)) {
                throw new ConfigException('Each condition needs a whole number id: ' + JSON.serialize(raw));
            }
            this.conditionNumber = (Integer) raw.get('id');

            this.field = describe(childFields, (String) raw.get('field'));
            if (!field.isFilterable()) {
                throw new ConfigException('Field ' + field.getName() + ' cannot be filtered');
            }

            this.operator = String.isBlank((String) raw.get('operator')) ? '' : ((String) raw.get('operator')).toLowerCase();
            if (!OPERATORS.contains(operator)) {
                throw new ConfigException('Condition ' + conditionNumber + ' has an unknown operator: ' + raw.get('operator'));
            }
            if (TEXT_OPERATORS.contains(operator) && !TEXT_TYPES.contains(field.getType())) {
                throw new ConfigException('Operator ' + raw.get('operator') + ' does not suit field ' + field.getName());
            }
            if (RANGE_OPERATORS.contains(operator) && NON_RANGE_TYPES.contains(field.getType())) {
                throw new ConfigException('Operator ' + raw.get('operator') + ' does not suit field ' + field.getName());
            }

            Object rawValue = raw.get('value');
            if (NO_VALUE_OPERATORS.contains(operator)) {
                return;
            }
            if (rawValue == null) {
                throw new ConfigException('Condition ' + conditionNumber + ' needs a value');
            }

            if (LIST_OPERATORS.contains(operator)) {
                if (!(rawValue instanceof List<Object>)) {
                    throw new ConfigException('Condition ' + conditionNumber + ' needs a list of values');
                }
                // Typed after the field, because a List<Object> cannot be bound to non-text columns.
                Schema.SoapType soapType = field.getSoapType();
                List<Object> values = (List<Object>) Type.forName('List<' + soapType + '>').newInstance();
                for (Object v : (List<Object>) rawValue) {
                    Object coerced = coerce(v);
                    values.add(soapType == Schema.SoapType.DOUBLE && coerced != null ? ((Decimal) coerced).doubleValue() : coerced);
                }
                this.value = values;
                return;
            }

            if (rawValue instanceof Map<String, Object>) {
                String ref = (String) ((Map<String, Object>) rawValue).get('ref');
                if (ref == USER_ID_REF) {
                    this.isUserRef = true;
                } else if (ref != null && ref.startsWith(RECORD_PREFIX)) {
                    this.recordField = describe(mainFields, ref.removeStart(RECORD_PREFIX)).getName();
                } else {
                    throw new ConfigException('Condition ' + conditionNumber + ' has an unknown reference: ' + ref);
                }
                return;
            }

            if (rawValue instanceof List<Object>) {
                throw new ConfigException('Condition ' + conditionNumber + ' needs a single value');
            }
            this.value = coerce(rawValue);
        }

        public rflib_SOQL.Filter toFilter(SObject mainRecord) {
            rflib_SOQL.Filter filter = rflib_SOQL.Filter.with(field.getName());
            Object resolved = value;
            if (isUserRef) {
                resolved = UserInfo.getUserId();
            } else if (recordField != null) {
                resolved = mainRecord.get(recordField);
            }

            switch on operator {
                when 'equals' { return filter.equal(resolved); }
                when 'notequals' { return filter.notEqual(resolved); }
                when 'lessthan' { return filter.lessThan(resolved); }
                when 'greaterthan' { return filter.greaterThan(resolved); }
                when 'lessorequal' { return filter.lessOrEqual(resolved); }
                when 'greaterorequal' { return filter.greaterOrEqual(resolved); }
                when 'in' { return filter.isIn((List<Object>) resolved); }
                when 'notin' { return filter.notIn((List<Object>) resolved); }
                when 'contains' { return filter.contains(String.valueOf(resolved)); }
                when 'startswith' { return filter.startsWith(String.valueOf(resolved)); }
                when 'isnull' { return filter.isNull(); }
                when else { return filter.isNotNull(); }
            }
        }

        private Object coerce(Object raw) {
            if (raw == null) {
                return null;
            }

            String text = String.valueOf(raw);
            Schema.DisplayType fieldType = field.getType();
            try {
                if (fieldType == Schema.DisplayType.DATE) {
                    return Date.valueOf(text);
                }
                if (fieldType == Schema.DisplayType.DATETIME) {
                    return (Datetime) JSON.deserialize('"' + text + '"', Datetime.class);
                }
                if (fieldType == Schema.DisplayType.INTEGER) {
                    return Integer.valueOf(text);
                }
                if (fieldType == Schema.DisplayType.DOUBLE || fieldType == Schema.DisplayType.CURRENCY || fieldType == Schema.DisplayType.PERCENT) {
                    return Decimal.valueOf(text);
                }
                if (fieldType == Schema.DisplayType.BOOLEAN) {
                    return Boolean.valueOf(text);
                }
                if (fieldType == Schema.DisplayType.ID || fieldType == Schema.DisplayType.REFERENCE) {
                    return Id.valueOf(text);
                }
                return text;
            } catch (Exception ex) {
                throw new ConfigException('Value ' + text + ' does not suit field ' + field.getName());
            }
        }
    }
}

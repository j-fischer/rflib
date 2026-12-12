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
 * @description Drop-in replacement for `rflib_SOQL` that logs the records a query returns as accessed when the
 *              `Governance_SOQL_Audit_Enabled` RFLIB Global Setting is `true`. Replace `rflib_SOQL.of(...)`
 *              with `rflib_GovSOQL.of(...)`; filters, subqueries and the other builder types stay `rflib_SOQL`'s.
 *
 *              GENERATED from the Queryable interface of rflib_SOQL (SOQL Lib v6.14.0) by
 *              scripts/gov/generate-gov-soql.js. Do not edit by hand; regenerate after upgrading the library.
 */
@SuppressWarnings('PMD.ClassNamingConventions,PMD.ExcessivePublicCount,PMD.ExcessiveClassLength,PMD.ApexDoc,PMD.ExcessiveParameterList,PMD.NcssTypeCount')
public inherited sharing class rflib_GovSOQL implements rflib_SOQL.Queryable {

    private final rflib_SOQL.Queryable inner;
    private final String objectName;

    public static rflib_SOQL.Queryable of(SObjectType ofObject) {
        return new rflib_GovSOQL(rflib_SOQL.of(ofObject), String.valueOf(ofObject));
    }

    public static rflib_SOQL.Queryable of(String ofObject) {
        return new rflib_GovSOQL(rflib_SOQL.of(ofObject), ofObject);
    }

    private rflib_GovSOQL(rflib_SOQL.Queryable inner, String objectName) {
        this.inner = inner;
        this.objectName = objectName;
    }

    private static List<SObject> flatten(List<List<SObject>> groups) {
        if (groups == null) {
            return null;
        }
        List<SObject> records = new List<SObject>();
        for (List<SObject> recordGroup : groups) {
            records.addAll(recordGroup);
        }
        return records;
    }

    public rflib_SOQL.Queryable with(SObjectField field) {
        inner.with(field);
        return this;
    }

    public rflib_SOQL.Queryable with(SObjectField field1, SObjectField field2) {
        inner.with(field1, field2);
        return this;
    }

    public rflib_SOQL.Queryable with(SObjectField field1, SObjectField field2, SObjectField field3) {
        inner.with(field1, field2, field3);
        return this;
    }

    public rflib_SOQL.Queryable with(SObjectField field1, SObjectField field2, SObjectField field3, SObjectField field4) {
        inner.with(field1, field2, field3, field4);
        return this;
    }

    public rflib_SOQL.Queryable with(SObjectField field1, SObjectField field2, SObjectField field3, SObjectField field4, SObjectField field5) {
        inner.with(field1, field2, field3, field4, field5);
        return this;
    }

    public rflib_SOQL.Queryable with(List<SObjectField> fields) {
        inner.with(fields);
        return this;
    }

    public rflib_SOQL.Queryable with(Iterable<String> fields) {
        inner.with(fields);
        return this;
    }

    public rflib_SOQL.Queryable with(String fields) {
        inner.with(fields);
        return this;
    }

    public rflib_SOQL.Queryable with(SObjectField field, String alias) {
        inner.with(field, alias);
        return this;
    }

    public rflib_SOQL.Queryable with(String relationshipName, SObjectField field) {
        inner.with(relationshipName, field);
        return this;
    }

    public rflib_SOQL.Queryable with(String relationshipName, SObjectField field1, SObjectField field2) {
        inner.with(relationshipName, field1, field2);
        return this;
    }

    public rflib_SOQL.Queryable with(String relationshipName, SObjectField field1, SObjectField field2, SObjectField field3) {
        inner.with(relationshipName, field1, field2, field3);
        return this;
    }

    public rflib_SOQL.Queryable with(String relationshipName, SObjectField field1, SObjectField field2, SObjectField field3, SObjectField field4) {
        inner.with(relationshipName, field1, field2, field3, field4);
        return this;
    }

    public rflib_SOQL.Queryable with(String relationshipName, SObjectField field1, SObjectField field2, SObjectField field3, SObjectField field4, SObjectField field5) {
        inner.with(relationshipName, field1, field2, field3, field4, field5);
        return this;
    }

    public rflib_SOQL.Queryable with(String relationshipName, Iterable<SObjectField> fields) {
        inner.with(relationshipName, fields);
        return this;
    }

    public rflib_SOQL.Queryable with(rflib_SOQL.SubQuery subQuery) {
        inner.with(subQuery);
        return this;
    }

    public rflib_SOQL.Queryable with(rflib_SOQL.TypeOf typeOf) {
        inner.with(typeOf);
        return this;
    }

    public rflib_SOQL.Queryable withFieldSet(String fieldSetName) {
        inner.withFieldSet(fieldSetName);
        return this;
    }

    public rflib_SOQL.Queryable count() {
        inner.count();
        return this;
    }

    public rflib_SOQL.Queryable count(SObjectField field) {
        inner.count(field);
        return this;
    }

    public rflib_SOQL.Queryable count(SObjectField field, String alias) {
        inner.count(field, alias);
        return this;
    }

    public rflib_SOQL.Queryable count(String relationshipName, SObjectField field) {
        inner.count(relationshipName, field);
        return this;
    }

    public rflib_SOQL.Queryable count(String relationshipName, SObjectField field, String alias) {
        inner.count(relationshipName, field, alias);
        return this;
    }

    public rflib_SOQL.Queryable avg(SObjectField field) {
        inner.avg(field);
        return this;
    }

    public rflib_SOQL.Queryable avg(SObjectField field, String alias) {
        inner.avg(field, alias);
        return this;
    }

    public rflib_SOQL.Queryable avg(String relationshipName, SObjectField field) {
        inner.avg(relationshipName, field);
        return this;
    }

    public rflib_SOQL.Queryable avg(String relationshipName, SObjectField field, String alias) {
        inner.avg(relationshipName, field, alias);
        return this;
    }

    public rflib_SOQL.Queryable countDistinct(SObjectField field) {
        inner.countDistinct(field);
        return this;
    }

    public rflib_SOQL.Queryable countDistinct(SObjectField field, String alias) {
        inner.countDistinct(field, alias);
        return this;
    }

    public rflib_SOQL.Queryable countDistinct(String relationshipName, SObjectField field) {
        inner.countDistinct(relationshipName, field);
        return this;
    }

    public rflib_SOQL.Queryable countDistinct(String relationshipName, SObjectField field, String alias) {
        inner.countDistinct(relationshipName, field, alias);
        return this;
    }

    public rflib_SOQL.Queryable min(SObjectField field) {
        inner.min(field);
        return this;
    }

    public rflib_SOQL.Queryable min(SObjectField field, String alias) {
        inner.min(field, alias);
        return this;
    }

    public rflib_SOQL.Queryable min(String relationshipName, SObjectField field) {
        inner.min(relationshipName, field);
        return this;
    }

    public rflib_SOQL.Queryable min(String relationshipName, SObjectField field, String alias) {
        inner.min(relationshipName, field, alias);
        return this;
    }

    public rflib_SOQL.Queryable max(SObjectField field) {
        inner.max(field);
        return this;
    }

    public rflib_SOQL.Queryable max(SObjectField field, String alias) {
        inner.max(field, alias);
        return this;
    }

    public rflib_SOQL.Queryable max(String relationshipName, SObjectField field) {
        inner.max(relationshipName, field);
        return this;
    }

    public rflib_SOQL.Queryable max(String relationshipName, SObjectField field, String alias) {
        inner.max(relationshipName, field, alias);
        return this;
    }

    public rflib_SOQL.Queryable sum(SObjectField field) {
        inner.sum(field);
        return this;
    }

    public rflib_SOQL.Queryable sum(SObjectField field, String alias) {
        inner.sum(field, alias);
        return this;
    }

    public rflib_SOQL.Queryable sum(String relationshipName, SObjectField field) {
        inner.sum(relationshipName, field);
        return this;
    }

    public rflib_SOQL.Queryable sum(String relationshipName, SObjectField field, String alias) {
        inner.sum(relationshipName, field, alias);
        return this;
    }

    public rflib_SOQL.Queryable grouping(SObjectField field, String alias) {
        inner.grouping(field, alias);
        return this;
    }

    public rflib_SOQL.Queryable toLabel(SObjectField field) {
        inner.toLabel(field);
        return this;
    }

    public rflib_SOQL.Queryable toLabel(SObjectField field, String alias) {
        inner.toLabel(field, alias);
        return this;
    }

    public rflib_SOQL.Queryable toLabel(String field) {
        inner.toLabel(field);
        return this;
    }

    public rflib_SOQL.Queryable toLabel(String field, String alias) {
        inner.toLabel(field, alias);
        return this;
    }

    public rflib_SOQL.Queryable toLabel(Iterable<String> fields) {
        inner.toLabel(fields);
        return this;
    }

    public rflib_SOQL.Queryable format(SObjectField field) {
        inner.format(field);
        return this;
    }

    public rflib_SOQL.Queryable format(SObjectField field, String alias) {
        inner.format(field, alias);
        return this;
    }

    public rflib_SOQL.Queryable delegatedScope() {
        inner.delegatedScope();
        return this;
    }

    public rflib_SOQL.Queryable mineScope() {
        inner.mineScope();
        return this;
    }

    public rflib_SOQL.Queryable mineAndMyGroupsScope() {
        inner.mineAndMyGroupsScope();
        return this;
    }

    public rflib_SOQL.Queryable myTerritoryScope() {
        inner.myTerritoryScope();
        return this;
    }

    public rflib_SOQL.Queryable myTeamTerritoryScope() {
        inner.myTeamTerritoryScope();
        return this;
    }

    public rflib_SOQL.Queryable teamScope() {
        inner.teamScope();
        return this;
    }

    public rflib_SOQL.Queryable whereAre(rflib_SOQL.FilterGroup filterGroup) {
        inner.whereAre(filterGroup);
        return this;
    }

    public rflib_SOQL.Queryable whereAre(rflib_SOQL.Filter filter) {
        inner.whereAre(filter);
        return this;
    }

    public rflib_SOQL.Queryable whereAre(rflib_SOQL.Formula formula) {
        inner.whereAre(formula);
        return this;
    }

    public rflib_SOQL.Queryable whereAre(String conditions) {
        inner.whereAre(conditions);
        return this;
    }

    public rflib_SOQL.Queryable conditionLogic(String order) {
        inner.conditionLogic(order);
        return this;
    }

    public rflib_SOQL.Queryable anyConditionMatching() {
        inner.anyConditionMatching();
        return this;
    }

    public rflib_SOQL.Queryable byId(SObject record) {
        inner.byId(record);
        return this;
    }

    public rflib_SOQL.Queryable byId(Id recordId) {
        inner.byId(recordId);
        return this;
    }

    public rflib_SOQL.Queryable byIds(Iterable<Id> recordIds) {
        inner.byIds(recordIds);
        return this;
    }

    public rflib_SOQL.Queryable byIds(List<SObject> records) {
        inner.byIds(records);
        return this;
    }

    public rflib_SOQL.Queryable byRecordType(String recordTypeDeveloperName) {
        inner.byRecordType(recordTypeDeveloperName);
        return this;
    }

    public rflib_SOQL.Queryable groupBy(SObjectField field) {
        inner.groupBy(field);
        return this;
    }

    public rflib_SOQL.Queryable groupBy(String field) {
        inner.groupBy(field);
        return this;
    }

    public rflib_SOQL.Queryable groupBy(String relationshipName, SObjectField field) {
        inner.groupBy(relationshipName, field);
        return this;
    }

    public rflib_SOQL.Queryable groupByRollup(SObjectField field) {
        inner.groupByRollup(field);
        return this;
    }

    public rflib_SOQL.Queryable groupByRollup(String relationshipName, SObjectField field) {
        inner.groupByRollup(relationshipName, field);
        return this;
    }

    public rflib_SOQL.Queryable groupByCube(SObjectField field) {
        inner.groupByCube(field);
        return this;
    }

    public rflib_SOQL.Queryable groupByCube(String relationshipName, SObjectField field) {
        inner.groupByCube(relationshipName, field);
        return this;
    }

    public rflib_SOQL.Queryable have(rflib_SOQL.HavingFilterGroup havingFilterGroup) {
        inner.have(havingFilterGroup);
        return this;
    }

    public rflib_SOQL.Queryable have(rflib_SOQL.HavingFilter havingFilter) {
        inner.have(havingFilter);
        return this;
    }

    public rflib_SOQL.Queryable have(String havingConditions) {
        inner.have(havingConditions);
        return this;
    }

    public rflib_SOQL.Queryable havingConditionLogic(String havingConditionsOrder) {
        inner.havingConditionLogic(havingConditionsOrder);
        return this;
    }

    public rflib_SOQL.Queryable anyHavingConditionMatching() {
        inner.anyHavingConditionMatching();
        return this;
    }

    public rflib_SOQL.Queryable withDataCategory(rflib_SOQL.DataCategoryFilter dataCategoryFilter) {
        inner.withDataCategory(dataCategoryFilter);
        return this;
    }

    public rflib_SOQL.Queryable orderBy(SObjectField field) {
        inner.orderBy(field);
        return this;
    }

    public rflib_SOQL.Queryable orderBy(String field) {
        inner.orderBy(field);
        return this;
    }

    public rflib_SOQL.Queryable orderBy(String field, String direction) {
        inner.orderBy(field, direction);
        return this;
    }

    public rflib_SOQL.Queryable orderBy(String relationshipName, SObjectField field) {
        inner.orderBy(relationshipName, field);
        return this;
    }

    public rflib_SOQL.Queryable orderByCount(SObjectField field) {
        inner.orderByCount(field);
        return this;
    }

    public rflib_SOQL.Queryable orderBy(rflib_SOQL.Distance distance) {
        inner.orderBy(distance);
        return this;
    }

    public rflib_SOQL.Queryable sortDesc() {
        inner.sortDesc();
        return this;
    }

    public rflib_SOQL.Queryable sort(String direction) {
        inner.sort(direction);
        return this;
    }

    public rflib_SOQL.Queryable nullsLast() {
        inner.nullsLast();
        return this;
    }

    public rflib_SOQL.Queryable nullsOrder(String nullsOrder) {
        inner.nullsOrder(nullsOrder);
        return this;
    }

    public rflib_SOQL.Queryable setLimit(Integer amount) {
        inner.setLimit(amount);
        return this;
    }

    public rflib_SOQL.Queryable offset(Integer startingRow) {
        inner.offset(startingRow);
        return this;
    }

    public rflib_SOQL.Queryable forReference() {
        inner.forReference();
        return this;
    }

    public rflib_SOQL.Queryable forView() {
        inner.forView();
        return this;
    }

    public rflib_SOQL.Queryable forUpdate() {
        inner.forUpdate();
        return this;
    }

    public rflib_SOQL.Queryable allRows() {
        inner.allRows();
        return this;
    }

    public rflib_SOQL.Queryable userMode() {
        inner.userMode();
        return this;
    }

    public rflib_SOQL.Queryable systemMode() {
        inner.systemMode();
        return this;
    }

    public rflib_SOQL.Queryable stripInaccessible() {
        inner.stripInaccessible();
        return this;
    }

    public rflib_SOQL.Queryable stripInaccessible(AccessType accessType) {
        inner.stripInaccessible(accessType);
        return this;
    }

    public rflib_SOQL.Queryable withSharing() {
        inner.withSharing();
        return this;
    }

    public rflib_SOQL.Queryable withoutSharing() {
        inner.withoutSharing();
        return this;
    }

    public rflib_SOQL.Queryable mockId(String queryIdentifier) {
        inner.mockId(queryIdentifier);
        return this;
    }

    public rflib_SOQL.Queryable preview() {
        inner.preview();
        return this;
    }

    public SObject toObject() {
        SObject result = inner.toObject();
        rflib_SOQLAuditor.audit(objectName, result == null ? null : new List<SObject>{ result });
        return result;
    }

    public List<SObject> toList() {
        List<SObject> result = inner.toList();
        rflib_SOQLAuditor.audit(objectName, result);
        return result;
    }

    public Integer toInteger() {
        return inner.toInteger();
    }

    public Database.QueryLocator toQueryLocator() {
        return inner.toQueryLocator();
    }

    public Database.Cursor toCursor() {
        return inner.toCursor();
    }

    public Database.PaginationCursor toPaginationCursor() {
        return inner.toPaginationCursor();
    }

    public Boolean doExist() {
        return inner.doExist();
    }

    public List<AggregateResult> toAggregated() {
        return inner.toAggregated();
    }

    public List<rflib_SOQL.AggregateResultProxy> toAggregatedProxy() {
        return inner.toAggregatedProxy();
    }

    public override String toString() {
        return inner.toString();
    }

    public Id toId() {
        Id result = inner.toId();
        rflib_SOQLAuditor.audit(objectName, result == null ? null : new Set<Id>{ result });
        return result;
    }

    public Set<Id> toIds() {
        Set<Id> result = inner.toIds();
        rflib_SOQLAuditor.audit(objectName, result);
        return result;
    }

    public Set<Id> toIdsOf(SObjectField field) {
        return inner.toIdsOf(field);
    }

    public Set<Id> toIdsOf(String relationshipName, SObjectField targetKeyField) {
        return inner.toIdsOf(relationshipName, targetKeyField);
    }

    public Object toValueOf(SObjectField fieldToExtract) {
        return inner.toValueOf(fieldToExtract);
    }

    public Set<String> toValuesOf(SObjectField fieldToExtract) {
        return inner.toValuesOf(fieldToExtract);
    }

    public Set<String> toValuesOf(String relationshipName, SObjectField targetKeyField) {
        return inner.toValuesOf(relationshipName, targetKeyField);
    }

    public Map<Id, SObject> toMap() {
        Map<Id, SObject> result = inner.toMap();
        rflib_SOQLAuditor.audit(objectName, result?.values());
        return result;
    }

    public Map<Id, SObject> toIdMapBy(SObjectField field) {
        Map<Id, SObject> result = inner.toIdMapBy(field);
        rflib_SOQLAuditor.audit(objectName, result?.values());
        return result;
    }

    public Map<Id, SObject> toIdMapBy(String relationshipName, SObjectField targetKeyField) {
        Map<Id, SObject> result = inner.toIdMapBy(relationshipName, targetKeyField);
        rflib_SOQLAuditor.audit(objectName, result?.values());
        return result;
    }

    public Map<Id, List<SObject>> toAggregatedIdMapBy(SObjectField keyField) {
        Map<Id, List<SObject>> result = inner.toAggregatedIdMapBy(keyField);
        rflib_SOQLAuditor.audit(objectName, flatten(result?.values()));
        return result;
    }

    public Map<Id, List<SObject>> toAggregatedIdMapBy(String relationshipName, SObjectField targetKeyField) {
        Map<Id, List<SObject>> result = inner.toAggregatedIdMapBy(relationshipName, targetKeyField);
        rflib_SOQLAuditor.audit(objectName, flatten(result?.values()));
        return result;
    }

    public Map<String, SObject> toMap(SObjectField keyField) {
        Map<String, SObject> result = inner.toMap(keyField);
        rflib_SOQLAuditor.audit(objectName, result?.values());
        return result;
    }

    public Map<String, SObject> toMap(String relationshipName, SObjectField targetKeyField) {
        Map<String, SObject> result = inner.toMap(relationshipName, targetKeyField);
        rflib_SOQLAuditor.audit(objectName, result?.values());
        return result;
    }

    public Map<String, String> toMap(SObjectField keyField, SObjectField valueField) {
        return inner.toMap(keyField, valueField);
    }

    public Map<String, String> toMap(SObjectField keyField, String relationshipName, SObjectField targetKeyField) {
        return inner.toMap(keyField, relationshipName, targetKeyField);
    }

    public Map<String, List<SObject>> toAggregatedMap(SObjectField keyField) {
        Map<String, List<SObject>> result = inner.toAggregatedMap(keyField);
        rflib_SOQLAuditor.audit(objectName, flatten(result?.values()));
        return result;
    }

    public Map<String, List<SObject>> toAggregatedMap(String relationshipName, SObjectField targetKeyField) {
        Map<String, List<SObject>> result = inner.toAggregatedMap(relationshipName, targetKeyField);
        rflib_SOQLAuditor.audit(objectName, flatten(result?.values()));
        return result;
    }

    public Map<String, List<String>> toAggregatedMap(SObjectField keyField, SObjectField valueField) {
        return inner.toAggregatedMap(keyField, valueField);
    }

    public Map<String, List<String>> toAggregatedMap(SObjectField keyField, String relationshipName, SObjectField targetKeyField) {
        return inner.toAggregatedMap(keyField, relationshipName, targetKeyField);
    }

    public Map<String, Object> binding() {
        return inner.binding();
    }
}

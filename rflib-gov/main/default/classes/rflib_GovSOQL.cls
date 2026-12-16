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

    private final rflib_SOQL.Queryable delegate;
    private final String objectName;

    public static rflib_SOQL.Queryable of(SObjectType ofObject) {
        return new rflib_GovSOQL(rflib_SOQL.of(ofObject), String.valueOf(ofObject));
    }

    public static rflib_SOQL.Queryable of(String ofObject) {
        return new rflib_GovSOQL(rflib_SOQL.of(ofObject), ofObject);
    }

    private rflib_GovSOQL(rflib_SOQL.Queryable delegate, String objectName) {
        this.delegate = delegate;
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
        delegate.with(field);
        return this;
    }

    public rflib_SOQL.Queryable with(SObjectField field1, SObjectField field2) {
        delegate.with(field1, field2);
        return this;
    }

    public rflib_SOQL.Queryable with(SObjectField field1, SObjectField field2, SObjectField field3) {
        delegate.with(field1, field2, field3);
        return this;
    }

    public rflib_SOQL.Queryable with(SObjectField field1, SObjectField field2, SObjectField field3, SObjectField field4) {
        delegate.with(field1, field2, field3, field4);
        return this;
    }

    public rflib_SOQL.Queryable with(SObjectField field1, SObjectField field2, SObjectField field3, SObjectField field4, SObjectField field5) {
        delegate.with(field1, field2, field3, field4, field5);
        return this;
    }

    public rflib_SOQL.Queryable with(List<SObjectField> fields) {
        delegate.with(fields);
        return this;
    }

    public rflib_SOQL.Queryable with(Iterable<String> fields) {
        delegate.with(fields);
        return this;
    }

    public rflib_SOQL.Queryable with(String fields) {
        delegate.with(fields);
        return this;
    }

    public rflib_SOQL.Queryable with(SObjectField field, String alias) {
        delegate.with(field, alias);
        return this;
    }

    public rflib_SOQL.Queryable with(String relationshipName, SObjectField field) {
        delegate.with(relationshipName, field);
        return this;
    }

    public rflib_SOQL.Queryable with(String relationshipName, SObjectField field1, SObjectField field2) {
        delegate.with(relationshipName, field1, field2);
        return this;
    }

    public rflib_SOQL.Queryable with(String relationshipName, SObjectField field1, SObjectField field2, SObjectField field3) {
        delegate.with(relationshipName, field1, field2, field3);
        return this;
    }

    public rflib_SOQL.Queryable with(String relationshipName, SObjectField field1, SObjectField field2, SObjectField field3, SObjectField field4) {
        delegate.with(relationshipName, field1, field2, field3, field4);
        return this;
    }

    public rflib_SOQL.Queryable with(String relationshipName, SObjectField field1, SObjectField field2, SObjectField field3, SObjectField field4, SObjectField field5) {
        delegate.with(relationshipName, field1, field2, field3, field4, field5);
        return this;
    }

    public rflib_SOQL.Queryable with(String relationshipName, Iterable<SObjectField> fields) {
        delegate.with(relationshipName, fields);
        return this;
    }

    public rflib_SOQL.Queryable with(rflib_SOQL.SubQuery subQuery) {
        delegate.with(subQuery);
        return this;
    }

    public rflib_SOQL.Queryable with(rflib_SOQL.TypeOf typeOf) {
        delegate.with(typeOf);
        return this;
    }

    public rflib_SOQL.Queryable withFieldSet(String fieldSetName) {
        delegate.withFieldSet(fieldSetName);
        return this;
    }

    public rflib_SOQL.Queryable count() {
        delegate.count();
        return this;
    }

    public rflib_SOQL.Queryable count(SObjectField field) {
        delegate.count(field);
        return this;
    }

    public rflib_SOQL.Queryable count(SObjectField field, String alias) {
        delegate.count(field, alias);
        return this;
    }

    public rflib_SOQL.Queryable count(String relationshipName, SObjectField field) {
        delegate.count(relationshipName, field);
        return this;
    }

    public rflib_SOQL.Queryable count(String relationshipName, SObjectField field, String alias) {
        delegate.count(relationshipName, field, alias);
        return this;
    }

    public rflib_SOQL.Queryable avg(SObjectField field) {
        delegate.avg(field);
        return this;
    }

    public rflib_SOQL.Queryable avg(SObjectField field, String alias) {
        delegate.avg(field, alias);
        return this;
    }

    public rflib_SOQL.Queryable avg(String relationshipName, SObjectField field) {
        delegate.avg(relationshipName, field);
        return this;
    }

    public rflib_SOQL.Queryable avg(String relationshipName, SObjectField field, String alias) {
        delegate.avg(relationshipName, field, alias);
        return this;
    }

    public rflib_SOQL.Queryable countDistinct(SObjectField field) {
        delegate.countDistinct(field);
        return this;
    }

    public rflib_SOQL.Queryable countDistinct(SObjectField field, String alias) {
        delegate.countDistinct(field, alias);
        return this;
    }

    public rflib_SOQL.Queryable countDistinct(String relationshipName, SObjectField field) {
        delegate.countDistinct(relationshipName, field);
        return this;
    }

    public rflib_SOQL.Queryable countDistinct(String relationshipName, SObjectField field, String alias) {
        delegate.countDistinct(relationshipName, field, alias);
        return this;
    }

    public rflib_SOQL.Queryable min(SObjectField field) {
        delegate.min(field);
        return this;
    }

    public rflib_SOQL.Queryable min(SObjectField field, String alias) {
        delegate.min(field, alias);
        return this;
    }

    public rflib_SOQL.Queryable min(String relationshipName, SObjectField field) {
        delegate.min(relationshipName, field);
        return this;
    }

    public rflib_SOQL.Queryable min(String relationshipName, SObjectField field, String alias) {
        delegate.min(relationshipName, field, alias);
        return this;
    }

    public rflib_SOQL.Queryable max(SObjectField field) {
        delegate.max(field);
        return this;
    }

    public rflib_SOQL.Queryable max(SObjectField field, String alias) {
        delegate.max(field, alias);
        return this;
    }

    public rflib_SOQL.Queryable max(String relationshipName, SObjectField field) {
        delegate.max(relationshipName, field);
        return this;
    }

    public rflib_SOQL.Queryable max(String relationshipName, SObjectField field, String alias) {
        delegate.max(relationshipName, field, alias);
        return this;
    }

    public rflib_SOQL.Queryable sum(SObjectField field) {
        delegate.sum(field);
        return this;
    }

    public rflib_SOQL.Queryable sum(SObjectField field, String alias) {
        delegate.sum(field, alias);
        return this;
    }

    public rflib_SOQL.Queryable sum(String relationshipName, SObjectField field) {
        delegate.sum(relationshipName, field);
        return this;
    }

    public rflib_SOQL.Queryable sum(String relationshipName, SObjectField field, String alias) {
        delegate.sum(relationshipName, field, alias);
        return this;
    }

    public rflib_SOQL.Queryable grouping(SObjectField field, String alias) {
        delegate.grouping(field, alias);
        return this;
    }

    public rflib_SOQL.Queryable toLabel(SObjectField field) {
        delegate.toLabel(field);
        return this;
    }

    public rflib_SOQL.Queryable toLabel(SObjectField field, String alias) {
        delegate.toLabel(field, alias);
        return this;
    }

    public rflib_SOQL.Queryable toLabel(String field) {
        delegate.toLabel(field);
        return this;
    }

    public rflib_SOQL.Queryable toLabel(String field, String alias) {
        delegate.toLabel(field, alias);
        return this;
    }

    public rflib_SOQL.Queryable toLabel(Iterable<String> fields) {
        delegate.toLabel(fields);
        return this;
    }

    public rflib_SOQL.Queryable format(SObjectField field) {
        delegate.format(field);
        return this;
    }

    public rflib_SOQL.Queryable format(SObjectField field, String alias) {
        delegate.format(field, alias);
        return this;
    }

    public rflib_SOQL.Queryable delegatedScope() {
        delegate.delegatedScope();
        return this;
    }

    public rflib_SOQL.Queryable mineScope() {
        delegate.mineScope();
        return this;
    }

    public rflib_SOQL.Queryable mineAndMyGroupsScope() {
        delegate.mineAndMyGroupsScope();
        return this;
    }

    public rflib_SOQL.Queryable myTerritoryScope() {
        delegate.myTerritoryScope();
        return this;
    }

    public rflib_SOQL.Queryable myTeamTerritoryScope() {
        delegate.myTeamTerritoryScope();
        return this;
    }

    public rflib_SOQL.Queryable teamScope() {
        delegate.teamScope();
        return this;
    }

    public rflib_SOQL.Queryable whereAre(rflib_SOQL.FilterGroup filterGroup) {
        delegate.whereAre(filterGroup);
        return this;
    }

    public rflib_SOQL.Queryable whereAre(rflib_SOQL.Filter filter) {
        delegate.whereAre(filter);
        return this;
    }

    public rflib_SOQL.Queryable whereAre(String conditions) {
        delegate.whereAre(conditions);
        return this;
    }

    public rflib_SOQL.Queryable conditionLogic(String order) {
        delegate.conditionLogic(order);
        return this;
    }

    public rflib_SOQL.Queryable anyConditionMatching() {
        delegate.anyConditionMatching();
        return this;
    }

    public rflib_SOQL.Queryable byId(SObject record) {
        delegate.byId(record);
        return this;
    }

    public rflib_SOQL.Queryable byId(Id recordId) {
        delegate.byId(recordId);
        return this;
    }

    public rflib_SOQL.Queryable byIds(Iterable<Id> recordIds) {
        delegate.byIds(recordIds);
        return this;
    }

    public rflib_SOQL.Queryable byIds(List<SObject> records) {
        delegate.byIds(records);
        return this;
    }

    public rflib_SOQL.Queryable byRecordType(String recordTypeDeveloperName) {
        delegate.byRecordType(recordTypeDeveloperName);
        return this;
    }

    public rflib_SOQL.Queryable groupBy(SObjectField field) {
        delegate.groupBy(field);
        return this;
    }

    public rflib_SOQL.Queryable groupBy(String field) {
        delegate.groupBy(field);
        return this;
    }

    public rflib_SOQL.Queryable groupBy(String relationshipName, SObjectField field) {
        delegate.groupBy(relationshipName, field);
        return this;
    }

    public rflib_SOQL.Queryable groupByRollup(SObjectField field) {
        delegate.groupByRollup(field);
        return this;
    }

    public rflib_SOQL.Queryable groupByRollup(String relationshipName, SObjectField field) {
        delegate.groupByRollup(relationshipName, field);
        return this;
    }

    public rflib_SOQL.Queryable groupByCube(SObjectField field) {
        delegate.groupByCube(field);
        return this;
    }

    public rflib_SOQL.Queryable groupByCube(String relationshipName, SObjectField field) {
        delegate.groupByCube(relationshipName, field);
        return this;
    }

    public rflib_SOQL.Queryable have(rflib_SOQL.HavingFilterGroup havingFilterGroup) {
        delegate.have(havingFilterGroup);
        return this;
    }

    public rflib_SOQL.Queryable have(rflib_SOQL.HavingFilter havingFilter) {
        delegate.have(havingFilter);
        return this;
    }

    public rflib_SOQL.Queryable have(String havingConditions) {
        delegate.have(havingConditions);
        return this;
    }

    public rflib_SOQL.Queryable havingConditionLogic(String havingConditionsOrder) {
        delegate.havingConditionLogic(havingConditionsOrder);
        return this;
    }

    public rflib_SOQL.Queryable anyHavingConditionMatching() {
        delegate.anyHavingConditionMatching();
        return this;
    }

    public rflib_SOQL.Queryable withDataCategory(rflib_SOQL.DataCategoryFilter dataCategoryFilter) {
        delegate.withDataCategory(dataCategoryFilter);
        return this;
    }

    public rflib_SOQL.Queryable orderBy(SObjectField field) {
        delegate.orderBy(field);
        return this;
    }

    public rflib_SOQL.Queryable orderBy(String field) {
        delegate.orderBy(field);
        return this;
    }

    public rflib_SOQL.Queryable orderBy(String field, String direction) {
        delegate.orderBy(field, direction);
        return this;
    }

    public rflib_SOQL.Queryable orderBy(String relationshipName, SObjectField field) {
        delegate.orderBy(relationshipName, field);
        return this;
    }

    public rflib_SOQL.Queryable orderByCount(SObjectField field) {
        delegate.orderByCount(field);
        return this;
    }

    public rflib_SOQL.Queryable orderBy(rflib_SOQL.Distance distance) {
        delegate.orderBy(distance);
        return this;
    }

    public rflib_SOQL.Queryable sortDesc() {
        delegate.sortDesc();
        return this;
    }

    public rflib_SOQL.Queryable sort(String direction) {
        delegate.sort(direction);
        return this;
    }

    public rflib_SOQL.Queryable nullsLast() {
        delegate.nullsLast();
        return this;
    }

    public rflib_SOQL.Queryable nullsOrder(String nullsOrder) {
        delegate.nullsOrder(nullsOrder);
        return this;
    }

    public rflib_SOQL.Queryable setLimit(Integer amount) {
        delegate.setLimit(amount);
        return this;
    }

    public rflib_SOQL.Queryable offset(Integer startingRow) {
        delegate.offset(startingRow);
        return this;
    }

    public rflib_SOQL.Queryable forReference() {
        delegate.forReference();
        return this;
    }

    public rflib_SOQL.Queryable forView() {
        delegate.forView();
        return this;
    }

    public rflib_SOQL.Queryable forUpdate() {
        delegate.forUpdate();
        return this;
    }

    public rflib_SOQL.Queryable allRows() {
        delegate.allRows();
        return this;
    }

    public rflib_SOQL.Queryable userMode() {
        delegate.userMode();
        return this;
    }

    public rflib_SOQL.Queryable systemMode() {
        delegate.systemMode();
        return this;
    }

    public rflib_SOQL.Queryable stripInaccessible() {
        delegate.stripInaccessible();
        return this;
    }

    public rflib_SOQL.Queryable stripInaccessible(AccessType accessType) {
        delegate.stripInaccessible(accessType);
        return this;
    }

    public rflib_SOQL.Queryable withSharing() {
        delegate.withSharing();
        return this;
    }

    public rflib_SOQL.Queryable withoutSharing() {
        delegate.withoutSharing();
        return this;
    }

    public rflib_SOQL.Queryable mockId(String queryIdentifier) {
        delegate.mockId(queryIdentifier);
        return this;
    }

    public rflib_SOQL.Queryable preview() {
        delegate.preview();
        return this;
    }

    public SObject toObject() {
        SObject result = delegate.toObject();
        rflib_SOQLAuditor.audit(objectName, result == null ? null : new List<SObject>{ result });
        return result;
    }

    public List<SObject> toList() {
        List<SObject> result = delegate.toList();
        rflib_SOQLAuditor.audit(objectName, result);
        return result;
    }

    public Integer toInteger() {
        return delegate.toInteger();
    }

    public Database.QueryLocator toQueryLocator() {
        return delegate.toQueryLocator();
    }

    public Database.Cursor toCursor() {
        return delegate.toCursor();
    }

    public Database.PaginationCursor toPaginationCursor() {
        return delegate.toPaginationCursor();
    }

    public Boolean doExist() {
        return delegate.doExist();
    }

    public List<AggregateResult> toAggregated() {
        return delegate.toAggregated();
    }

    public List<rflib_SOQL.AggregateResultProxy> toAggregatedProxy() {
        return delegate.toAggregatedProxy();
    }

    public override String toString() {
        return delegate.toString();
    }

    public Id toId() {
        Id result = delegate.toId();
        rflib_SOQLAuditor.audit(objectName, result == null ? null : new Set<Id>{ result });
        return result;
    }

    public Set<Id> toIds() {
        Set<Id> result = delegate.toIds();
        rflib_SOQLAuditor.audit(objectName, result);
        return result;
    }

    public Set<Id> toIdsOf(SObjectField field) {
        return delegate.toIdsOf(field);
    }

    public Set<Id> toIdsOf(String relationshipName, SObjectField targetKeyField) {
        return delegate.toIdsOf(relationshipName, targetKeyField);
    }

    public Object toValueOf(SObjectField fieldToExtract) {
        return delegate.toValueOf(fieldToExtract);
    }

    public Set<String> toValuesOf(SObjectField fieldToExtract) {
        return delegate.toValuesOf(fieldToExtract);
    }

    public Set<String> toValuesOf(String relationshipName, SObjectField targetKeyField) {
        return delegate.toValuesOf(relationshipName, targetKeyField);
    }

    public Map<Id, SObject> toMap() {
        Map<Id, SObject> result = delegate.toMap();
        rflib_SOQLAuditor.audit(objectName, result?.values());
        return result;
    }

    public Map<Id, SObject> toIdMapBy(SObjectField field) {
        Map<Id, SObject> result = delegate.toIdMapBy(field);
        rflib_SOQLAuditor.audit(objectName, result?.values());
        return result;
    }

    public Map<Id, SObject> toIdMapBy(String relationshipName, SObjectField targetKeyField) {
        Map<Id, SObject> result = delegate.toIdMapBy(relationshipName, targetKeyField);
        rflib_SOQLAuditor.audit(objectName, result?.values());
        return result;
    }

    public Map<Id, List<SObject>> toAggregatedIdMapBy(SObjectField keyField) {
        Map<Id, List<SObject>> result = delegate.toAggregatedIdMapBy(keyField);
        rflib_SOQLAuditor.audit(objectName, flatten(result?.values()));
        return result;
    }

    public Map<Id, List<SObject>> toAggregatedIdMapBy(String relationshipName, SObjectField targetKeyField) {
        Map<Id, List<SObject>> result = delegate.toAggregatedIdMapBy(relationshipName, targetKeyField);
        rflib_SOQLAuditor.audit(objectName, flatten(result?.values()));
        return result;
    }

    public Map<String, SObject> toMap(SObjectField keyField) {
        Map<String, SObject> result = delegate.toMap(keyField);
        rflib_SOQLAuditor.audit(objectName, result?.values());
        return result;
    }

    public Map<String, SObject> toMap(String relationshipName, SObjectField targetKeyField) {
        Map<String, SObject> result = delegate.toMap(relationshipName, targetKeyField);
        rflib_SOQLAuditor.audit(objectName, result?.values());
        return result;
    }

    public Map<String, String> toMap(SObjectField keyField, SObjectField valueField) {
        return delegate.toMap(keyField, valueField);
    }

    public Map<String, String> toMap(SObjectField keyField, String relationshipName, SObjectField targetKeyField) {
        return delegate.toMap(keyField, relationshipName, targetKeyField);
    }

    public Map<String, List<SObject>> toAggregatedMap(SObjectField keyField) {
        Map<String, List<SObject>> result = delegate.toAggregatedMap(keyField);
        rflib_SOQLAuditor.audit(objectName, flatten(result?.values()));
        return result;
    }

    public Map<String, List<SObject>> toAggregatedMap(String relationshipName, SObjectField targetKeyField) {
        Map<String, List<SObject>> result = delegate.toAggregatedMap(relationshipName, targetKeyField);
        rflib_SOQLAuditor.audit(objectName, flatten(result?.values()));
        return result;
    }

    public Map<String, List<String>> toAggregatedMap(SObjectField keyField, SObjectField valueField) {
        return delegate.toAggregatedMap(keyField, valueField);
    }

    public Map<String, List<String>> toAggregatedMap(SObjectField keyField, String relationshipName, SObjectField targetKeyField) {
        return delegate.toAggregatedMap(keyField, relationshipName, targetKeyField);
    }

    public Map<String, Object> binding() {
        return delegate.binding();
    }
}

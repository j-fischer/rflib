/*
 * Generates rflib-gov/main/default/classes/rflib_GovSOQL.cls from the Queryable interface of
 * rflib/main/default/classes/rflib_SOQL.cls. Run it after every upgrade of the SOQL library:
 *
 *   node scripts/gov/generate-gov-soql.js           # (re)write the wrapper
 *   node scripts/gov/generate-gov-soql.js --check   # exit 1 if the wrapper is out of date
 *
 * Every builder method is passed through to an inner rflib_SOQL instance. Result methods that return
 * records or record IDs hand them to rflib_SOQLAuditor before returning them.
 */
'use strict';

const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(__dirname, '..', '..');
const SOURCE = path.join(ROOT, 'rflib/main/default/classes/rflib_SOQL.cls');
const TARGET = path.join(ROOT, 'rflib-gov/main/default/classes/rflib_GovSOQL.cls');
const HEADER = path.join(__dirname, 'rflib_GovSOQL.header.txt');

// Nested types of rflib_SOQL that must be qualified outside of the class.
const NESTED_TYPES = [
    'Queryable',
    'SubQuery',
    'TypeOf',
    'FilterGroup',
    'Filter',
    'InnerJoin',
    'HavingFilterGroup',
    'HavingFilter',
    'DataCategoryFilterGroup',
    'DataCategoryFilter',
    'AggregateResultProxy',
    'Distance'
];

// Return types whose values are records and are audited. toIdsOf, toValueOf and similar methods return
// field values rather than the queried records and are passed through without auditing.
const RECORD_RETURN_TYPES = {
    SObject: (v) => `rflib_SOQLAuditor.audit(objectName, ${v} == null ? null : new List<SObject>{ ${v} });`,
    'List<SObject>': (v) => `rflib_SOQLAuditor.audit(objectName, ${v});`,
    'Map<Id, SObject>': (v) => `rflib_SOQLAuditor.audit(objectName, ${v}?.values());`,
    'Map<String, SObject>': (v) => `rflib_SOQLAuditor.audit(objectName, ${v}?.values());`,
    'Map<Id, List<SObject>>': (v) => `rflib_SOQLAuditor.audit(objectName, flatten(${v}?.values()));`,
    'Map<String, List<SObject>>': (v) => `rflib_SOQLAuditor.audit(objectName, flatten(${v}?.values()));`
};
const ID_METHODS = {
    toId: (v) => `rflib_SOQLAuditor.audit(objectName, ${v} == null ? null : new Set<Id>{ ${v} });`,
    toIds: (v) => `rflib_SOQLAuditor.audit(objectName, ${v});`
};

function extractInterface(source) {
    const start = source.indexOf('public interface Queryable {');
    if (start < 0) {
        throw new Error('Queryable interface not found in ' + SOURCE);
    }
    const end = source.indexOf('\n    }', start);
    return source.substring(start, end);
}

function qualify(type) {
    return type.replace(new RegExp(`(?<![\\w.])(${NESTED_TYPES.join('|')})\\b`, 'g'), 'rflib_SOQL.$1');
}

function parseMethods(body) {
    const methods = [];
    for (const rawLine of body.split('\n')) {
        const line = rawLine.replace(/\/\/.*$/, '').trim();
        const match = line.match(/^(.+?)\s+(\w+)\((.*)\);$/);
        if (!match) {
            continue;
        }
        const [, returnType, name, params] = match;
        const paramList = params.trim() === '' ? [] : params.split(/,(?![^<]*>)/).map((p) => p.trim());
        methods.push({
            returnType: returnType.trim(),
            name,
            params: paramList,
            args: paramList.map((p) => p.split(/\s+/).pop())
        });
    }
    return methods;
}

function renderMethod(m) {
    const signature = `${qualify(m.returnType)} ${m.name}(${m.params.map(qualify).join(', ')})`;
    const call = `delegate.${m.name}(${m.args.join(', ')})`;

    if (m.name === 'toString' && m.params.length === 0) {
        return `    public override String toString() {\n        return ${call};\n    }`;
    }
    if (m.returnType === 'Queryable') {
        return `    public ${signature} {\n        ${call};\n        return this;\n    }`;
    }

    const auditor = ID_METHODS[m.name] || RECORD_RETURN_TYPES[m.returnType];
    if (auditor) {
        return [
            `    public ${signature} {`,
            `        ${qualify(m.returnType)} result = ${call};`,
            `        ${auditor('result')}`,
            '        return result;',
            '    }'
        ].join('\n');
    }
    return `    public ${signature} {\n        return ${call};\n    }`;
}

function generate() {
    const source = fs.readFileSync(SOURCE, 'utf8');
    const version = (source.match(/^\s*\*\s*(v\d+\.\d+\.\d+)/m) || [])[1] || 'unknown';
    const methods = parseMethods(extractInterface(source));
    const header = fs.readFileSync(HEADER, 'utf8');

    return `${header}
/**
 * @group Governance
 * @description Drop-in replacement for \`rflib_SOQL\` that logs the records a query returns as accessed when the
 *              \`Governance_SOQL_Audit_Enabled\` RFLIB Global Setting is \`true\`. Replace \`rflib_SOQL.of(...)\`
 *              with \`rflib_GovSOQL.of(...)\`; filters, subqueries and the other builder types stay \`rflib_SOQL\`'s.
 *
 *              GENERATED from the Queryable interface of rflib_SOQL (SOQL Lib ${version}) by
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

${methods.map(renderMethod).join('\n\n')}
}
`;
}

const output = generate();
if (process.argv.includes('--check')) {
    const current = fs.existsSync(TARGET) ? fs.readFileSync(TARGET, 'utf8') : '';
    if (current !== output) {
        console.error('rflib_GovSOQL.cls is out of date. Run: node scripts/gov/generate-gov-soql.js');
        process.exit(1);
    }
    console.log('rflib_GovSOQL.cls is up to date.');
} else {
    fs.writeFileSync(TARGET, output);
    console.log('Wrote ' + path.relative(ROOT, TARGET));
}

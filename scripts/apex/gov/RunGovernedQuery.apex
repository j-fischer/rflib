// Runs a query through the governed SOQL builder. With the Governance_SOQL_Audit_Enabled RFLIB Global
// Setting set to true, the returned contacts are logged as an rflib-access-query application event.
List<Contact> contacts = rflib_GovSOQL.of(Contact.SObjectType)
    .with(Contact.LastName)
    .whereAre(rflib_SOQL.Filter.with(Contact.LastName).startsWith('E2E '))
    .toList();
System.debug('Governed query returned ' + contacts.size() + ' contacts');

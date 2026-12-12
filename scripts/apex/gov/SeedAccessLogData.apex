// Seeds the records that e2e/specs/11-access-logging.spec.ts views. Safe to run repeatedly.
delete [SELECT Id FROM Contact WHERE Account.Name LIKE 'RFLIB E2E Access%'];
delete [SELECT Id FROM Account WHERE Name LIKE 'RFLIB E2E Access%' AND ParentId != null];
delete [SELECT Id FROM Account WHERE Name LIKE 'RFLIB E2E Access%'];

Account parent = new Account(Name = 'RFLIB E2E Access Parent');
insert parent;

Account account = new Account(Name = 'RFLIB E2E Access Account', ParentId = parent.Id);
insert account;

insert new List<Contact>{
    new Contact(AccountId = account.Id, FirstName = 'Visible', LastName = 'E2E Visible One'),
    new Contact(AccountId = account.Id, FirstName = 'Visible', LastName = 'E2E Visible Two'),
    new Contact(AccountId = account.Id, FirstName = 'Hidden', LastName = 'E2E Hidden')
};

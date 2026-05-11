@isTest
public class SendDonationReceiptJobTest {
    @isTest static void testExecute() {
        // Create a Person Account (assuming Person Accounts enabled)
        Account personAcc = new Account(
            FirstName = 'Test',
            LastName = 'Person',
            PersonEmail = 'testperson@example.com',
            RecordTypeId = [SELECT Id FROM RecordType WHERE SObjectType='Account' AND IsPersonType = true LIMIT 1].Id,
            BillingStreet = '123 Test St',
            BillingPostalCode = '12345',
            BillingCity = 'Test City',
            BillingCountry = 'Test Country'
        );
        insert personAcc;

        Opportunity testOpp = new Opportunity(
            Name = 'Test Opportunity',
            AccountId = personAcc.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today(),
            Amount = 100
        );
        insert testOpp;

        Test.setCurrentPage(Page.DonationReceiptPage);
        ApexPages.currentPage().getParameters().put('oppid', testOpp.Id);

        Test.startTest();
        System.enqueueJob(new SendDonationReceiptJob(new List<Id>{testOpp.Id}));
        Test.stopTest();
    }

    @isTest static void testExecute_NoEmail() {
        // Person Account without email
        Account personAccNoEmail = new Account(
            FirstName = 'NoEmail',
            LastName = 'Person',
            RecordTypeId = [SELECT Id FROM RecordType WHERE SObjectType='Account' AND IsPersonType = true LIMIT 1].Id
        );
        insert personAccNoEmail;

        Opportunity oppNoEmail = new Opportunity(
            Name = 'Opp Without Email',
            AccountId = personAccNoEmail.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today(),
            Amount = 50
        );
        insert oppNoEmail;

        Test.startTest();
        System.enqueueJob(new SendDonationReceiptJob(new List<Id>{oppNoEmail.Id}));
        Test.stopTest();

        System.assertEquals(0, Limits.getEmailInvocations(), 'No email should be sent when PersonEmail is missing.');
    }
}
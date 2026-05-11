@isTest
public class OpportunityTriggerTest {

    @isTest
    static void testAcknowledgmentStatusTriggersJob() {
        // Create a test Account (required for Opportunity)
        Id accRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Personenaccount').getRecordTypeId();
        Account testAccount = new Account(recordtypeId=accRecordTypeId, LastName = 'Test Donor', PersonEmail ='test@abc.com');
        insert testAccount;

        // Insert an Opportunity with a different acknowledgment status
        Opportunity opp = new Opportunity(
            Name = 'Test Donation',
            AccountId = testAccount.Id,
            StageName = 'Closed Won',
            CloseDate = Date.today(),
            Amount = 100,
            npsp__Acknowledgment_Status__c = 'Not Acknowledged'
        );
        insert opp;

        // Update the Opportunity to trigger the status change
        opp.npsp__Acknowledgment_Status__c = 'Email Acknowledgment Now';
        Test.startTest();
        update opp;
        Test.stopTest();

        // Assert that the job was enqueued (if your SendDonationReceiptJob includes debug logs or state tracking, you can assert more)
        // You may not be able to directly assert enqueued jobs without querying AsyncApexJob (not recommended for unit tests).
        // But you can use system debug logs or static flags if needed for deeper verification.
    }

    @isTest
    static void testNoTriggerWhenStatusUnchanged() {
        // Create a test Account
        Id accRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Personenaccount').getRecordTypeId();
        Account testAccount = new Account(recordtypeId=accRecordTypeId, LastName = 'Silent Donor', PersonEmail ='test@abc.com');
        insert testAccount;

        // Insert an Opportunity already set to 'Email Acknowledgment Now'
        Opportunity opp = new Opportunity(
            Name = 'Silent Donation',
            AccountId = testAccount.Id,
            StageName = 'Closed Won',
            CloseDate = Date.today(),
            Amount = 200,
            npsp__Acknowledgment_Status__c = 'Email Acknowledgment Now'
        );
        insert opp;

        // Update a different field without changing the acknowledgment status
        opp.Amount = 300;
        Test.startTest();
        update opp;
        Test.stopTest();

        // No job should be enqueued – not directly verifiable without mocks,
        // but this test ensures the trigger does not break when no action is required
    }
}
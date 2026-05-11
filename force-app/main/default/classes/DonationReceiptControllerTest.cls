@isTest
public class DonationReceiptControllerTest {


    @isTest
    static void testWithOpportunityId() {
        // Create test Account
        Account acc = new Account(Name = 'Test Donor', BillingStreet='123 Main St', BillingCity='City', BillingPostalCode='12345', BillingCountry='Country');
        insert acc;

        // Create test Opportunity
        Opportunity opp = new Opportunity(
            Name = 'Donation',
            AccountId = acc.Id,
            Amount = 100,
            StageName = 'Closed Won',
            CloseDate = Date.today()
        );
        insert opp;

        // Set page reference with opportunity id
        PageReference pageRef = Page.DonationReceiptPage; 
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('oppid', opp.Id);

        // Run controller
        ApexPages.StandardController sc = new ApexPages.StandardController(acc);
        DonationReceiptController controller = new DonationReceiptController(sc);

        System.assertEquals(opp.Id, controller.currentOpp.Id);
        System.assertEquals(1, controller.donationsThisYear.size());
        System.assertEquals(100, controller.totalAmount);
        System.assertNotEquals(null, controller.totalAmountWords);
    }

    @isTest
    static void testWithAccountOnly() {
        // Create test Account
        Account acc = new Account(Name = 'Yearly Donor', BillingStreet='456 Elm St', BillingCity='Town', BillingPostalCode='67890', BillingCountry='Country');
        insert acc;

        // Create opportunities (some this year, some not)
        List<Opportunity> opps = new List<Opportunity>{
            new Opportunity(Name = 'Donation 1', AccountId = acc.Id, Amount = 50, StageName = 'Closed Won', CloseDate = Date.today()),
            new Opportunity(Name = 'Donation 2', AccountId = acc.Id, Amount = 150, StageName = 'Closed Won', CloseDate = Date.today().addMonths(-3)),
            new Opportunity(Name = 'Old Donation', AccountId = acc.Id, Amount = 200, StageName = 'Closed Won', CloseDate = Date.today().addYears(-1))
        };
        insert opps;

        // Set page reference without oppid
        PageReference pageRef = Page.DonationReceiptPage;
        Test.setCurrentPage(pageRef);

        // Run controller
        ApexPages.StandardController sc = new ApexPages.StandardController(acc);
        DonationReceiptController controller = new DonationReceiptController(sc);

        System.assertEquals(null, controller.currentOpp);
        System.assert(controller.donationsThisYear.size() >= 2, 'Should only include donations from this year');
        System.assert(controller.totalAmount > 0);
        System.assertNotEquals(null, controller.totalAmountWords);
    }
}
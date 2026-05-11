@IsTest
public with sharing class PayPalIntegrationControllerTest {
    // Mock implementation for PayPal API responses
    private class PayPalHttpMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest request) {
            HttpResponse response = new HttpResponse();
            
            // Simulate the authentication response
            if (request.getEndpoint().contains('/v1/oauth2/token')) {
                response.setStatusCode(200);
                response.setBody('{"access_token": "mock_access_token"}');
            }
            // Simulate the payment creation response
            else if (!request.getEndpoint().contains('/execute') && request.getMethod() == 'POST') {
                response.setStatusCode(201);
                response.setBody('{"links": [{"rel": "approval_url", "href": "https://paypal.com/mock-approval-url"}]}');
            }
            // Simulate the payment execution response
            else if (request.getEndpoint().contains('/execute') && request.getMethod() == 'POST') {
                response.setStatusCode(200);
                response.setBody('{"payer": {"payer_info": {"first_name": "John", "last_name": "Doe", "email": "john.doe@example.com"}}, "transactions": [{"amount": {"total": "100.00"}}]}');
            } else {
                response.setStatusCode(400); // Fallback for unexpected requests
            }
            
            return response;
        }
    }

    @IsTest
    static void testCreatePayment() {
        // Setup the mock
        Test.setMock(HttpCalloutMock.class, new PayPalHttpMock());

        // Call the method
        String approvalUrl = PayPalIntegrationController.createPayment('John Doe', 'john.doe@example.com', 100.00);

        // Assert the returned approval URL
        System.assertNotEquals(null, approvalUrl, 'Approval URL should not be null');
        System.assert(approvalUrl.contains('mock-approval-url'), 'Approval URL should match the mocked value');
    }

    @IsTest
    static void testExecutePayment() {
        // Setup the mock
        Test.setMock(HttpCalloutMock.class, new PayPalHttpMock());

        // Create a mock Campaign record
        Campaign mockCampaign = new Campaign(Name = 'SOLAR-POWERED COMPUTER LITERACY CENTER', ExpectedRevenue = 5000);
        insert mockCampaign;

        // Set up execution context
        Test.startTest();
        PayPalIntegrationController.executePayment('mockPaymentId', 'mockPayerId');
        Test.stopTest();

        // Validate that an Opportunity was created
        Opportunity createdOpportunity = [SELECT Id, Amount, StageName, Account.FirstName, Account.LastName 
                                          FROM Opportunity 
                                          WHERE Name = 'Donation from John Doe' LIMIT 1];

        System.assertEquals('Closed Won', createdOpportunity.StageName, 'The opportunity stage should be Closed Won');
        System.assertEquals(100.00, createdOpportunity.Amount, 'The opportunity amount should match the donation amount');
        System.assertEquals('John', createdOpportunity.Account.FirstName, 'Account first name should match the mock data');
        System.assertEquals('Doe', createdOpportunity.Account.LastName, 'Account last name should match the mock data');
    }

    @IsTest
    static void testGetDonationData() {
        // Create a mock Campaign and Opportunities
        Campaign mockCampaign = new Campaign(Name = 'SOLAR-POWERED COMPUTER LITERACY CENTER', ExpectedRevenue = 5000);
        insert mockCampaign;

        Account mockAccount = new Account(FirstName = 'Jane', LastName = 'Doe', recordtypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId());
        insert mockAccount;

        Opportunity opp1 = new Opportunity(Name = 'Donation 1', Amount = 200, StageName = 'Closed Won', CloseDate = Date.today(), AccountId = mockAccount.Id, CampaignId = mockCampaign.Id);
        Opportunity opp2 = new Opportunity(Name = 'Donation 2', Amount = 300, StageName = 'Closed Won', CloseDate = Date.today(), AccountId = mockAccount.Id, CampaignId = mockCampaign.Id);
        insert new List<Opportunity>{ opp1, opp2 };

        // Call the method
        Map<String, Object> donationData = PayPalIntegrationController.getDonationData();

        // Assert the results
        System.assertEquals(500, (Decimal) donationData.get('totalDonations'), 'Total donations should sum up correctly');
        System.assertEquals(5000, (Decimal) donationData.get('donationGoal'), 'Donation goal should match the mock Campaign value');
        List<Map<String, Object>> topDonors = (List<Map<String, Object>>) donationData.get('topDonors');
        System.assertEquals(2, topDonors.size(), 'There should be 2 top donors');
        System.assertEquals('Jane Doe', topDonors[0].get('Name'), 'Top donor name should match');
    }

    @IsTest
    static void testGetAllDonationData() {
        // Create a mock Campaign and Opportunities
        Campaign mockCampaign = new Campaign(Name = 'SOLAR-POWERED COMPUTER LITERACY CENTER', ExpectedRevenue = 5000);
        insert mockCampaign;

        Account mockAccount = new Account(FirstName = 'Jane', LastName = 'Doe', recordtypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId());
        insert mockAccount;

        Opportunity opp1 = new Opportunity(Name = 'Donation 1', Amount = 200, StageName = 'Closed Won', CloseDate = Date.today(), AccountId = mockAccount.Id, CampaignId = mockCampaign.Id);
        Opportunity opp2 = new Opportunity(Name = 'Donation 2', Amount = 300, StageName = 'Closed Won', CloseDate = Date.today(), AccountId = mockAccount.Id, CampaignId = mockCampaign.Id);
        insert new List<Opportunity>{ opp1, opp2 };

        // // Call the method
        Map<String, Object> donationData = PayPalIntegrationController.getAllDonationData();

        // // Assert the results
        System.assertEquals(500, (Decimal) donationData.get('totalDonations'), 'Total donations should sum up correctly');
        // System.assertEquals(5000, (Decimal) donationData.get('donationGoal'), 'Donation goal should match the mock Campaign value');
        // List<Map<String, Object>> topDonors = (List<Map<String, Object>>) donationData.get('topDonors');
        // System.assertEquals(2, topDonors.size(), 'There should be 2 top donors');
        // System.assertEquals('Jane Doe', topDonors[0].get('Name'), 'Top donor name should match');
    }
}
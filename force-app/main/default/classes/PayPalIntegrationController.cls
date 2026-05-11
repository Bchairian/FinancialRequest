public without sharing class PayPalIntegrationController {
    @AuraEnabled
    public static String createPayment(String name, String email, Decimal amount) {
        try {
            // Step 1: Get Access Token
            // String authEndpoint = 'https://api.sandbox.paypal.com/v1/oauth2/token';
            String authEndpoint = 'https://api.paypal.com/v1/oauth2/token';
            String requestBody = 'grant_type=client_credentials';
            HttpRequest authRequest = new HttpRequest();
            authRequest.setEndpoint(authEndpoint);
            authRequest.setMethod('POST');
            authRequest.setHeader('Authorization', 'Basic ' + EncodingUtil.base64Encode(Blob.valueOf('AWTp87BuurNwMvvMMAYl7KiIpa3BoMToukeoWHcH0IPq_D_gYUFo3KMrv9fvgqlQJevN07Oiu5w3Tpvb:ENQIkBP5lbipGIs5Bds5BsXHBPca5ljMg0DzkXF7c0gW24EeIGCL13o8-yab89ARpyos_yWUOGy8oP-v')));
            // authRequest.setHeader('Authorization', 'Basic ' + EncodingUtil.base64Encode(Blob.valueOf('ARjAC6PBRUB1rDp9KCmTC1-svSciVaIzrT8A9oKWKXb8CN6O7LnEOTHgNFVEpiWtM5Kb8m6Vp0A3-9BE:ELfP_-5cb9KlAexYdEgzT5OjA7qIqpdZVdRkhv82jte6A2iiUW4rRCWo8tpzPhM2Eyoe91p9fPO91jTZ')));
            authRequest.setHeader('Content-Type', 'application/x-www-form-urlencoded');
            authRequest.setBody(requestBody);
            
            Http http = new Http();
            HttpResponse authResponse = http.send(authRequest);
            if (authResponse.getStatusCode() != 200) {
                System.debug('Failed to authenticate with PayPal');
                // throw new Exception('Failed to authenticate with PayPal');
            }
            Map<String, Object> authResponseBody = (Map<String, Object>) JSON.deserializeUntyped(authResponse.getBody());
            String accessToken = (String) authResponseBody.get('access_token');

            // String accessToken = getAccessToken();

            // Step 2: Create Payment
            String paymentEndpoint = 'https://api.paypal.com/v1/payments/payment';
            // String paymentEndpoint = 'https://api.sandbox.paypal.com/v1/payments/payment';
            Map<String, Object> paymentPayload = new Map<String, Object>{
                'intent' => 'sale',
                'payer' => new Map<String, Object>{ 
                    'payment_method' => 'paypal', 
                     'payer_info' => new Map<String, Object>{
                        'email' => email,
                        'first_name' => (name.contains(' ')?name.split(' ')[0]:''),
                        'last_name' => (name.contains(' ')?name.split(' ')[1]: '')
                    }
                },
                'transactions' => new List<Object>{
                    new Map<String, Object>{
                        'amount' => new Map<String, Object>{
                            'total' => amount,
                            'currency' => 'EUR'
                        },
                        'description' => 'Donation'
                    }
                },
                'redirect_urls' => new Map<String, Object>{
                    // 'return_url'  => 'https://innovation-agility-1719-dev-ed.scratch.my.site.com/donationsuccess', 
                    'return_url'  => 'https://saikaelisabethfoundationevself.my.site.com/s/thankyou', 
                    'cancel_url' => 'https://saikaelisabethfoundationevself.my.site.com/s/thankyou'  // Redirect after cancellation
                },
                // 'redirect_urls' => new Map<String, Object>{
                //     // 'return_url'  => 'https://innovation-agility-1719-dev-ed.scratch.my.site.com/donationsuccess', 
                //     'return_url'  => 'https://innovation-agility-1719-dev-ed.scratch.my.site.com/SELF_Vocational_Center_Donation_Site', 
                //     'cancel_url' => 'https://innovation-agility-1719-dev-ed.scratch.my.site.com/SELF_Vocational_Center_Donation_Site'  // Redirect after cancellation
                // },
                'application_context' => new Map<String, Object>{
                    'landing_page' => 'login',
                    'user_action' => 'commit',
                    'locale' => 'en_US' // Forces the PayPal interface to use US English
                }
                // 'redirect_urls' => new Map<String, Object>{
                //     'return_url' => 'https://your-experience-site.com/success', // Redirect after successful payment
                //     'cancel_url' => 'https://your-experience-site.com/cancel'   // Redirect after cancellation
                // }
            };

            HttpRequest paymentRequest = new HttpRequest();
            paymentRequest.setEndpoint(paymentEndpoint);
            paymentRequest.setMethod('POST');
            paymentRequest.setHeader('Authorization', 'Bearer ' + accessToken);
            paymentRequest.setHeader('Content-Type', 'application/json');
            paymentRequest.setBody(JSON.serialize(paymentPayload));

            HttpResponse paymentResponse = http.send(paymentRequest);
            System.debug('paymentResponse : ' + paymentResponse);
            System.debug('paymentResponse body : ' + paymentResponse.getBody());
            

            if (paymentResponse.getStatusCode() != 201) {
                System.debug('Failed to create PayPal payment');
                // throw new Exception('Failed to create PayPal payment');
            }

            Map<String, Object> paymentResponseBody = (Map<String, Object>) JSON.deserializeUntyped(paymentResponse.getBody());
            System.debug('paymentResponseBody keys : ' + paymentResponseBody.keySet());
            System.debug('paymentResponseBody values : ' + paymentResponseBody.values());
            System.debug('Merchant Metadata: ' + paymentResponseBody.get('merchant_metadata'));
            Object linksObj = paymentResponseBody.get('links');
            if (linksObj instanceof List<Object>) {
                List<Object> linksList = (List<Object>) linksObj;
                for (Object linkObj : linksList) {
                    if (linkObj instanceof Map<String, Object>) {
                        Map<String, Object> link = (Map<String, Object>) linkObj;
                        if (link.get('rel') == 'approval_url') {
                            return (String) link.get('href'); // Return approval URL to redirect the user
                        }
                    }
                }
            }

            // List<Map<String, Object>> links = (List<Map<String, Object>>) paymentResponseBody.get('links');
            // for (Map<String, Object> link : links) {
            //     if (link.get('rel') == 'approval_url') {
            //         System.debug('href : ' + link.get('href'));
            //         return (String) link.get('href'); // Return approval URL to redirect the user
            //     }
            // }
            System.debug('Approval URL not found in PayPal response');
            // throw new Exception('Approval URL not found in PayPal response');
            return null;
        } catch (Exception e) {
            System.debug('Error: ' + e.getMessage());
            throw new AuraHandledException('Failed to create payment: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void executePayment(String paymentId, String payerId) {
        try {
            String authEndpoint = 'https://api.paypal.com/v1/oauth2/token';
            // String authEndpoint = 'https://api.sandbox.paypal.com/v1/oauth2/token';
            String requestBody = 'grant_type=client_credentials';
            HttpRequest authRequest = new HttpRequest();
            authRequest.setEndpoint(authEndpoint);
            authRequest.setMethod('POST');
            authRequest.setHeader('Authorization', 'Basic ' + EncodingUtil.base64Encode(Blob.valueOf('AWTp87BuurNwMvvMMAYl7KiIpa3BoMToukeoWHcH0IPq_D_gYUFo3KMrv9fvgqlQJevN07Oiu5w3Tpvb:ENQIkBP5lbipGIs5Bds5BsXHBPca5ljMg0DzkXF7c0gW24EeIGCL13o8-yab89ARpyos_yWUOGy8oP-v')));
            // authRequest.setHeader('Authorization', 'Basic ' + EncodingUtil.base64Encode(Blob.valueOf('ARjAC6PBRUB1rDp9KCmTC1-svSciVaIzrT8A9oKWKXb8CN6O7LnEOTHgNFVEpiWtM5Kb8m6Vp0A3-9BE:ELfP_-5cb9KlAexYdEgzT5OjA7qIqpdZVdRkhv82jte6A2iiUW4rRCWo8tpzPhM2Eyoe91p9fPO91jTZ')));
            authRequest.setHeader('Content-Type', 'application/x-www-form-urlencoded');
            authRequest.setBody(requestBody);
            
            Http http = new Http();
            HttpResponse authResponse = http.send(authRequest);
            if (authResponse.getStatusCode() != 200) {
                System.debug('Failed to authenticate with PayPal');
                // throw new Exception('Failed to authenticate with PayPal');
            }
            Map<String, Object> authResponseBody = (Map<String, Object>) JSON.deserializeUntyped(authResponse.getBody());
            String accessToken = (String) authResponseBody.get('access_token');


            // String accessToken = getAccessToken();

            // Step 2: Execute Payment
            String executeEndpoint = 'https://api.paypal.com/v1/payments/payment/' + paymentId + '/execute';
            // String executeEndpoint = 'https://api.sandbox.paypal.com/v1/payments/payment/' + paymentId + '/execute';
            Map<String, Object> executePayload = new Map<String, Object>{
                'payer_id' => payerId
            };

            HttpRequest executeRequest = new HttpRequest();
            executeRequest.setEndpoint(executeEndpoint);
            executeRequest.setMethod('POST');
            executeRequest.setHeader('Authorization', 'Bearer ' + accessToken);
            executeRequest.setHeader('Content-Type', 'application/json');
            executeRequest.setBody(JSON.serialize(executePayload));

            HttpResponse executeResponse = http.send(executeRequest);
            System.debug('executeResponse getStatusCode : ' + executeResponse.getStatusCode());
            System.debug('executeResponse getBody : ' + executeResponse.getBody());
            if (executeResponse.getStatusCode() != 200) {
                System.debug('Failed to execute PayPal payment');
                // throw new Exception('Failed to execute PayPal payment');
            }
            //return executeResponse.getBody(); // Return the execution details
            Map<String, Object> executeResponseBody = (Map<String, Object>) JSON.deserializeUntyped(executeResponse.getBody());
            System.debug('executeResponseBody keys : ' + executeResponseBody.keySet());
            System.debug('executeResponseBody values : ' + executeResponseBody.values());
            System.debug('Merchant Metadata: ' + executeResponseBody.get('merchant_metadata'));
            Object payer_infoObj = ((Map<String, Object>)executeResponseBody.get('payer')).get('payer_info');
            String firstName=((Map<String, Object>)payer_infoObj).get('first_name').toString();
            String lastName=((Map<String, Object>)payer_infoObj).get('last_name').toString();
            String email=((Map<String, Object>)payer_infoObj).get('email').toString();
            Object transactionlistObj = executeResponseBody.get('transactions');
            Decimal amount=0;
            List<Object> transactionsList = (List<Object>)transactionlistObj;
            for (Object transactionObj : transactionsList) {
                Map<String, Object> singletransaction = (Map<String, Object>) transactionObj;
                amount+= Decimal.valueOf((String)((Map<String, Object>)singletransaction.get('amount')).get('total')); 
            }
            // Create or find the Person Account
            List<Campaign> solarCampaign=[Select Id, ExpectedRevenue from Campaign where name='SOLAR-POWERED COMPUTER LITERACY CENTER'];
            List<Account> existingAccounts = [
                SELECT Id FROM Account
                WHERE lastName = :lastName AND IsPersonAccount = true
            ];
            Account donorAccount;
            System.debug('#'+firstName+'#'+lastName+'#'+email+'#'+amount);
            if (existingAccounts.isEmpty()) {
                donorAccount = new Account(
                    FirstName = firstName,
                    LastName = lastName,
                    PersonEmail = email,
                    RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId()
                );
                insert donorAccount;
            } else {
                donorAccount = existingAccounts[0];
            }

            // Create the Opportunity
            Opportunity donationOpportunity = new Opportunity(
                Name = 'Donation from ' + firstName + ' ' + lastName,
                Amount = amount,
                StageName = 'Closed Won',
                npsp__Acknowledgment_Status__c='To Be Acknowledged',
                CloseDate = Date.today(),
                AccountId = donorAccount.Id,
                CampaignId=(!solarCampaign.isEmpty()? solarCampaign[0].Id : null),
                RecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Donation').getRecordTypeId()
            );
            insert donationOpportunity;
        } catch (Exception e) {
            System.debug('Error: ' + e.getMessage());
            throw new AuraHandledException('Failed to execute payment: ' + e.getMessage());
        }
    }
    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getDonationData() {
        // Sample logic for retrieving donations data
         List<Campaign> solarCampaign=[Select Id, ExpectedRevenue from Campaign where name='SOLAR-POWERED COMPUTER LITERACY CENTER'];
        Decimal totalDonations = 0; // Replace with actual query logic
        Decimal donationGoal = (!solarCampaign.isEmpty()? solarCampaign[0].ExpectedRevenue : null); // Replace with actual goal logic
        List<Opportunity> donationList=new List<Opportunity>();
        for(Opportunity opp: [Select Id,Amount,Account.FirstName,Account.LastName,Account.PersonEmail from Opportunity where recordtype.developername='Donation' and StageName='Closed Won' and CampaignId=:solarCampaign[0].Id Order by Amount desc]){
            totalDonations+=opp.Amount;
            donationList.add(opp);
        }
        List<Map<String, Object>> topDonors=new List<Map<String, Object>>();
        if(donationList!=null && donationList.size()>4){
            topDonors = new List<Map<String, Object>> {
                new Map<String, Object>{ 'Id' => donationList[0].Id, 'Name' => donationList[0].Account.FirstName+' '+donationList[0].Account.LastName, 'Amount' => donationList[0].Amount },
                new Map<String, Object>{ 'Id' => donationList[1].Id, 'Name' => donationList[1].Account.FirstName+' '+donationList[1].Account.LastName, 'Amount' => donationList[1].Amount },
                new Map<String, Object>{ 'Id' => donationList[2].Id, 'Name' => donationList[2].Account.FirstName+' '+donationList[2].Account.LastName, 'Amount' => donationList[2].Amount },
                new Map<String, Object>{ 'Id' => donationList[3].Id, 'Name' => donationList[3].Account.FirstName+' '+donationList[3].Account.LastName, 'Amount' => donationList[3].Amount },
                new Map<String, Object>{ 'Id' => donationList[4].Id, 'Name' => donationList[4].Account.FirstName+' '+donationList[4].Account.LastName, 'Amount' => donationList[4].Amount }
                
            };
        }
        else if(donationList!=null && donationList.size()>3){
          topDonors = new List<Map<String, Object>> {
            new Map<String, Object>{ 'Id' => donationList[0].Id, 'Name' => donationList[0].Account.FirstName+' '+donationList[0].Account.LastName, 'Amount' => donationList[0].Amount },
            new Map<String, Object>{ 'Id' => donationList[1].Id, 'Name' => donationList[1].Account.FirstName+' '+donationList[1].Account.LastName, 'Amount' => donationList[1].Amount },
            new Map<String, Object>{ 'Id' => donationList[2].Id, 'Name' => donationList[2].Account.FirstName+' '+donationList[2].Account.LastName, 'Amount' => donationList[2].Amount },
            new Map<String, Object>{ 'Id' => donationList[3].Id, 'Name' => donationList[3].Account.FirstName+' '+donationList[3].Account.LastName, 'Amount' => donationList[3].Amount }
            };
        }
        else if(donationList!=null && donationList.size()>2){
            topDonors = new List<Map<String, Object>> {
                new Map<String, Object>{ 'Id' => donationList[0].Id, 'Name' => donationList[0].Account.FirstName+' '+donationList[0].Account.LastName, 'Amount' => donationList[0].Amount },
                new Map<String, Object>{ 'Id' => donationList[1].Id, 'Name' => donationList[1].Account.FirstName+' '+donationList[1].Account.LastName, 'Amount' => donationList[1].Amount },
                new Map<String, Object>{ 'Id' => donationList[2].Id, 'Name' => donationList[2].Account.FirstName+' '+donationList[2].Account.LastName, 'Amount' => donationList[2].Amount }
            };
        }
        else if(donationList!=null && donationList.size()>1){
            topDonors = new List<Map<String, Object>> {
                new Map<String, Object>{ 'Id' => donationList[0].Id, 'Name' => donationList[0].Account.FirstName+' '+donationList[0].Account.LastName, 'Amount' => donationList[0].Amount },
                new Map<String, Object>{ 'Id' => donationList[1].Id, 'Name' => donationList[1].Account.FirstName+' '+donationList[1].Account.LastName, 'Amount' => donationList[1].Amount }
            };
        }
        else if(donationList!=null && donationList.size()>0){
            topDonors = new List<Map<String, Object>> {
                new Map<String, Object>{ 'Id' => donationList[0].Id, 'Name' => donationList[0].Account.FirstName+' '+donationList[0].Account.LastName, 'Amount' => donationList[0].Amount }
            };
        }
        return new Map<String, Object>{
            'totalDonations' => totalDonations,
            'donationGoal' => donationGoal,
            'topDonors' => topDonors
        };
    }

    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getAllDonationData() {
        // Retrieve the campaign for the donations
        Campaign solarCampaign = [SELECT Id, ExpectedRevenue FROM Campaign WHERE Name = 'SOLAR-POWERED COMPUTER LITERACY CENTER' LIMIT 1];

        // Initialize variables
        Decimal totalDonations = 0;
        Decimal donationGoal = solarCampaign != null ? solarCampaign.ExpectedRevenue : null;

        // Query all donations
        List<Opportunity> donations = [
            SELECT Id, Amount, AccountId, Account.FirstName, Account.LastName, Account.PersonEmail
            FROM Opportunity
            WHERE RecordType.DeveloperName = 'Donation' AND StageName = 'Closed Won' AND CampaignId = :solarCampaign.Id
            ORDER BY CloseDate DESC
        ];

        // Aggregate donations by account
        Map<Id, Map<String, Object>> donorMap = new Map<Id, Map<String, Object>>();
        for (Opportunity opp : donations) {
            if (!donorMap.containsKey(opp.AccountId)) {
                String donorName = (opp.Account.FirstName != null ? opp.Account.FirstName + ' ' : '') +
                                (opp.Account.LastName != null ? opp.Account.LastName : 'Anonymous');
                donorMap.put(opp.AccountId, new Map<String, Object>{
                    'Id' => opp.AccountId,
                    'Name' => donorName,
                    'Amount' => opp.Amount
                });
            } else {
                donorMap.get(opp.AccountId).put('Amount',
                    (Decimal) donorMap.get(opp.AccountId).get('Amount') + opp.Amount
                );
            }
            totalDonations += opp.Amount;
        }

        // Prepare top donors (sorted by amount descending)
        List<Map<String, Object>> topDonors = new List<Map<String, Object>>(donorMap.values());
        topDonors.sort(new DonorComparator());

        // Handle top donors manually without subList
        List<Map<String, Object>> limitedTopDonors = new List<Map<String, Object>>();
        for (Integer i = 0; i < Math.min(5, topDonors.size()); i++) {
            limitedTopDonors.add(topDonors[i]);
        }

        // Return results
        return new Map<String, Object>{
            'totalDonations' => totalDonations,
            'donationGoal' => donationGoal,
            'allDonors' => donorMap.values(),
            'topDonors' => limitedTopDonors
        };
    }

    public class DonorComparator implements System.Comparator<Map<String, Object>> {
        public Integer compare(Map<String, Object> donor1, Map<String, Object> donor2) {
            Decimal amount1 = (Decimal) donor1.get('Amount');
            Decimal amount2 = (Decimal) donor2.get('Amount');

            // Compare in descending order of amounts
            if (amount1 > amount2) {
                return -1; // Descending order
            } else if (amount1 < amount2) {
                return 1;
            }
            return 0; // Equal amounts
        }
    }

}
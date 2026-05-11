public class DonationReceiptController {
    public Account account { get; set; }
    public Opportunity currentOpp { get; set; }
    public List<Opportunity> donationsThisYear { get; set; }
    public Decimal totalAmount { get; set; }
    public String totalAmountWords { get; set; }
    public String year { get; set; }
    public Date todayDate { get; set; }
    public Date taxIdValidFrom { get; set; }

    public DonationReceiptController(ApexPages.StandardController stdController) {
        // Get the Account from the standard controller
        this.account = (Account)stdController.getRecord();

        // Initialize date range
        todayDate = Date.today();
        if(!Test.isRunningTest()){
            Saika_Setting__c settings = Saika_Setting__c.getOrgDefaults();
            taxIdValidFrom = settings.Valid_From__c;
        }
        year = String.valueOf(todayDate.year());
        Date startOfYear = Date.newInstance(todayDate.year(), 1, 1);
        Date endOfYear = Date.newInstance(todayDate.year(), 12, 31);

        // Get Opportunity Id from URL parameter (if passed)
        String oppId = ApexPages.currentPage().getParameters().get('oppid');

        if (oppId != null) {
            currentOpp = [
                SELECT Id, Amount, CloseDate, AccountId
                FROM Opportunity
                WHERE Id = :oppId
                LIMIT 1
            ];

            // Re-query Account if needed (in case Account fields aren't pre-fetched)
            account = [
                SELECT Name, BillingStreet, BillingCity, BillingPostalCode, BillingCountry
                FROM Account
                WHERE Id = :currentOpp.AccountId
            ];

            donationsThisYear = new List<Opportunity>{ currentOpp };
            totalAmount = currentOpp.Amount != null ? currentOpp.Amount : 0;
        } else {
            // Full year donation summary for this Account
            account = [
                SELECT Name, BillingStreet, BillingCity, BillingPostalCode, BillingCountry
                FROM Account
                WHERE Id = :account.Id
            ];

            donationsThisYear = [
                SELECT Id, Name, CloseDate, Amount
                FROM Opportunity
                WHERE AccountId = :account.Id
                AND CloseDate >= :startOfYear
                AND CloseDate <= :endOfYear
                AND StageName = 'Closed Won'
                AND Amount != null
                ORDER BY CloseDate ASC
            ];

            totalAmount = 0;
            for (Opportunity o : donationsThisYear) {
                totalAmount += o.Amount;
            }
        }
        /*HttpResponse response= NumberToWordsService.convertNumberToWords(totalAmount);
        String strValue='';
        if (response!=null && response.getStatusCode() == 200) {
            strValue = response.getBody();
        } else {
            strValue= String.valueOf(totalAmount) + ' (Fehler bei Umwandlung)';
        }*/
        totalAmountWords = GermanNumberToWords.numberToWord(totalAmount);
    }
}
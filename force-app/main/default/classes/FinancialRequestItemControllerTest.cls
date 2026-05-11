@isTest
public class FinancialRequestItemControllerTest {
    
    @testSetup
    static void createTestData() {
            ExpenseLocation__c location = new ExpenseLocation__c(
            Name = 'Test Location',
            Active__c = true
         );
        insert location;
            pmdm__Program__c program = new pmdm__Program__c(
            Name = 'Test Program',
            pmdm__Status__c = 'Active'
        );
        insert program;
            ExpenseItem__c expense = new ExpenseItem__c(
            Name = 'Test Expense'
        );
        insert expense;
       		Financial_Request__c request = new Financial_Request__c(
            Name = 'Test Request'
        );
        insert request;
    }
        
    @isTest
    static void testGetLocations() {
        Test.startTest();
        List<ExpenseLocation__c> locations = FinancialRequestItemController.getLocations();
        Test.stopTest();
        
        System.assert(locations.size() > 0);
    }
        
    @isTest
    static void testGetPrograms() {
        Test.startTest();
        List<pmdm__Program__c> programs = FinancialRequestItemController.getPrograms();
        Test.stopTest();
        
        System.assert(programs.size() > 0);
    }
        
    @isTest
    static void testGetExpenseItems() {
        Test.startTest();
        List<ExpenseItem__c> items = FinancialRequestItemController.getExpenseItems();
        Test.stopTest();
        
        System.assert(items.size() > 0);
    }
        
    @isTest
    static void testSaveAndGetRequestItems() {
        
        Financial_Request__c request = [SELECT Id FROM Financial_Request__c LIMIT 1];
        ExpenseLocation__c location = [SELECT Id FROM ExpenseLocation__c LIMIT 1];
        pmdm__Program__c program = [SELECT Id FROM pmdm__Program__c LIMIT 1];
        ExpenseItem__c expense = [SELECT Id FROM ExpenseItem__c LIMIT 1];
        
        List<FinancialRequestItemController.ItemWrapper> wrapperList = 
            new List<FinancialRequestItemController.ItemWrapper>();
        
        FinancialRequestItemController.ItemWrapper wrapper = 
            new FinancialRequestItemController.ItemWrapper();
        
        wrapper.expenseId = expense.Id;
        wrapper.amount = 100;
        wrapper.description = 'Test description';
        
        wrapperList.add(wrapper);
        
        String jsonData = JSON.serialize(wrapperList);
        
        Test.startTest();
        
        FinancialRequestItemController.saveRequestItems(
            request.Id,
            location.Id,
            program.Id,
            jsonData
        );
        
        List<Financial_Request_Item__c> items =
            FinancialRequestItemController.getRequestItems(request.Id);
        
        Test.stopTest();
        
        System.assert(items.size() > 0);
        System.assertEquals(100, items[0].Amount__c);
    }
    
    @isTest
    static void testDeleteRequestItem() {
        
        Financial_Request__c request = [SELECT Id FROM Financial_Request__c LIMIT 1];
        ExpenseItem__c expense = [SELECT Id FROM ExpenseItem__c LIMIT 1];
        
        Financial_Request_Item__c item = new Financial_Request_Item__c(
            Request__c = request.Id,
            Expense__c = expense.Id,
            Amount__c = 50,
            Description__c = 'Delete test'
        );
        insert item;
        
        Test.startTest();
        FinancialRequestItemController.deleteRequestItem(item.Id);
        Test.stopTest();
        
        List<Financial_Request_Item__c> deletedItems = 
            [SELECT Id FROM Financial_Request_Item__c WHERE Id = :item.Id];
        
        System.assertEquals(0, deletedItems.size());
    }
}
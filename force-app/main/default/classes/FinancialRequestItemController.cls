public with sharing class FinancialRequestItemController {
    
    @AuraEnabled(cacheable=false)
    public static List<ExpenseLocation__c> getLocations() {
        return [SELECT Id, Name FROM ExpenseLocation__c WHERE Active__c = true ORDER BY Name];
    } 
    
    @AuraEnabled(cacheable=false)
    public static List<pmdm__Program__c> getPrograms() {
        return [SELECT Id, Name FROM pmdm__Program__c WHERE pmdm__Status__c = 'Active' ORDER BY Name];
    }
    
    @AuraEnabled(cacheable=false)
    public static List<ExpenseItem__c> getExpenseItems() {
        return [SELECT Id, Name FROM ExpenseItem__c ORDER BY Name];
    }
    
    @AuraEnabled
    public static List<Financial_Request_Item__c> saveRequestItems(String requestId, String locationId, String programId, String itemsJson) {
        List<ItemWrapper> items = (List<ItemWrapper>) JSON.deserialize(itemsJson, List<ItemWrapper>.class);
        List<Financial_Request_Item__c> requestItems = new List<Financial_Request_Item__c>();
        
        for (ItemWrapper item : items) {
            Financial_Request_Item__c requestItem = new Financial_Request_Item__c();
            requestItem.Request__c = requestId;
            requestItem.Location__c = String.isNotBlank(locationId) ? locationId : null;
            requestItem.Program__c = String.isNotBlank(programId) ? programId : null;
            requestItem.Expense__c = item.expenseId;
            requestItem.Amount__c = item.amount;
            requestItem.Description__c = item.description;
            requestItems.add(requestItem);
        }
        
        if (!requestItems.isEmpty()) {
            insert requestItems;
        }
        
        return requestItems;
    }
    
    public class ItemWrapper {
        public String expenseId;
        public Decimal amount;
        public String description;
    }
    
    @AuraEnabled(cacheable=false)
    public static List<Financial_Request_Item__c> getRequestItems(String requestId) {
        return [
            SELECT Id, Name, Amount__c, Description__c, 
                   Location__c, Location__r.Name,
                   Program__c, Program__r.Name,
                   Expense__c, Expense__r.Name
            FROM Financial_Request_Item__c 
            WHERE Request__c = :requestId
            ORDER BY Location__r.Name NULLS LAST, Program__r.Name NULLS LAST, Name
        ];
    }
    
    @AuraEnabled
    public static void deleteRequestItem(String itemId) {
        Financial_Request_Item__c item = [SELECT Id FROM Financial_Request_Item__c WHERE Id = :itemId LIMIT 1];
        delete item;
    }
}
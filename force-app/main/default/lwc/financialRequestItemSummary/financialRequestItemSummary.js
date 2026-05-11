import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import { RefreshEvent } from 'lightning/refresh';
import { deleteRecord } from 'lightning/uiRecordApi';
import getRequestItems from '@salesforce/apex/FinancialRequestItemController.getRequestItems';

export default class FinancialRequestItemSummary extends NavigationMixin(LightningElement) {
    @api recordId;

    @track groupedData = [];
    @track isLoading = false;
    @track hasData = false;
    @track grandTotal = 0;

    // Delete confirmation modal
    @track showDeleteModal = false;
    @track itemToDelete = null;
    @track isDeleting = false;

    connectedCallback() {
        this.loadData();
    }

    @api
    async loadData() {
        console.log(' Summary loadData CALLED');

        this.isLoading = true;
        try {
            const items = await getRequestItems({ requestId: this.recordId });
            this.processItems(items);
        } finally {
            this.isLoading = false;
        }
    }

    processItems(items) {
        if (!items || items.length === 0) {
            this.groupedData = [];
            this.hasData = false;
            this.grandTotal = 0;
            return;
        }

        this.hasData = true;
        const groupMap = new Map();
        let total = 0;

        items.forEach(item => {
            // Determine group key and name
            let groupKey, groupName, groupType;

            if (item.Location__c) {
                groupKey = 'LOC_' + item.Location__c;
                groupName = item.Location__r?.Name || 'Unknown Location';
                groupType = 'location';
            } else if (item.Program__c) {
                groupKey = 'PRG_' + item.Program__c;
                groupName = item.Program__r?.Name || 'Unknown Program';
                groupType = 'program';
            } else {
                groupKey = 'UNGROUPED';
                groupName = 'Other Items';
                groupType = 'other';
            }

            if (!groupMap.has(groupKey)) {
                groupMap.set(groupKey, {
                    key: groupKey,
                    name: groupName,
                    type: groupType,
                    isLocation: groupType === 'location',
                    isProgram: groupType === 'program',
                    items: [],
                    subtotal: 0
                });
            }

            const group = groupMap.get(groupKey);
            const amount = item.Amount__c || 0;

            group.items.push({
                id: item.Id,
                name: item.Name,
                description: item.Description__c || '-',
                expenseName: item.Expense__r?.Name || '-',
                amount: amount
            });

            group.subtotal += amount;
            total += amount;
        });

        // Convert map to array and add sequence numbers
        this.groupedData = Array.from(groupMap.values()).map(group => {
            let seq = 0;
            return {
                ...group,
                items: group.items.map(item => ({
                    ...item,
                    sequence: String(++seq).padStart(2, '0')
                }))
            };
        });

        this.grandTotal = total;
    }

    handleRefresh() {
        this.loadData();
    }

    handleEdit(event) {
        const itemId = event.currentTarget.dataset.id;

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: itemId,
                objectApiName: 'Financial_Request_Item__c',
                actionName: 'edit'
            }
        });
    }

    handleDeleteClick(event) {
        const itemId = event.currentTarget.dataset.id;
        const itemName = event.currentTarget.dataset.name;

        this.itemToDelete = {
            id: itemId,
            name: itemName
        };
        this.showDeleteModal = true;
    }

    closeDeleteModal() {
        this.showDeleteModal = false;
        this.itemToDelete = null;
    }

    async confirmDelete() {
        if (!this.itemToDelete) return;

        this.isDeleting = true;
        try {
            await deleteRecord(this.itemToDelete.id);
            this.showToast('Success', 'Item deleted successfully', 'success');
            this.closeDeleteModal();
            this.loadData();
            this.dispatchEvent(new RefreshEvent());
        } catch (error) {
            this.showToast('Error', 'Error deleting item: ' + this.reduceErrors(error), 'error');
        } finally {
            this.isDeleting = false;
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        }));
    }

    reduceErrors(errors) {
        if (!Array.isArray(errors)) {
            errors = [errors];
        }
        return errors
            .filter(error => !!error)
            .map(error => {
                if (typeof error === 'string') {
                    return error;
                }
                if (error.body && error.body.message) {
                    return error.body.message;
                }
                if (error.message) {
                    return error.message;
                }
                return JSON.stringify(error);
            })
            .join(', ');
    }
}
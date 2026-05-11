import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import { RefreshEvent } from 'lightning/refresh';
import getLocations from '@salesforce/apex/FinancialRequestItemController.getLocations';
import getPrograms from '@salesforce/apex/FinancialRequestItemController.getPrograms';
import getExpenseItems from '@salesforce/apex/FinancialRequestItemController.getExpenseItems';
import saveRequestItems from '@salesforce/apex/FinancialRequestItemController.saveRequestItems';

export default class FinancialRequestItemCapture extends NavigationMixin(LightningElement) {
    @api recordId;

    @track expenseRows = [];
    @track selectedLocation = '';
    @track selectedProgram = '';
    @track selectionType = 'location'; // 'location' or 'program'
    @track isLoading = false;
    @track isModalOpen = false;
    @track isSaving = false;

    locationOptions = [];
    programOptions = [];
    expenseOptions = [];
    allExpenseOptions = []; // Store all options for filtering

    rowIdCounter = 0;

    // Selection type options for radio group
    get selectionTypeOptions() {
        return [
            { label: 'Location', value: 'location' },
            { label: 'Program', value: 'program' }
        ];
    }

    get isLocationSelected() {
        return this.selectionType === 'location';
    }

    get isProgramSelected() {
        return this.selectionType === 'program';
    }

    connectedCallback() {
        this.loadInitialData();
    }

    async loadInitialData() {
        this.isLoading = true;
        try {
            await Promise.all([
                this.fetchLocations(),
                this.fetchPrograms(),
                this.fetchExpenseItems()
            ]);
        } catch (error) {
            this.showToast('Error', 'Error loading data: ' + this.reduceErrors(error), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    async fetchLocations() {
        try {
            const data = await getLocations();
            this.locationOptions = data.map(loc => ({
                label: loc.Name,
                value: loc.Id
            }));
        } catch (error) {
            this.showToast('Error', 'Error loading locations: ' + this.reduceErrors(error), 'error');
        }
    }

    async fetchPrograms() {
        try {
            const data = await getPrograms();
            this.programOptions = data.map(prog => ({
                label: prog.Name,
                value: prog.Id
            }));
        } catch (error) {
            this.showToast('Error', 'Error loading programs: ' + this.reduceErrors(error), 'error');
        }
    }

    async fetchExpenseItems() {
        try {
            const data = await getExpenseItems();
            // Data is already sorted from server (ORDER BY Name)
            const options = data.map(item => ({
                label: item.Name,
                value: item.Id
            }));
            this.allExpenseOptions = options;
            this.expenseOptions = options;
        } catch (error) {
            this.showToast('Error', 'Error loading expense items: ' + this.reduceErrors(error), 'error');
        }
    }

    // Refresh button handlers
    async handleRefreshLocations() {
        this.isLoading = true;
        try {
            await this.fetchLocations();
            this.showToast('Success', 'Locations refreshed successfully', 'success');
        } finally {
            this.isLoading = false;
        }
    }

    async handleRefreshPrograms() {
        this.isLoading = true;
        try {
            await this.fetchPrograms();
            this.showToast('Success', 'Programs refreshed successfully', 'success');
        } finally {
            this.isLoading = false;
        }
    }

    get expenseRowsWithIndex() {
        return this.expenseRows.map((row, index) => ({
            ...row,
            rowNumber: index + 1,
            // Get filtered options for this row based on search term
            filteredOptions: this.getFilteredExpenseOptions(row.searchTerm || ''),
            showDropdown: row.showDropdown || false,
            displayValue: this.getExpenseDisplayValue(row.expenseId),
            dropdownStyle: row.dropdownStyle || ''
        }));
    }

    getFilteredExpenseOptions(searchTerm) {
        if (!searchTerm) {
            return this.allExpenseOptions;
        }
        const term = searchTerm.toLowerCase();
        return this.allExpenseOptions.filter(option =>
            option.label.toLowerCase().includes(term)
        );
    }

    getExpenseDisplayValue(expenseId) {
        if (!expenseId) return '';
        const option = this.allExpenseOptions.find(opt => opt.value === expenseId);
        return option ? option.label : '';
    }

    get totalAmount() {
        return this.expenseRows.reduce((total, row) => {
            return total + (parseFloat(row.amount) || 0);
        }, 0);
    }

    get isSaveDisabled() {
        if (this.expenseRows.length === 0) {
            return true;
        }
        return this.expenseRows.some(row => !row.expenseId || !row.amount);
    }

    // Modal handlers
    async openModal() {
        this.isModalOpen = true;
        this.isLoading = true;

        // Refresh data when dialog opens
        try {
            await Promise.all([
                this.fetchLocations(),
                this.fetchPrograms(),
                this.fetchExpenseItems()
            ]);
        } catch (error) {
            this.showToast('Error', 'Error loading data: ' + this.reduceErrors(error), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    closeModal() {
        if (this.isSaving) {
            return; // Don't close while saving
        }
        this.resetForm();
        this.isModalOpen = false;
    }

    // New Location handler
    handleNewLocation() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'ExpenseLocation__c',
                actionName: 'new'
            },
            state: {
                nooverride: '1',
                navigationLocation: 'RELATED_LIST'

            }
        });
    }

    // New Program handler
    handleNewProgram() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'pmdm__Program__c',
                actionName: 'new'
            },
            state: {
                nooverride: '1',
                navigationLocation: 'RELATED_LIST'

            }
        });
    }

    handleSelectionTypeChange(event) {
        this.selectionType = event.detail.value;
        // Clear the other selection when switching
        if (this.selectionType === 'location') {
            this.selectedProgram = '';
        } else {
            this.selectedLocation = '';
        }
    }

    handleLocationChange(event) {
        this.selectedLocation = event.detail.value;
    }

    handleProgramChange(event) {
        this.selectedProgram = event.detail.value;
    }

    handleAddRow() {
        let hasError = false;

        this.expenseRows = this.expenseRows.map(row => {
            if (this.isActivityCost(row.expenseId) && (!row.description || row.description.trim() === '')) {
                hasError = true;
                return { ...row, showDescriptionHint: true }; // ✅ show hint
            }
            return { ...row, showDescriptionHint: false };
        });

        if (hasError) {
            this.validateDescriptionFieldsUI(); // keep your red error
            return;
        }

        this.rowIdCounter++;
        const newRowId = this.rowIdCounter;

        this.expenseRows = [...this.expenseRows, {
            id: newRowId,
            expenseId: '',
            amount: null,
            description: '',
            searchTerm: '',
            showDropdown: false,
            showDescriptionHint: false
        }];
    }

    scrollToNewRow(rowId) {
        const container = this.template.querySelector('[data-id="expense-container"]');
        const newRow = this.template.querySelector(`[data-row-key="${rowId}"]`);

        if (container && newRow) {
            newRow.scrollIntoView({ behavior: 'smooth', block: 'center' });

            // Focus on the expense search input in the new row
            const searchInput = newRow.querySelector('.expense-search-input');
            if (searchInput) {
                searchInput.focus();
            }
        }
    }

    // Expense search handlers
    handleExpenseSearchFocus(event) {
        const rowId = parseInt(event.target.dataset.rowId, 10);
        const inputElement = event.target;

        // Calculate dropdown position based on input element's position
        const rect = inputElement.getBoundingClientRect();
        const dropdownStyle = `top: ${rect.bottom}px; left: ${rect.left}px; width: ${rect.width}px;`;

        this.expenseRows = this.expenseRows.map(row => ({
            ...row,
            showDropdown: row.id === rowId,
            dropdownStyle: row.id === rowId ? dropdownStyle : ''
        }));
    }

    handleExpenseSearchBlur(event) {
        const rowId = parseInt(event.target.dataset.rowId, 10);
        // Delay hiding dropdown to allow click on option
        setTimeout(() => {
            this.expenseRows = this.expenseRows.map(row => {
                if (row.id === rowId) {
                    return { ...row, showDropdown: false, dropdownStyle: '' };
                }
                return row;
            });
        }, 200);
    }

    handleExpenseSearchInput(event) {
        const rowId = parseInt(event.target.dataset.rowId, 10);
        const searchTerm = event.target.value;
        const inputElement = event.target;

        // Recalculate dropdown position
        const rect = inputElement.getBoundingClientRect();
        const dropdownStyle = `top: ${rect.bottom}px; left: ${rect.left}px; width: ${rect.width}px;`;

        this.expenseRows = this.expenseRows.map(row => {
            if (row.id === rowId) {
                return {
                    ...row,
                    searchTerm: searchTerm,
                    dropdownStyle: dropdownStyle,
                    expenseId: row.expenseId,
                    showDropdown: searchTerm.length > 0
                };
            }
            return row;
        });
    }

    handleExpenseOptionSelect(event) {
        const rowId = parseInt(event.currentTarget.dataset.rowId, 10);
        const optionValue = event.currentTarget.dataset.value;
        const optionLabel = event.currentTarget.dataset.label;

        this.expenseRows = this.expenseRows.map(row => {
            if (row.id === rowId) {
                return {
                    ...row,
                    expenseId: optionValue,
                    searchTerm: optionLabel,
                    showDropdown: false,
                    filteredOptions: [],
                    showDescriptionHint: false
                };
            }
            return row;
        });


    }

    handleExpenseChange(event) {
        const rowId = parseInt(event.target.dataset.rowId, 10);
        this.expenseRows = this.expenseRows.map(row => {
            if (row.id === rowId) {
                return { ...row, expenseId: event.detail.value };
            }
            return row;
        });
    }

    handleAmountChange(event) {
        const rowId = parseInt(event.target.dataset.rowId, 10);
        this.expenseRows = this.expenseRows.map(row => {
            if (row.id === rowId) {
                return { ...row, amount: event.detail.value };
            }
            return row;
        });
    }

    handleDescriptionChange(event) {
        const rowId = event.target.dataset.rowId;

        if (!rowId) return; // ✅ prevent crash

        const value = event.target.value;

        this.expenseRows = this.expenseRows.map(row => {
            if (row.id === parseInt(rowId, 10)) {
                return {
                    ...row,
                    description: value,
                    showDescriptionHint: false
                };
            }
            return row;
        });
        this.validateDescriptionField(event.target, rowId, value);
    }

    validateDescriptionField(inputElement, rowId, value) {
        const row = this.expenseRows.find(r => r.id === rowId);

        if (row && this.isActivityCost(row.expenseId)) {
            if (!value || value.trim() === '') {
                inputElement.setCustomValidity('Complete this field');
            } else {
                inputElement.setCustomValidity('');
            }
        } else {
            inputElement.setCustomValidity('');
        }

        inputElement.reportValidity();
    }

    handleRemoveRow(event) {
        const rowId = parseInt(event.target.dataset.rowId, 10);
        this.expenseRows = this.expenseRows.filter(row => row.id !== rowId);
    }

    resetForm() {
        this.expenseRows = [];
        this.selectedLocation = '';
        this.selectedProgram = '';
        this.selectionType = 'location';
        this.rowIdCounter = 0;
    }

    async handleSave() {
        if (!this.validateForm()) {
            return;
        }

        this.isSaving = true;
        this.isLoading = true;

        try {
            const itemsToSave = this.expenseRows.map(row => ({
                expenseId: row.expenseId,
                amount: parseFloat(row.amount),
                description: row.description || ''
            }));

            await saveRequestItems({
                requestId: this.recordId,
                locationId: this.selectedLocation,
                programId: this.selectedProgram,
                itemsJson: JSON.stringify(itemsToSave)
            });

            this.showToast('Success', 'Financial Request Items saved successfully!', 'success');
            this.resetForm();
            this.isModalOpen = false;

            //  Dispatch custom event to notify summary component
            this.dispatchEvent(new CustomEvent('itemsaved', {
                bubbles: true,
                composed: true
            }));

        } catch (error) {
            // Show error but don't close the dialog
            this.showToast('Error', 'Error saving records: ' + this.reduceErrors(error), 'error');
        } finally {
            this.isSaving = false;
            this.isLoading = false;
        }
    }

    validateForm() {
        // Validate standard inputs
        const allValid = [...this.template.querySelectorAll('lightning-input, lightning-combobox, lightning-textarea')]
            .reduce((validSoFar, inputCmp) => {
                inputCmp.reportValidity();
                return validSoFar && inputCmp.checkValidity();
            }, true);

        if (!allValid) {
            this.showToast('Error', 'Please fill all required fields', 'error');
            return false;
        }

        // Validate location or program selection based on type
        if (this.selectionType === 'location' && !this.selectedLocation) {
            this.showToast('Error', 'Please select a Location', 'error');
            return false;
        }
        if (this.selectionType === 'program' && !this.selectedProgram) {
            this.showToast('Error', 'Please select a Program', 'error');
            return false;
        }

        if (this.expenseRows.length === 0) {
            this.showToast('Error', 'Please add at least one expense item', 'error');
            return false;
        }

        // Validate expense items are selected
        const missingExpense = this.expenseRows.some(row => !row.expenseId);
        if (missingExpense) {
            this.showToast('Error', 'Please select an expense item for all rows', 'error');
            return false;
        }

        // Validate amounts are entered
        const missingAmount = this.expenseRows.some(row => !row.amount || row.amount <= 0);
        if (missingAmount) {
            this.showToast('Error', 'Please enter a valid amount for all expense items', 'error');
            return false;
        }

        // Check for duplicate expense items
        const expenseIds = this.expenseRows.map(row => row.expenseId);
        const uniqueExpenseIds = new Set(expenseIds);
        if (expenseIds.length !== uniqueExpenseIds.size) {
            this.showToast('Warning', 'Duplicate expense items detected. Please review before saving.', 'warning');
        }

        // Validate description ONLY for Activity Implementation Cost
        const missingDescription = this.expenseRows.some(row =>
            this.isActivityCost(row.expenseId) && (!row.description || row.description.trim() === '')
        );

        if (missingDescription) {
            this.showToast(
                'Error',
                'Description is required for Activity Implementation Cost',
                'error'
            );
            return false;
        }


        return true;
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

    isActivityCost(expenseId) {
        const option = this.allExpenseOptions.find(opt => opt.value === expenseId);
        return option && option.label && option.label.toLowerCase().includes('activity implementation');
    }

    validateDescriptionFieldsUI() {
        let isValid = true;

        const inputs = this.template.querySelectorAll('[data-field="description"]');

        inputs.forEach(input => {
            const rowId = input.dataset.rowId;

            //  SAFETY CHECK
            if (!rowId) return;

            const row = this.expenseRows.find(r => r.id === parseInt(rowId, 10));

            // SAFETY CHECK
            if (!row) return;

            if (this.isActivityCost(row.expenseId)) {
                if (!row.description || row.description.trim() === '') {
                    input.setCustomValidity('Complete this field');
                    isValid = false;
                } else {
                    input.setCustomValidity('');
                }
            } else {
                input.setCustomValidity('');
            }

            input.reportValidity();
        });

        return isValid;
    }





}






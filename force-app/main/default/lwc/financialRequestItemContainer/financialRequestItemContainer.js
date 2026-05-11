import { LightningElement, api } from 'lwc';

export default class FinancialRequestItemContainer extends LightningElement {
    @api recordId;

    handleItemsSaved() {
        console.log(' EVENT RECEIVED IN CONTAINER');

        // Delay slightly to ensure DOM is ready
        setTimeout(() => {
            const summaryCmp = this.template.querySelector('c-financial-request-item-summary');

            if (summaryCmp) {
                console.log(' SUMMARY FOUND → REFRESHING');
                summaryCmp.loadData();
            } else {
                console.error(' SUMMARY NOT FOUND');
            }
        }, 100);
    }
}
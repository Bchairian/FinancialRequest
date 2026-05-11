import { LightningElement, track , wire} from 'lwc';
import createPayment from '@salesforce/apex/PayPalIntegrationController.createPayment';
import paypalLogoUrl from '@salesforce/resourceUrl/Paypal';
import { NavigationMixin } from 'lightning/navigation';

// PayPal Client ID
const PAYPAL_CLIENT_ID = 'ATPW8LcfdCh6_innLHQRiB351qh_XUmai3naRKNtBLBTwZ6b44Dt-4NoOkCOSRUFuQfl4ibn_zwJXEmk';

export default class DonationForm extends NavigationMixin(LightningElement) {
    @track donorName = '';
    @track email = '';
    @track amount = '';
    @track message = '';
    paypalLogo=paypalLogoUrl+'/paypalImage.png';
    connectedCallback() {
       // this.loadPayPalScript();
    }
    handleInput(event) {
        const field = event.target.label;
        if (field === 'Full Name') this.donorName = event.target.value;
        if (field === 'Email') this.email = event.target.value;
        if (field === 'Amount') this.amount = event.target.value;
    }
    async handleSubmit(event) {
        console.log('handle submit called!');
        //details.id
        console.log('@@@@');
        console.log(this.donorName);
        try {
            const result = await createPayment({
                name: this.donorName,
                email: this.email,
                amount: this.amount
            });
            console.log('result');
            console.log(result);
            this.navigateToPaypal(result);
            //this.message = result;
        } catch (error) {
            this.message = 'Error saving donation: ' + error.body.message;
        }
    }
    navigateToPaypal(redirectUrl) {
        window.location.assign(redirectUrl);
    }
}
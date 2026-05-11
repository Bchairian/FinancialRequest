import { LightningElement } from 'lwc';
import thankyou from '@salesforce/resourceUrl/Thankyou';
import executePayment from '@salesforce/apex/PayPalIntegrationController.executePayment';
export default class DonorThankyou extends LightningElement {
    backgroundImage = thankyou+'/ThankyouDonor.jpg';
    get backgroundStyle() {
        return `display:flex;height:100vh;color: white;font-family:Arial,sans-serif;text-align: center;background-size:cover;background-position:center;justify-content:center;background-image:url(${this.backgroundImage});background-repeat:no-repeat;`;
    }
   
    connectedCallback() {
        
        const urlParams = new URLSearchParams(window.location.search); // Extracts query parameters
        const paymentId = urlParams.get('paymentId');
        const payerId = urlParams.get('PayerID');

        console.log('urlParams => ', JSON.stringify(urlParams));
        console.log('paymentId : ' + paymentId);
        console.log('payerId : ' + payerId);

        if (paymentId && payerId) {
            executePayment({ paymentId, payerId })
                .then(() => {
                    this.successMessage = 'Thank you! Your donation was successfully processed.';
                })
                .catch((error) => {
                    this.errorMessage = 'Failed to process your donation. Please contact support.';
                    console.error('Error:', error);
                });
        } else {
            this.errorMessage = 'Invalid payment information. Please try again.';
        }
    }
}
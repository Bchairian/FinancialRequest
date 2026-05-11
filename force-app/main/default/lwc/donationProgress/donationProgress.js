import { LightningElement, track, wire } from 'lwc';
import getDonationData from '@salesforce/apex/PayPalIntegrationController.getAllDonationData';

export default class DonationProgress extends LightningElement {
    @track progressValue = 0;
    @track progressAmount = 0;
    @track progressTarget = 0;
    @track totalDonations = 0;
    @track allDonors = [];
    @track topDonors = [];

    @wire(getDonationData)
    wiredDonationData({ error, data }) {
        if (data) {
            const { totalDonations, donationGoal, allDonors, topDonors } = data;

            this.progressValue = Math.min(
                Math.round((totalDonations / donationGoal) * 100),
                100
            );

            this.progressAmount = totalDonations;
            this.progressTarget = donationGoal;
            this.totalDonations = allDonors.length;
            this.allDonors = allDonors;
            this.topDonors = topDonors;
        } else if (error) {
            console.error('Error fetching donation data:', error);
        }
    }
}
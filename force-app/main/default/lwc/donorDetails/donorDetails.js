import { LightningElement } from 'lwc';
import IMAGES from '@salesforce/resourceUrl/Images';

export default class DonorDetails extends LightningElement {
    staticResourceUrl = IMAGES + '/sanitaryPadTan.jpg';

    projectDescription = `
        <h2>Support Our Community Project</h2>
        <p>This project is designed to create a significant positive impact in our local community. With your support, we can:</p>
        <ul>
            <li>Provide essential resources to those in need</li>
            <li>Empower individuals with new opportunities</li>
            <li>Make a lasting difference</li>
        </ul>
        <p>Thank you for your generosity!</p>
    `;


    anonymous = false;
    firstName = '';
    lastName = '';
    email = '';

    handleCheckboxChange(event) {
        this.anonymous = event.target.checked;
    }

    handleInputChange(event) {
        const field = event.target.dataset.field;
        console.log('handleInputChange - field ' + field);
        // this.donorData[field] = event.target.value;
    }

    handleSubmit(event) {
        // Simulate saving donor data to Salesforce
        // console.log('Donor Data:', JSON.stringify(this.donorData));

        // Add actual logic to call Apex or save data in Salesforce
    }
}
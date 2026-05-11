import { LightningElement } from 'lwc';
import imageSidebar from '@salesforce/resourceUrl/SidebarImage';

export default class SidebarImage extends LightningElement {
    imageUrl = imageSidebar+'/SidebarImage.png';
}
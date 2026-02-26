import { LightningElement, wire, track } from 'lwc';
import { ShowToastEvent }    from 'lightning/platformShowToastEvent';
import { refreshApex }       from '@salesforce/apex';
import getMyLeaveRequests    from '@salesforce/apex/LeaveRequestService.getMyLeaveRequests';
import cancelLeaveRequest    from '@salesforce/apex/LeaveRequestService.cancelLeaveRequest';

export default class EmployeeLeaveHistory extends LightningElement {

    @track leaveRequests  = [];
    @track isLoading      = false;
    @track showCancelModal = false;
    @track selectedRecord = {};

    wiredResult;

    columns = [
        { label: 'Request #',    fieldName: 'Name',           initialWidth: 120 },
        { label: 'Leave Type',   fieldName: 'Leave_Type__c',  initialWidth: 130 },
        { label: 'Start Date',   fieldName: 'Start_Date__c',  type: 'date',
          typeAttributes: { year: 'numeric', month: 'short', day: '2-digit' } },
        { label: 'End Date',     fieldName: 'End_Date__c',    type: 'date',
          typeAttributes: { year: 'numeric', month: 'short', day: '2-digit' } },
        { label: 'Days',         fieldName: 'Total_Days__c',  type: 'number', initialWidth: 80 },
        { label: 'Status',       fieldName: 'Status__c',      initialWidth: 110,
          cellAttributes: {
              class: { fieldName: 'statusClass' },
              iconName: { fieldName: 'statusIcon' }
          }
        },
        { label: 'Manager Comments', fieldName: 'Manager_Comments__c' },
        {
            type: 'action',
            typeAttributes: {
                rowActions: [
                    { label: 'Cancel Request', name: 'cancel' }
                ]
            }
        }
    ];

    @wire(getMyLeaveRequests)
    wiredRequests(result) {
        this.wiredResult = result;
        if (result.data) {
            this.leaveRequests = result.data.map(row => ({
                ...row,
                statusClass : this.getStatusClass(row.Status__c),
                statusIcon  : this.getStatusIcon(row.Status__c)
            }));
        }
    }

    getStatusClass(status) {
        const map = {
            'Approved'  : 'slds-text-color_success',
            'Rejected'  : 'slds-text-color_error',
            'Pending'   : 'slds-text-color_weak',
            'Cancelled' : 'slds-text-color_weak'
        };
        return map[status] || '';
    }

    getStatusIcon(status) {
        const map = {
            'Approved'  : 'utility:success',
            'Rejected'  : 'utility:error',
            'Pending'   : 'utility:clock',
            'Cancelled' : 'utility:close'
        };
        return map[status] || '';
    }

    get hasRecords() {
        return this.leaveRequests && this.leaveRequests.length > 0;
    }

    get isEmpty() {
        return !this.isLoading && (!this.leaveRequests || this.leaveRequests.length === 0);
    }

    handleRefresh() {
        this.isLoading = true;
        refreshApex(this.wiredResult).finally(() => {
            this.isLoading = false;
        });
    }

    handleRowAction(event) {
        const { action, row } = event.detail;
        if (action.name === 'cancel') {
            if (row.Status__c !== 'Pending') {
                this.dispatchEvent(new ShowToastEvent({
                    title:   'Cannot Cancel',
                    message: 'Only Pending requests can be cancelled.',
                    variant: 'warning'
                }));
                return;
            }
            this.selectedRecord  = row;
            this.showCancelModal = true;
        }
    }

    closeCancelModal() {
        this.showCancelModal = false;
        this.selectedRecord  = {};
    }

    confirmCancel() {
        cancelLeaveRequest({ leaveId: this.selectedRecord.Id })
            .then(() => {
                this.dispatchEvent(new ShowToastEvent({
                    title:   'Cancelled',
                    message: 'Leave request has been cancelled.',
                    variant: 'success'
                }));
                this.closeCancelModal();
                refreshApex(this.wiredResult);
            })
            .catch(error => {
                this.dispatchEvent(new ShowToastEvent({
                    title:   'Error',
                    message: error.body.message,
                    variant: 'error'
                }));
            });
    }
}
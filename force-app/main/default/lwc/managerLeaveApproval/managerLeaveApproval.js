import { LightningElement, wire, track } from 'lwc';
import { ShowToastEvent }     from 'lightning/platformShowToastEvent';
import { refreshApex }        from '@salesforce/apex';
import getTeamLeaveRequests   from '@salesforce/apex/LeaveRequestService.getTeamLeaveRequests';
import processLeaveRequest    from '@salesforce/apex/LeaveRequestService.processLeaveRequest';

export default class ManagerLeaveApproval extends LightningElement {

    @track allRequests      = [];
    @track filteredRequests = [];
    @track showModal        = false;
    @track selectedRecord   = {};
    @track managerComments  = '';
    @track activeTab        = 'All';
    @track isProcessing     = false;

    wiredResult;

    columns = [
        { label: 'Request #',  fieldName: 'Name',           initialWidth: 120 },
        { label: 'Employee',   fieldName: 'EmployeeName',   initialWidth: 150 },
        { label: 'Leave Type', fieldName: 'Leave_Type__c',  initialWidth: 130 },
        { label: 'Start Date', fieldName: 'Start_Date__c',  type: 'date',
          typeAttributes: { year: 'numeric', month: 'short', day: '2-digit' } },
        { label: 'End Date',   fieldName: 'End_Date__c',    type: 'date',
          typeAttributes: { year: 'numeric', month: 'short', day: '2-digit' } },
        { label: 'Days',       fieldName: 'Total_Days__c',  type: 'number', initialWidth: 80 },
        { label: 'Status',     fieldName: 'Status__c',      initialWidth: 110 },
        { label: 'Submitted',  fieldName: 'Submitted_Date__c', type: 'date',
          typeAttributes: { year: 'numeric', month: 'short', day: '2-digit' } },
        {
            type: 'action',
            typeAttributes: {
                rowActions: this.getRowActions
            }
        }
    ];

    getRowActions(row, doneCallback) {
        const actions = [];
        if (row.Status__c === 'Pending') {
            actions.push({ label: '✅ Approve',      name: 'approve' });
            actions.push({ label: '❌ Reject',       name: 'reject'  });
        }
        actions.push({ label: '👁️ View Details', name: 'view'    });
        doneCallback(actions);
    }

    @wire(getTeamLeaveRequests)
    wiredLeaves(result) {
        this.wiredResult = result;
        if (result.data) {
            this.allRequests = result.data.map(r => ({
                ...r,
                EmployeeName: r.Employee__r ? r.Employee__r.Name : 'Unknown'
            }));
            this.applyFilter(this.activeTab);
        }
    }

    // ─── Stats Getters ───
    get pendingCount()  { return this.allRequests.filter(r => r.Status__c === 'Pending').length;  }
    get approvedCount() { return this.allRequests.filter(r => r.Status__c === 'Approved').length; }
    get rejectedCount() { return this.allRequests.filter(r => r.Status__c === 'Rejected').length; }
    get totalCount()    { return this.allRequests.length; }
    get hasRecords()    { return this.filteredRequests && this.filteredRequests.length > 0; }
    get isEmpty()       { return !this.hasRecords; }

    handleTabChange(event) {
        this.activeTab = event.detail.value;
        this.applyFilter(this.activeTab);
    }

    applyFilter(status) {
        this.filteredRequests = status === 'All'
            ? [...this.allRequests]
            : this.allRequests.filter(r => r.Status__c === status);
    }

    handleRefresh() {
        refreshApex(this.wiredResult);
    }

    handleRowAction(event) {
        const { action, row } = event.detail;
        this.selectedRecord = row;

        if (action.name === 'approve') {
            this.showModal = true;
        } else if (action.name === 'reject') {
            this.showModal = true;
        } else if (action.name === 'view') {
            this.showModal = true;
        }
    }

    handleComments(e) { this.managerComments = e.detail.value; }
    handleApprove()   { this.processRequest('Approved'); }
    handleReject()    { this.processRequest('Rejected'); }

    processRequest(status) {
        if (this.selectedRecord.Status__c !== 'Pending') {
            this.dispatchEvent(new ShowToastEvent({
                title:   'Already Processed',
                message: 'This request has already been ' + this.selectedRecord.Status__c,
                variant: 'warning'
            }));
            this.closeModal();
            return;
        }

        this.isProcessing = true;

        processLeaveRequest({
            leaveId:  this.selectedRecord.Id,
            status:   status,
            comments: this.managerComments
        })
        .then(() => {
            this.dispatchEvent(new ShowToastEvent({
                title:   status === 'Approved' ? '✅ Approved!' : '❌ Rejected',
                message: `Leave request has been ${status.toLowerCase()} successfully.`,
                variant: status === 'Approved' ? 'success' : 'warning'
            }));
            this.closeModal();
            refreshApex(this.wiredResult);
        })
        .catch(error => {
            this.dispatchEvent(new ShowToastEvent({
                title:   'Error',
                message: error.body ? error.body.message : error.message,
                variant: 'error'
            }));
        })
        .finally(() => {
            this.isProcessing = false;
        });
    }

    closeModal() {
        this.showModal       = false;
        this.managerComments = '';
        this.selectedRecord  = {};
    }
}
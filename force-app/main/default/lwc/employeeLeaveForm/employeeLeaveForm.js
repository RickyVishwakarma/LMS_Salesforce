import { LightningElement, wire, track } from 'lwc';
import { ShowToastEvent }   from 'lightning/platformShowToastEvent';
import { refreshApex }      from '@salesforce/apex';
import submitLeaveRequest   from '@salesforce/apex/LeaveRequestService.submitLeaveRequest';
import getLeaveBalance      from '@salesforce/apex/LeaveRequestService.getLeaveBalance';

export default class EmployeeLeaveForm extends LightningElement {

    @track leaveType    = '';
    @track startDate    = '';
    @track endDate      = '';
    @track reason       = '';
    @track errorMessage = '';
    @track isSubmitting = false;

    @wire(getLeaveBalance) balances;

    leaveTypeOptions = [
        { label: 'Sick Leave',    value: 'Sick Leave'    },
        { label: 'Casual Leave',  value: 'Casual Leave'  },
        { label: 'Earned Leave',  value: 'Earned Leave'  },
        { label: 'Unpaid Leave',  value: 'Unpaid Leave'  }
    ];

    get todayDate() {
        return new Date().toISOString().split('T')[0];
    }

    get submitLabel() {
        return this.isSubmitting ? 'Submitting...' : 'Submit Request';
    }

    handleLeaveType(e)  { this.leaveType = e.detail.value; }
    handleStartDate(e)  { this.startDate = e.detail.value; }
    handleEndDate(e)    { this.endDate   = e.detail.value; }
    handleReason(e)     { this.reason    = e.detail.value; }

    handleSubmit() {
        this.errorMessage = '';

        // Client-side validation
        if (!this.leaveType || !this.startDate || !this.endDate || !this.reason.trim()) {
            this.errorMessage = 'All fields are required.';
            return;
        }
        if (this.startDate > this.endDate) {
            this.errorMessage = 'End Date must be on or after Start Date.';
            return;
        }

        this.isSubmitting = true;

        submitLeaveRequest({
            leaveType : this.leaveType,
            startDate : this.startDate,
            endDate   : this.endDate,
            reason    : this.reason
        })
        .then(() => {
            this.dispatchEvent(new ShowToastEvent({
                title:   'Request Submitted!',
                message: 'Your leave request has been submitted successfully.',
                variant: 'success'
            }));
            this.handleReset();
            refreshApex(this.balances);

            // Fire event to refresh leave history
            this.dispatchEvent(new CustomEvent('leaverequestsubmitted'));
        })
        .catch(error => {
            this.errorMessage = error.body ? error.body.message : error.message;
        })
        .finally(() => {
            this.isSubmitting = false;
        });
    }

    handleReset() {
        this.leaveType    = '';
        this.startDate    = '';
        this.endDate      = '';
        this.reason       = '';
        this.errorMessage = '';
    }
}
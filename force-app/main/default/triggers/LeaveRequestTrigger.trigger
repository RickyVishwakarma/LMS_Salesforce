trigger LeaveRequestTrigger on Leave_Request__c (after insert, after update) {

    if (Trigger.isAfter && Trigger.isInsert) {
        LeaveRequestTriggerHandler.handleAfterInsert(Trigger.new);
    }

    if (Trigger.isAfter && Trigger.isUpdate) {
        LeaveRequestTriggerHandler.handleAfterUpdate(Trigger.new, Trigger.oldMap);
    }
}
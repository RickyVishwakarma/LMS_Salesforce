public class LeaveRequestTriggerHandler {

    // Notify Manager when new request is submitted
    public static void handleAfterInsert(List<Leave_Request__c> newList) {
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();

        for (Leave_Request__c lr : newList) {
            if (lr.Manager__c != null) {     // ← REMOVED the != Employee check
                Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                mail.setTargetObjectId(lr.Manager__c);
                mail.setSubject('New Leave Request Submitted');
                mail.setPlainTextBody(
                    'A new leave request has been submitted.\n\n' +
                    'Leave Type: ' + lr.Leave_Type__c + '\n' +
                    'From: '       + String.valueOf(lr.Start_Date__c) + '\n' +
                    'To: '         + String.valueOf(lr.End_Date__c)   + '\n' +
                    'Total Days: ' + lr.Total_Days__c                 + '\n' +
                    'Reason: '     + lr.Reason__c                     + '\n\n' +
                    'Please review and take action.'
                );
                mail.setSaveAsActivity(false);
                emails.add(mail);
            }
        }

        if (!emails.isEmpty()) {
            Messaging.sendEmail(emails);
        }
    }

    // Notify Employee when status changes
    public static void handleAfterUpdate(
        List<Leave_Request__c>     newList,
        Map<Id, Leave_Request__c>  oldMap
    ) {
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();

        for (Leave_Request__c lr : newList) {
            Leave_Request__c oldLr = oldMap.get(lr.Id);

            if (lr.Status__c != oldLr.Status__c &&
                (lr.Status__c == 'Approved' || lr.Status__c == 'Rejected')) {

                Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                mail.setTargetObjectId(lr.Employee__c);
                mail.setSubject('Your Leave Request has been ' + lr.Status__c);
                mail.setPlainTextBody(
                    'Dear Employee,\n\n' +
                    'Your leave request has been ' + lr.Status__c + '.\n\n' +
                    'Leave Type: '       + lr.Leave_Type__c + '\n' +
                    'From: '             + String.valueOf(lr.Start_Date__c) + '\n' +
                    'To: '               + String.valueOf(lr.End_Date__c)   + '\n' +
                    'Total Days: '       + lr.Total_Days__c                 + '\n' +
                    'Manager Comments: ' + (lr.Manager_Comments__c != null
                                            ? lr.Manager_Comments__c
                                            : 'No comments') + '\n\n' +
                    'Thank you.'
                );
                mail.setSaveAsActivity(false);
                emails.add(mail);
            }
        }

        if (!emails.isEmpty()) {
            Messaging.sendEmail(emails);
        }
    }
}
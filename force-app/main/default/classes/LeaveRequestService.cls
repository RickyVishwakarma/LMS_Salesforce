public with sharing class LeaveRequestService {

    // ─────────────────────────────────────────
    // EMPLOYEE: Submit Leave Request
    // ─────────────────────────────────────────
    @AuraEnabled
    public static String submitLeaveRequest(
        String leaveType,
        String startDate,
        String endDate,
        String reason
    ) {
        try {
            Date sDate = Date.valueOf(startDate);
            Date eDate = Date.valueOf(endDate);

            if (sDate > eDate) {
                throw new AuraHandledException('Start Date cannot be after End Date.');
            }
            if (sDate < Date.today()) {
                throw new AuraHandledException('Start Date cannot be in the past.');
            }

            User currentUser = [
                SELECT Id, ManagerId
                FROM User
                WHERE Id = :UserInfo.getUserId()
                LIMIT 1
            ];

            Leave_Request__c lr = new Leave_Request__c(
                Employee__c        = UserInfo.getUserId(),
                Manager__c         = (currentUser.ManagerId != null)
                                      ? currentUser.ManagerId
                                      : UserInfo.getUserId(),
                Leave_Type__c      = leaveType,
                Start_Date__c      = sDate,
                End_Date__c        = eDate,
                Reason__c          = reason,
                Status__c          = 'Pending',
                Submitted_Date__c  = System.now()
            );

            insert lr;
            return 'Success';

        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('Error submitting request: ' + e.getMessage());
        }
    }

    // ─────────────────────────────────────────
    // EMPLOYEE: Get My Leave Requests
    // ─────────────────────────────────────────
    @AuraEnabled(cacheable=true)
    public static List<Leave_Request__c> getMyLeaveRequests() {
        return [
            SELECT  Id,
                    Name,
                    Leave_Type__c,
                    Start_Date__c,
                    End_Date__c,
                    Total_Days__c,
                    Status__c,
                    Reason__c,
                    Manager_Comments__c,
                    Submitted_Date__c
            FROM    Leave_Request__c
            WHERE   Employee__c = :UserInfo.getUserId()
            ORDER BY Submitted_Date__c DESC
            LIMIT   50
        ];
    }

    // ─────────────────────────────────────────
    // EMPLOYEE: Cancel Leave Request
    // ─────────────────────────────────────────
    @AuraEnabled
    public static String cancelLeaveRequest(Id leaveId) {
        try {
            Leave_Request__c lr = [
                SELECT Id, Status__c, Employee__c
                FROM   Leave_Request__c
                WHERE  Id = :leaveId
                LIMIT  1
            ];

            if (lr.Employee__c != UserInfo.getUserId()) {
                throw new AuraHandledException('Unauthorized: You cannot cancel this request.');
            }
            if (lr.Status__c != 'Pending') {
                throw new AuraHandledException('Only Pending requests can be cancelled.');
            }

            lr.Status__c = 'Cancelled';
            update lr;
            return 'Success';

        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('Error cancelling request: ' + e.getMessage());
        }
    }

    // ─────────────────────────────────────────
    // EMPLOYEE: Get Leave Balance
    // ─────────────────────────────────────────
    @AuraEnabled(cacheable=true)
    public static List<Leave_Balance__c> getLeaveBalance() {
        return [
            SELECT  Id,
                    Leave_Type__c,
                    Total_Allocated__c,
                    Total_Used__c,
                    Remaining_Balance__c
            FROM    Leave_Balance__c
            WHERE   Employee__c = :UserInfo.getUserId()
            ORDER BY Leave_Type__c
        ];
    }

    // ─────────────────────────────────────────
    // MANAGER: Get All Team Leave Requests
    // ─────────────────────────────────────────
    @AuraEnabled(cacheable=true)
    public static List<Leave_Request__c> getTeamLeaveRequests() {
        return [
            SELECT  Id,
                    Name,
                    Employee__r.Name,
                    Leave_Type__c,
                    Start_Date__c,
                    End_Date__c,
                    Total_Days__c,
                    Status__c,
                    Reason__c,
                    Manager_Comments__c,
                    Submitted_Date__c
            FROM    Leave_Request__c
            WHERE   Manager__c = :UserInfo.getUserId()
            ORDER BY Submitted_Date__c DESC
            LIMIT   100
        ];
    }

    // ─────────────────────────────────────────
    // MANAGER: Approve or Reject Request
    // ─────────────────────────────────────────
    @AuraEnabled
    public static String processLeaveRequest(
        Id     leaveId,
        String status,
        String comments
    ) {
        try {
            Leave_Request__c lr = [
                SELECT  Id,
                        Status__c,
                        Manager__c,
                        Employee__c,
                        Total_Days__c,
                        Leave_Type__c
                FROM    Leave_Request__c
                WHERE   Id = :leaveId
                LIMIT   1
            ];

            if (lr.Status__c != 'Pending') {
                throw new AuraHandledException('This request has already been processed.');
            }

            lr.Status__c           = status;
            lr.Manager_Comments__c = comments;
            update lr;

            if (status == 'Approved') {
                updateLeaveBalance(lr.Employee__c, lr.Leave_Type__c, lr.Total_Days__c);
            }

            return 'Success';

        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('Error processing request: ' + e.getMessage());
        }
    }

    // ─────────────────────────────────────────
    // PRIVATE: Update Leave Balance on Approval
    // ─────────────────────────────────────────
    private static void updateLeaveBalance(
        Id      empId,
        String  leaveType,
        Decimal days
    ) {
        List<Leave_Balance__c> balList = [
            SELECT  Id, Total_Used__c
            FROM    Leave_Balance__c
            WHERE   Employee__c    = :empId
            AND     Leave_Type__c  = :leaveType
            LIMIT   1
        ];

        if (!balList.isEmpty()) {
            balList[0].Total_Used__c = (balList[0].Total_Used__c == null ? 0 : balList[0].Total_Used__c) + days;
            update balList[0];
        }
    }
}
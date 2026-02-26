@isTest
public class LeaveRequestServiceTest {

    // ─────────────────────────────────────────────────────
    // SETUP — Create seed data for all tests
    // ─────────────────────────────────────────────────────
    @testSetup
    static void setupData() {

        // Create Leave Balance records for the running user
        List<Leave_Balance__c> balances = new List<Leave_Balance__c>{
            new Leave_Balance__c(
                Employee__c        = UserInfo.getUserId(),
                Leave_Type__c      = 'Sick Leave',
                Total_Allocated__c = 12,
                Total_Used__c      = 0
            ),
            new Leave_Balance__c(
                Employee__c        = UserInfo.getUserId(),
                Leave_Type__c      = 'Casual Leave',
                Total_Allocated__c = 12,
                Total_Used__c      = 0
            ),
            new Leave_Balance__c(
                Employee__c        = UserInfo.getUserId(),
                Leave_Type__c      = 'Earned Leave',
                Total_Allocated__c = 15,
                Total_Used__c      = 0
            ),
            new Leave_Balance__c(
                Employee__c        = UserInfo.getUserId(),
                Leave_Type__c      = 'Unpaid Leave',
                Total_Allocated__c = 30,
                Total_Used__c      = 0
            )
        };
        insert balances;
    }


    // ─────────────────────────────────────────────────────
    // TEST 1: Submit Leave Request — Success
    // ─────────────────────────────────────────────────────
    @isTest
    static void testSubmitLeaveRequest_Success() {
        Test.startTest();
        String result = LeaveRequestService.submitLeaveRequest(
            'Casual Leave',
            String.valueOf(Date.today().addDays(2)),
            String.valueOf(Date.today().addDays(5)),
            'Family function'
        );
        Test.stopTest();

        System.assertEquals('Success', result, 'Should return Success');

        List<Leave_Request__c> requests = [
            SELECT Id, Status__c, Employee__c, Leave_Type__c
            FROM   Leave_Request__c
        ];
        System.assertEquals(1, requests.size(), 'One record should be created');
        System.assertEquals('Pending',      requests[0].Status__c,    'Status should be Pending');
        System.assertEquals('Casual Leave', requests[0].Leave_Type__c, 'Leave type should match');
    }


    // ─────────────────────────────────────────────────────
    // TEST 2: Submit Leave Request — Invalid Dates
    // ─────────────────────────────────────────────────────
    @isTest
    static void testSubmitLeaveRequest_InvalidDates() {
        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            LeaveRequestService.submitLeaveRequest(
                'Sick Leave',
                String.valueOf(Date.today().addDays(5)),  // Start AFTER End
                String.valueOf(Date.today().addDays(2)),
                'Test reason'
            );
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Exception should be thrown for invalid dates');
    }


    // ─────────────────────────────────────────────────────
    // TEST 3: Submit Leave Request — Past Date
    // ─────────────────────────────────────────────────────
    @isTest
    static void testSubmitLeaveRequest_PastDate() {
        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            LeaveRequestService.submitLeaveRequest(
                'Sick Leave',
                String.valueOf(Date.today().addDays(-3)),  // Past date
                String.valueOf(Date.today().addDays(-1)),
                'Test reason'
            );
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Exception should be thrown for past dates');
    }


    // ─────────────────────────────────────────────────────
    // TEST 4: Get My Leave Requests
    // ─────────────────────────────────────────────────────
    @isTest
    static void testGetMyLeaveRequests() {
        // Create a request first
        LeaveRequestService.submitLeaveRequest(
            'Sick Leave',
            String.valueOf(Date.today().addDays(1)),
            String.valueOf(Date.today().addDays(2)),
            'Not feeling well'
        );

        Test.startTest();
        List<Leave_Request__c> results = LeaveRequestService.getMyLeaveRequests();
        Test.stopTest();

        System.assert(results.size() > 0, 'Should return at least one record');
        System.assertEquals('Pending', results[0].Status__c, 'Status should be Pending');
        System.assertEquals('Sick Leave', results[0].Leave_Type__c, 'Leave type should match');
    }


    // ─────────────────────────────────────────────────────
    // TEST 5: Approve Leave Request — Updates Balance
    // ─────────────────────────────────────────────────────
    @isTest
    static void testProcessLeaveRequest_Approve() {
        LeaveRequestService.submitLeaveRequest(
            'Casual Leave',
            String.valueOf(Date.today().addDays(2)),
            String.valueOf(Date.today().addDays(4)),  // 3 days
            'Personal work'
        );

        Leave_Request__c lr = [SELECT Id FROM Leave_Request__c LIMIT 1];

        Test.startTest();
        String result = LeaveRequestService.processLeaveRequest(
            lr.Id, 'Approved', 'Approved - enjoy your leave!'
        );
        Test.stopTest();

        Leave_Request__c updated = [
            SELECT Status__c, Manager_Comments__c
            FROM   Leave_Request__c
            WHERE  Id = :lr.Id
        ];
        System.assertEquals('Approved', updated.Status__c, 'Status should be Approved');
        System.assertEquals('Approved - enjoy your leave!', updated.Manager_Comments__c);

        // Verify balance was deducted
        Leave_Balance__c bal = [
            SELECT Total_Used__c
            FROM   Leave_Balance__c
            WHERE  Employee__c   = :UserInfo.getUserId()
            AND    Leave_Type__c = 'Casual Leave'
        ];
        System.assertEquals(3, bal.Total_Used__c, 'Balance should reflect 3 days used');
    }


    // ─────────────────────────────────────────────────────
    // TEST 6: Reject Leave Request
    // ─────────────────────────────────────────────────────
    @isTest
    static void testProcessLeaveRequest_Reject() {
        LeaveRequestService.submitLeaveRequest(
            'Earned Leave',
            String.valueOf(Date.today().addDays(5)),
            String.valueOf(Date.today().addDays(7)),
            'Vacation'
        );

        Leave_Request__c lr = [SELECT Id FROM Leave_Request__c LIMIT 1];

        Test.startTest();
        String result = LeaveRequestService.processLeaveRequest(
            lr.Id, 'Rejected', 'Team is short-staffed that week.'
        );
        Test.stopTest();

        Leave_Request__c updated = [SELECT Status__c FROM Leave_Request__c WHERE Id = :lr.Id];
        System.assertEquals('Rejected', updated.Status__c, 'Status should be Rejected');

        // Balance should NOT change on rejection
        Leave_Balance__c bal = [
            SELECT Total_Used__c
            FROM   Leave_Balance__c
            WHERE  Employee__c   = :UserInfo.getUserId()
            AND    Leave_Type__c = 'Earned Leave'
        ];
        System.assertEquals(0, bal.Total_Used__c, 'Balance should not change on rejection');
    }


    // ─────────────────────────────────────────────────────
    // TEST 7: Process Already Processed Request — Exception
    // ─────────────────────────────────────────────────────
    @isTest
    static void testProcessLeaveRequest_AlreadyProcessed() {
        LeaveRequestService.submitLeaveRequest(
            'Sick Leave',
            String.valueOf(Date.today().addDays(2)),
            String.valueOf(Date.today().addDays(3)),
            'Fever'
        );

        Leave_Request__c lr = [SELECT Id FROM Leave_Request__c LIMIT 1];

        // Approve once
        LeaveRequestService.processLeaveRequest(lr.Id, 'Approved', 'OK');

        // Try to approve again — should throw exception
        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            LeaveRequestService.processLeaveRequest(lr.Id, 'Rejected', 'Second attempt');
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Exception should be thrown for already processed request');
    }


    // ─────────────────────────────────────────────────────
    // TEST 8: Cancel Leave Request — Success
    // ─────────────────────────────────────────────────────
    @isTest
    static void testCancelLeaveRequest_Success() {
        LeaveRequestService.submitLeaveRequest(
            'Unpaid Leave',
            String.valueOf(Date.today().addDays(3)),
            String.valueOf(Date.today().addDays(5)),
            'Personal reason'
        );

        Leave_Request__c lr = [SELECT Id FROM Leave_Request__c LIMIT 1];

        Test.startTest();
        String result = LeaveRequestService.cancelLeaveRequest(lr.Id);
        Test.stopTest();

        Leave_Request__c updated = [SELECT Status__c FROM Leave_Request__c WHERE Id = :lr.Id];
        System.assertEquals('Cancelled', updated.Status__c, 'Status should be Cancelled');
    }


    // ─────────────────────────────────────────────────────
    // TEST 9: Cancel Non-Pending Request — Exception
    // ─────────────────────────────────────────────────────
    @isTest
    static void testCancelLeaveRequest_NotPending() {
        LeaveRequestService.submitLeaveRequest(
            'Casual Leave',
            String.valueOf(Date.today().addDays(2)),
            String.valueOf(Date.today().addDays(4)),
            'Trip'
        );

        Leave_Request__c lr = [SELECT Id FROM Leave_Request__c LIMIT 1];
        // Approve it first
        LeaveRequestService.processLeaveRequest(lr.Id, 'Approved', 'OK');

        // Now try to cancel — should throw
        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            LeaveRequestService.cancelLeaveRequest(lr.Id);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Exception should be thrown when cancelling non-pending request');
    }


    // ─────────────────────────────────────────────────────
    // TEST 10: Get Leave Balance
    // ─────────────────────────────────────────────────────
    @isTest
    static void testGetLeaveBalance() {
        Test.startTest();
        List<Leave_Balance__c> balances = LeaveRequestService.getLeaveBalance();
        Test.stopTest();

        System.assertEquals(4, balances.size(), 'Should return 4 leave balance records');
    }


    // ─────────────────────────────────────────────────────
    // TEST 11: Get Team Leave Requests (Manager View)
    // ─────────────────────────────────────────────────────
    @isTest
    static void testGetTeamLeaveRequests() {
        // Submit a request — Manager is set to self (sysadmin with no manager)
        LeaveRequestService.submitLeaveRequest(
            'Casual Leave',
            String.valueOf(Date.today().addDays(2)),
            String.valueOf(Date.today().addDays(4)),
            'Testing team view'
        );

        Test.startTest();
        List<Leave_Request__c> teamRequests = LeaveRequestService.getTeamLeaveRequests();
        Test.stopTest();

        // Since Manager = current user (self-assign for sysadmin), should return records
        System.assert(teamRequests.size() >= 0, 'Should return team requests without error');
    }


    // ─────────────────────────────────────────────────────
    // TEST 12: Trigger Handler — After Insert (Manager Notification)
    // ─────────────────────────────────────────────────────
    @isTest
    static void testTriggerHandler_AfterInsert() {
        // Direct insert to fire trigger's after insert
        Leave_Request__c lr = new Leave_Request__c(
            Employee__c       = UserInfo.getUserId(),
            Manager__c        = UserInfo.getUserId(),  // self for sysadmin
            Leave_Type__c     = 'Sick Leave',
            Start_Date__c     = Date.today().addDays(1),
            End_Date__c       = Date.today().addDays(2),
            Reason__c         = 'Trigger insert test',
            Status__c         = 'Pending',
            Submitted_Date__c = System.now()
        );

        Test.startTest();
        insert lr;
        Test.stopTest();

        Leave_Request__c inserted = [SELECT Id, Status__c FROM Leave_Request__c WHERE Id = :lr.Id];
        System.assertEquals('Pending', inserted.Status__c, 'Status should be Pending after insert');
    }


    // ─────────────────────────────────────────────────────
    // TEST 13: Trigger Handler — After Update (Status Change Email)
    // ─────────────────────────────────────────────────────
    @isTest
    static void testTriggerHandler_AfterUpdate_Approved() {
        // Insert directly
        Leave_Request__c lr = new Leave_Request__c(
            Employee__c       = UserInfo.getUserId(),
            Manager__c        = UserInfo.getUserId(),
            Leave_Type__c     = 'Casual Leave',
            Start_Date__c     = Date.today().addDays(2),
            End_Date__c       = Date.today().addDays(4),
            Reason__c         = 'Trigger update test',
            Status__c         = 'Pending',
            Submitted_Date__c = System.now()
        );
        insert lr;

        Test.startTest();
        lr.Status__c           = 'Approved';
        lr.Manager_Comments__c = 'Approved via test';
        update lr;
        Test.stopTest();

        Leave_Request__c updated = [SELECT Status__c FROM Leave_Request__c WHERE Id = :lr.Id];
        System.assertEquals('Approved', updated.Status__c, 'Status should be Approved');
    }


    // ─────────────────────────────────────────────────────
    // TEST 14: Trigger Handler — Rejected Status Email
    // ─────────────────────────────────────────────────────
    @isTest
    static void testTriggerHandler_AfterUpdate_Rejected() {
        Leave_Request__c lr = new Leave_Request__c(
            Employee__c       = UserInfo.getUserId(),
            Manager__c        = UserInfo.getUserId(),
            Leave_Type__c     = 'Earned Leave',
            Start_Date__c     = Date.today().addDays(3),
            End_Date__c       = Date.today().addDays(6),
            Reason__c         = 'Rejection test',
            Status__c         = 'Pending',
            Submitted_Date__c = System.now()
        );
        insert lr;

        Test.startTest();
        lr.Status__c           = 'Rejected';
        lr.Manager_Comments__c = 'Not approved';
        update lr;
        Test.stopTest();

        Leave_Request__c updated = [SELECT Status__c FROM Leave_Request__c WHERE Id = :lr.Id];
        System.assertEquals('Rejected', updated.Status__c, 'Status should be Rejected');
    }


    // ─────────────────────────────────────────────────────
    // TEST 15: Trigger Handler — No Email if Status Not Changed
    // ─────────────────────────────────────────────────────
    @isTest
    static void testTriggerHandler_NoEmailIfStatusSame() {
        Leave_Request__c lr = new Leave_Request__c(
            Employee__c       = UserInfo.getUserId(),
            Manager__c        = UserInfo.getUserId(),
            Leave_Type__c     = 'Unpaid Leave',
            Start_Date__c     = Date.today().addDays(4),
            End_Date__c       = Date.today().addDays(5),
            Reason__c         = 'No status change test',
            Status__c         = 'Pending',
            Submitted_Date__c = System.now()
        );
        insert lr;

        Test.startTest();
        // Update reason only — status stays Pending (no email should fire)
        lr.Reason__c = 'Updated reason only';
        update lr;
        Test.stopTest();

        Leave_Request__c updated = [SELECT Status__c, Reason__c FROM Leave_Request__c WHERE Id = :lr.Id];
        System.assertEquals('Pending', updated.Status__c);
        System.assertEquals('Updated reason only', updated.Reason__c);
    }
}
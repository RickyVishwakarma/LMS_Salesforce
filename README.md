🗓️ Leave Management System — Salesforce
A fully functional Leave Management System built on the Salesforce platform using Apex, Lightning Web Components (LWC), and Flows. The system supports two user roles — Employee and Manager — with a complete leave request, approval, and notification workflow.

📌 Table of Contents

Project Overview
Features
Tech Stack
Data Model
Project Structure
Apex Classes
LWC Components
Flows
Test Coverage
Setup & Deployment
How to Use
Screenshots
Future Enhancements


📖 Project Overview
The Leave Management System allows employees to apply for leaves and managers to approve or reject those requests — all within Salesforce. The system automatically tracks leave balances, sends email notifications on status changes, and provides a dedicated dashboard for both roles.
RoleCapabilitiesEmployeeSubmit leave requests, view leave history, check leave balance, cancel pending requestsManagerView team's leave requests, approve or reject with comments, track team leave stats

✨ Features
Employee Side:

View real-time leave balance (Sick, Casual, Earned, Unpaid)
Submit new leave requests with date validation
View complete leave history with status indicators
Cancel pending leave requests
Receive email notifications on approval/rejection

Manager Side:

Dashboard with stats (Pending, Approved, Rejected, Total)
Filter requests by status using tabs
Review full request details in a modal
Approve or reject with comments
Real-time table refresh after actions

System:

Auto-assign manager from User record hierarchy
Automatic leave balance deduction on approval
Email notifications via Trigger and Flow
93% Apex test coverage (15 test methods, 0 failures)


🛠️ Tech Stack
LayerTechnologyPlatformSalesforce (Developer Edition)BackendApex Classes, Apex TriggersFrontendLightning Web Components (LWC)AutomationRecord-Triggered FlowDeploymentVS Code + Salesforce CLI (SFDX)TestingApex Test ClassesIDEVisual Studio Code

🗄️ Data Model
Object 1: Leave_Request__c
FieldAPI NameTypeLeave Request NumberNameAuto Number (LR-0001)EmployeeEmployee__cLookup → UserManagerManager__cLookup → UserLeave TypeLeave_Type__cPicklistStart DateStart_Date__cDateEnd DateEnd_Date__cDateTotal DaysTotal_Days__cFormula (Number)ReasonReason__cLong Text AreaStatusStatus__cPicklist (Pending/Approved/Rejected/Cancelled)Manager CommentsManager_Comments__cLong Text AreaSubmitted DateSubmitted_Date__cDate/Time
Object 2: Leave_Balance__c
FieldAPI NameTypeEmployeeEmployee__cLookup → UserLeave TypeLeave_Type__cPicklistTotal AllocatedTotal_Allocated__cNumberTotal UsedTotal_Used__cNumberRemaining BalanceRemaining_Balance__cFormula (Number)

📁 Project Structure
force-app/main/default/
│
├── classes/
│     ├── LeaveRequestService.cls             # Core service class (7 Apex methods)
│     ├── LeaveRequestService.cls-meta.xml
│     ├── LeaveRequestTriggerHandler.cls      # Email notification handler
│     ├── LeaveRequestTriggerHandler.cls-meta.xml
│     ├── LeaveRequestServiceTest.cls         # 15 test methods, 93% coverage
│     └── LeaveRequestServiceTest.cls-meta.xml
│
├── triggers/
│     ├── LeaveRequestTrigger.trigger         # After Insert & After Update
│     └── LeaveRequestTrigger.trigger-meta.xml
│
└── lwc/
      ├── employeeLeaveForm/
      │     ├── employeeLeaveForm.html         # Leave form + balance cards UI
      │     ├── employeeLeaveForm.js           # Submit logic + wire adapter
      │     ├── employeeLeaveForm.css          # Balance card styles
      │     └── employeeLeaveForm.js-meta.xml
      │
      ├── employeeLeaveHistory/
      │     ├── employeeLeaveHistory.html      # Leave history table + cancel modal
      │     ├── employeeLeaveHistory.js        # Wire adapter + cancel logic
      │     └── employeeLeaveHistory.js-meta.xml
      │
      └── managerLeaveApproval/
            ├── managerLeaveApproval.html      # Stats bar + filter tabs + approval modal
            ├── managerLeaveApproval.js        # Approve/Reject logic + filtering
            ├── managerLeaveApproval.css       # Stats box styles
            └── managerLeaveApproval.js-meta.xml

⚙️ Apex Classes
LeaveRequestService.cls
The main service class with all @AuraEnabled methods consumed by LWC:
MethodAccessDescriptionsubmitLeaveRequest()EmployeeCreates a new leave request with validationgetMyLeaveRequests()EmployeeReturns current user's leave requestscancelLeaveRequest()EmployeeCancels a pending leave requestgetLeaveBalance()EmployeeReturns leave balance for current usergetTeamLeaveRequests()ManagerReturns all requests where Manager = current userprocessLeaveRequest()ManagerApproves or rejects a leave requestupdateLeaveBalance()PrivateDeducts balance on approval
LeaveRequestTriggerHandler.cls
Handles email notifications:

After Insert → Notifies manager of new request
After Update → Notifies employee when status changes to Approved/Rejected


🖥️ LWC Components
1. employeeLeaveForm

Displays leave balance cards (4 leave types with remaining days)
Leave request form with client-side and server-side validation
Blocks past dates using min attribute
Fires leaverequestsubmitted custom event to refresh history

2. employeeLeaveHistory

Lightning datatable with color-coded status column
Cancel request action with confirmation modal
Refresh button with loading spinner
Empty state illustration when no records exist

3. managerLeaveApproval

Stats bar showing Pending / Approved / Rejected / Total counts
Filter tabs (All, Pending, Approved, Rejected)
Row-level actions (Approve, Reject, View) based on status
Review modal with all request details and comments textarea
Approve/Reject buttons only shown for Pending requests


⚡ Flows
Leave_Status_Notification_Flow

Type: Record-Triggered Flow
Trigger: After Update on Leave_Request__c
Condition: Status changed AND new status is Approved or Rejected
Action: Sends email notification to the Employee with leave details and manager comments


🧪 Test Coverage
ClassCoverageLinesLeaveRequestService89%66/74LeaveRequestTrigger100%4/4LeaveRequestTriggerHandler100%41/41Overall93%111/119
Test Methods (15 total, 0 failures):

testSubmitLeaveRequest_Success
testSubmitLeaveRequest_InvalidDates
testSubmitLeaveRequest_PastDate
testGetMyLeaveRequests
testProcessLeaveRequest_Approve
testProcessLeaveRequest_Reject
testProcessLeaveRequest_AlreadyProcessed
testCancelLeaveRequest_Success
testCancelLeaveRequest_NotPending
testGetLeaveBalance
testGetTeamLeaveRequests
testTriggerHandler_AfterInsert
testTriggerHandler_AfterUpdate_Approved
testTriggerHandler_AfterUpdate_Rejected
testTriggerHandler_NoEmailIfStatusSame


🚀 Setup & Deployment
Prerequisites

Salesforce Developer Edition Org (Sign up free)
VS Code
Salesforce Extension Pack
Salesforce CLI

Step 1 — Clone the Repository
bashgit clone https://github.com/AniketMishra8/LMS_Salesforce.git
cd leave-management-system
Step 2 — Authorize Your Org
bashsfdx org:login:web --set-default
Step 3 — Deploy to Org
bashsfdx project:deploy:start --source-dir force-app
Step 4 — Run Tests
bashsfdx apex:run:test --class-names LeaveRequestServiceTest --result-format human --synchronous
Step 5 — Create Custom Object Tabs
Setup → Tabs → New Custom Object Tab
→ Create tabs for Leave_Request__c and Leave_Balance__c
Step 6 — Create Leave Balance Records
Go to the Leave Balances tab and create 4 records per user:
Leave TypeAllocatedSick Leave12Casual Leave12Earned Leave15Unpaid Leave30
Step 7 — Open the App
bashsfdx org:open
Navigate to Leave Management System app from the App Launcher.

📱 How to Use
As an Employee:

Open the Employee Leave Portal page
Check your leave balance cards at the top
Fill in the leave request form and click Submit Request
View your request in My Leave History below
Cancel any pending request using the row action menu

As a Manager:

Open the Manager Leave Dashboard page
View the stats bar for a quick overview
Use filter tabs to focus on Pending requests
Click the row action → Approve or Reject
Add comments in the modal and confirm


🔮 Future Enhancements

Half-day leave support — morning/afternoon selection
Multi-level approval — Manager → HR → Director chain
Leave calendar view — visual calendar showing team's leaves
Holiday integration — auto-exclude public holidays from total days
Approval Process — use native Salesforce Approval Process
Experience Cloud portal — dedicated external portal for employees
Einstein Analytics — advanced leave trend dashboards
REST API integration — connect with external HR systems
Mobile push notifications — Salesforce mobile app alerts


👨‍💻 Author
Built with ❤️ using Salesforce, Apex, and LWC.

📄 License
This project is open source and available under the MIT License.
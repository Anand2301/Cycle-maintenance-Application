I recommend implementing this in six phases.

1. Phase 1 – Backend security and authentication
   Critical
   - Fix JWT role claims.
   - Fix CurrentUserService.
   - Remove fake frontend authentication.
   - Secure all existing endpoints.
   - Fix user deletion.
   - Fix activation token handling.
   - Verify login, role-based access and logout/session behaviour.
     Deliverable: Secure and reliable authentication.
2. Phase 2 – Database foundation and core APIs
   High priority
   - Review existing database schema.
   - Create versioned database migrations.
   - Complete Customer CRUD.
   - Complete Bicycle CRUD.
   - Add bicycle specifications.
   - Implement pagination and filtering.
   - Add required indexes.
     Deliverable: Fully functional customer and bicycle management.
3. Phase 3 – Service management and history
   High priority
   - Improve ticket listing and filtering.
   - Complete technician assignment.
   - Implement ticket status updates.
   - Build service completion workflow.
   - Populate ServiceHistory.
   - Add TicketStatusHistory.
   - Connect customer and bicycle service history.
     Deliverable: Complete service lifecycle.
4. Phase 4 – Dashboard and catalogue
   - Implement dashboard summary.
   - Implement service statistics.
   - Implement recent activities.
   - Implement upcoming jobs.
   - Create ServiceCatalog table.
   - Implement catalogue CRUD.
   - Replace Angular hardcoded catalogue data.
     Deliverable: Database-driven workshop dashboard and catalogue.
5. Phase 5 – Angular integration and cleanup
   - Connect all APIs to Angular.
   - Remove mock business data.
   - Remove duplicate API requests.
   - Add loading indicators.
   - Add error and empty states.
   - Complete customer, bicycle, technician and service pages.
   - Hide unfinished appointment/payment tabs until implemented.
     Deliverable: Fully integrated frontend.
6. Phase 6 – Complete testing and deployment readiness
   - Test every existing and new endpoint.
   - Test authorization and roles.
   - Test database persistence.
   - Test pagination and filtering.
   - Test service completion and history.
   - Verify frontend and backend builds.
   - Test the complete application on localhost.
   - Prepare deployment configuration.
     Deliverable: Verified application ready for deployment.

## \*\*Final API scope

Here is the proposed implementation scope. Existing endpoints will be enhanced or reused wherever possible.
Module Planned scope
Authentication Fix existing APIs
Dashboard 4 endpoints
Customers 7 endpoints
Bicycles 8 endpoints
Service tickets 8 endpoints
Service history 4 endpoints
Technicians 6 endpoints
Service catalogue 6 endpoints
Appointments Future
Payments Future

Some routes overlap with existing functionality, so these are functional requirements, not a target for creating a fixed number of new endpoints.

04-bicycle-management.md
05-ticket-management.md
06-service-history.md
07-service-catalogue.md
08-dashboard.md
09-angular-integration.md
10-testing-deployment.md

# MentorDesk MVP backlog

These issues are designed as small, reviewable implementation increments. Each has a demonstrable outcome.

## Day 2 — Foundation

- [x] **MD-01: Scaffold the Rails API and React application.** Both applications run locally. PostgreSQL connects successfully. A frontend health check reaches the API. Document required environment variables and local startup commands.
- [x] **MD-02: Establish CI and the initial data model.** Define migrations and constraints for users, tickets and ticket events. Add a reproducible seed and CI commands for the test suites. A fresh database can migrate and seed without error.

## Day 3 — Authentication and access

- [x] **MD-03: Implement demo sign-in and session handling.** Seed learner and mentor accounts. Sign in and sign out successfully. Unauthenticated requests are rejected. Protect session credentials and configure the browser/API authentication flow appropriately.
- [x] **MD-04: Enforce role and ownership authorization.** Learners can retrieve only their own tickets. Mentors can view the queue. Unauthorized actions return an appropriate response and leave data unchanged. Cover these boundaries with API tests.

## Day 4 — Core ticket workflow

- [x] **MD-05: Create and view structured support requests.** Learners can submit title, description, expected and actual behavior, reproduction steps, category and priority. Validate required fields. Newly created tickets are open and unassigned.
- [x] **MD-06: Implement atomic claim and resolve transitions.** One mentor can claim an unassigned open ticket. Other mentors cannot overwrite that assignment. Only the assigned mentor can resolve with a non-empty explanation.

## Day 5 — Ticket history and reliability

- [x] **MD-07: Record auditable lifecycle events.** Claim, resolution and reopen actions create an event identifying the actor, transition and time. An unsuccessful transition creates no event.
- [x] **MD-08: Support reopening and concurrent updates.** An authorized learner or assigned mentor can reopen a resolved ticket with a reason. Reopening clears assignment and preserves prior events. Tests verify the two-mentor claim race and forbidden state transitions.

## Day 6 — Product experience

- [ ] **MD-09: Build the learner dashboard and mentor queue.** Show status and current mentor where applicable. Filter by status, category and priority, and search by title or description. Include useful loading, empty and error states.
- [ ] **MD-10: Add support analytics and overdue indicators.** Show counts for statuses, priorities and categories. Identify tickets unclaimed for at least 24 hours using the persisted creation time.

## Day 7 — Verification

- [ ] **MD-11: Complete tests and usability checks.** Test the critical learner-to-mentor flow in a browser, validation, authorization and conflicts. Confirm keyboard navigation, responsive layouts and sensible error messages. Run CI and fix failures.

## Day 8 — Ship

- [ ] **MD-12: Deploy and document the portfolio release.** Deploy the frontend, API and database with synthetic data. Verify the hosted learner and mentor workflows. Publish the README architecture, setup instructions, tests, limitations, screenshots and a 60–90 second demonstration.

## Work after the MVP

- Mentor notes and notifications.
- GitHub issue integration.
- A searchable troubleshooting knowledge base.
- AI-assisted troubleshooting.

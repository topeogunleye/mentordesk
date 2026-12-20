# MentorDesk product brief

## Problem and audience

Coding bootcamp learners need timely technical support, and mentors need enough information to reproduce issues without repeatedly asking for missing context. MentorDesk provides a shared ticket lifecycle and investigation history for these interactions.

The initial release targets small developer education programs. Its demo uses fictional React, JavaScript and Git issues.

## Core experience

1. A learner signs in using a seeded demo account and submits a bug report with a title, context, expected behavior, actual behavior and reproduction steps.
2. A mentor views the queue, filters unclaimed requests and claims a ticket.
3. The mentor investigates the issue and records the resolution. The learner can see the assigned mentor and the ticket history.
4. If the problem persists, the learner or assigned mentor can reopen the ticket with a reason. Reopening returns the ticket to the open queue and clears its current assignment while retaining its history.

## Personas and access

| Learner | Mentor |
| --- | --- |
| Create support requests | View the mentor queue |
| View own requests and their timeline | Claim unassigned open requests |
| Filter own requests | Investigate and resolve assigned requests |
| Reopen own resolved requests with a reason | Reopen previously assigned resolved requests |

Authorization is enforced by the backend for every action. A learner cannot see another learner's tickets. A mentor cannot resolve another mentor's assigned ticket.

## MVP pages

- **Demo sign-in** — two role-specific, seeded demo accounts.
- **Learner dashboard** — own requests, statuses, priorities and create-request action.
- **Mentor queue** — open and assigned requests, search and filters, and summary counts.
- **New request** — structured debugging context and validation.
- **Ticket detail** — request content, current owner, status, resolution and chronological event history.

## Architecture proposal

```mermaid
flowchart TD
    L[Learner] --> FE[React and TypeScript web app]
    M[Mentor] --> FE
    FE --> API[Rails REST API]
    API --> DB[(PostgreSQL)]
    API --> AUTH[Authorization and ticket workflow]
    AUTH --> DB
    CI[GitHub Actions] --> TEST[Automated tests]
    TEST --> DEPLOY[Demo deployment]
```

The implementation will use one Rails application, one relational database and a React frontend. The deployment should serve the application and API through one origin when practical, simplifying browser session security. The exact authentication configuration will be finalized during the application foundation task.

### Initial data model

| Entity | Key fields |
| --- | --- |
| User | name, email, password digest, role |
| Ticket | learner ID, optional mentor ID, title, description, expected behavior, actual behavior, reproduction steps, category, priority, status, resolution, timestamps, lock version |
| TicketEvent | ticket ID, actor ID, event type, details, timestamp |

### Lifecycle rules

- Creating a ticket establishes the `open` status and no assigned mentor.
- Claiming requires an open, unassigned ticket and atomically sets its mentor and `in_progress` status. Concurrent claims must permit only one winner.
- Resolving requires the assigned mentor, `in_progress` status and a non-empty resolution. The status becomes `resolved`.
- Reopening requires a resolved ticket, an authorized actor and a reason. It returns the ticket to `open` and clears the assignment.
- Claim, resolve and reopen transitions update the ticket and append an event in the same database transaction.

### Basic analytics

- Total open, in-progress and resolved requests.
- Unclaimed requests older than 24 hours, representing the initial response target.
- Counts by priority and category.

## Release scope

The demonstration must support the full lifecycle end to end, enforce role boundaries, provide seeded fictional data, pass relevant tests and have clear setup instructions and a working public demo.

Potential later extensions include mentor notes, notifications, GitHub integration, richer response-time analytics, knowledge base search and AI troubleshooting assistance.

## Demo seed examples

### First demo ticket: React counter only increments once

- **Category:** React
- **Priority:** Normal
- **Context:** In a fictional practice app, a learner creates an `Increment twice` button. Its click handler calls `setCount(count + 1)` twice.
- **Steps to reproduce:** Start the counter at zero and click `Increment twice` once.
- **Expected behavior:** The displayed count increases by two.
- **Actual behavior:** The displayed count increases by one.
- **Example resolution:** Use the functional state updater in both calls, `setCount(previousCount => previousCount + 1)`, so each update uses the previous queued value.

### Additional examples

- A JavaScript API request fails when a response has an unexpected shape.
- A Git merge conflict occurs while integrating a teammate's changes.

Use only fictional names and reproduction details.

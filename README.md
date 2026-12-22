# MentorDesk

MentorDesk is a developer support platform for coding bootcamps and mentors. It helps learners submit reproducible programming issues, track progress and see how their problems are resolved.

## Why MentorDesk?

Technical support requests often arrive through chat, email and issue trackers. Important debugging context can get lost, and learners may struggle to tell whether someone is investigating their problem.

MentorDesk brings the request, ownership, investigation and resolution history into one place.

## Planned MVP

- Learner and mentor demo accounts with role-based access.
- Structured support requests with expected behavior, actual behavior and reproduction steps.
- A mentor queue with ticket claiming, priorities, search and filtering.
- An open, in-progress and resolved ticket lifecycle, with reopening.
- An auditable timeline and basic support analytics.

## Technology stack

- React, TypeScript, Vite and Tailwind CSS
- Ruby on Rails API and PostgreSQL
- RSpec and Vitest
- GitHub Actions

## Local development

Use the pinned Ruby and Node.js versions in `mise.toml`. See the [development environment setup](docs/development-setup.md) for installation and PostgreSQL role setup.

Start PostgreSQL, then run the backend in one terminal:

```bash
cd backend
~/.local/bin/mise exec -- bundle install
~/.local/bin/mise exec -- bin/rails db:prepare
~/.local/bin/mise exec -- bin/rails server -b 127.0.0.1 -p 3000
```

Run the frontend in a second terminal:

```bash
cd frontend
~/.local/bin/mise exec -- npm ci
~/.local/bin/mise exec -- npm run dev -- --port 5173 --strictPort
```

Open [http://localhost:5173](http://localhost:5173). The sign-in screen includes learner and mentor demo options and checks both services through Vite's development proxy. The Rails API responds at `GET /api/health`, returning HTTP 200 when PostgreSQL is available and HTTP 503 when it cannot connect. `MENTORDESK_API_URL` optionally overrides the proxy target. The default is `http://127.0.0.1:3000`.

The database configuration defaults to local PostgreSQL socket authentication using the operating system username. Set `DATABASE_URL` when a different connection is required. Rails uses separate development and test databases. Production should use its own database URL and secret key.

### Synthetic demo data

`bin/rails db:prepare` seeds a fresh development database with two demonstration accounts, three fictional tickets and their creation events. Run `~/.local/bin/mise exec -- bin/rails db:seed` to seed again without duplicating these records.

The seeded accounts are `learner@example.test` and `mentor@example.test`, using the local demonstration password `mentordesk-demo`. Set `DEMO_PASSWORD` before the first seed if needed. The seed script applies to development and test environments. Click a demo role to fill the default credentials or enter your credentials manually. When using a custom DEMO_PASSWORD, enter it manually. Production quick-fill is disabled by default.

## Authentication and authorization

1. React requests GET /api/session to obtain the current user and a CSRF token.
2. POST /api/session verifies the password and rotates the session. Rails sends an encrypted HttpOnly, SameSite=Lax cookie; its authentication token is represented by a SHA-256 digest in PostgreSQL with an eight-hour expiration.
3. GET /api/learner/dashboard returns the authenticated learner's own tickets. GET /api/mentor/dashboard returns open tickets and that mentor's assignments.
4. DELETE /api/session revokes the database session and resets the cookie. State-changing requests require the session CSRF token and pass Rails' origin verification.

Unauthenticated dashboard requests receive 401 and cross-role requests receive 403. Sign-in is limited to ten attempts per three minutes using Rails' cache. For a multi-instance deployment, use a shared cache and serve the frontend and /api under one HTTPS origin. Device management, account registration, password recovery and automated expired-session cleanup are outside the demo scope.

## Ticket workflow

Sign in as a learner, select **New request**, and enter the problem, reproduction steps, expected and actual behavior, category and priority. A new ticket is open and unassigned. Sign out, sign in as a mentor and open the request from the queue. Claim it to move it to in progress, then enter a resolution explanation to resolve it. The learner can see the assigned mentor and resolution when they return to their dashboard.

| Method | Endpoint | Access |
|---|---|---|
| POST | /api/tickets | Learner |
| GET | /api/tickets/:id | Owner, open queue mentor or assigned mentor |
| POST | /api/tickets/:id/claim | Mentor, while open and unassigned |
| POST | /api/tickets/:id/resolve | Assigned mentor, while in progress |
| POST | /api/tickets/:id/reopen | Original learner or assigned mentor, while resolved |

Mutations require the session CSRF token. Claims, resolutions and reopening acquire a PostgreSQL row lock before checking the current state and writing the ticket and lifecycle event in the same transaction. Competing claims and invalid state transitions return HTTP 409. Invalid required fields return HTTP 422.

A resolved ticket can be reopened with a reason by its learner or assigned mentor. It returns to the open queue with no current assignment or resolution. The ticket detail response includes the chronological events with actor, timestamp, transition and explanation. The activity history remains visible after reopening, including previous resolutions. The detail endpoint takes a shared row lock for a consistent ticket and history snapshot; transition responses are assembled within the write transaction.

The concurrency spec opens two distinct PostgreSQL connections, holds the winning claim transaction open, and uses PostgreSQL's pg_blocking_pids diagnostic to confirm the second claim is waiting. After release, the second claim fails with a conflict, the first assignment persists and only one claim event exists.

## Tests and checks

Backend, from `backend/`:

```bash
~/.local/bin/mise exec -- bundle exec rspec
~/.local/bin/mise exec -- bundle exec rubocop
```

Frontend, from `frontend/`:

```bash
~/.local/bin/mise exec -- npm run lint
~/.local/bin/mise exec -- npm test
~/.local/bin/mise exec -- npm run build
```

A GitHub Actions workflow runs these checks on pull requests and pushes to main.

## Project documentation

- [Product brief and architecture](docs/product-brief.md)
- [MVP backlog and acceptance criteria](docs/sprint-backlog.md)
- [Local development environment setup](docs/development-setup.md)

## Status

Day 5 — Ticket reopening, actor-labelled activity history, transactional event rollback and verified concurrent claim protection. The next milestone is dashboard search, filters and support analytics.

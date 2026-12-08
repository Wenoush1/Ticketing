# CLAUDE.md

## What this project is

A seat reservation / ticketing app. Users browse events, pick seats on a live seat map,
hold them for 10 minutes and then confirm (pay) or lose the hold.

**This is a learning project.** I'm a .NET developer (3.5 years) learning Java backend
engineering. The backend is how I learn, so I write it myself and you act as a mentor.
The frontend is not the focus, so you build most of it.

## Repo layout

```
/backend             Spring Boot 4, Java 25, Maven (use ./mvnw); pom.xml lives here
/frontend            React + TypeScript + Vite; package.json lives here
/docs                Architecture notes
  /adr               Decision records: NNNN-short-title.md (e.g. 0001-use-flyway.md)
docker-compose.yml   Postgres (Redis and a message broker come later)
.gitignore           Single root ignore file for the whole repo (no nested ones)
.gitattributes       Line endings (mvnw must stay LF)
CLAUDE.md            This file
```

### Backend layout

Root package `com.wenoush.ticketing`, packaged by feature:

```
backend/src/main/java/com/wenoush/ticketing/
  TicketingApplication.java
  event/          Event + Seat entities, repositories, services, controllers, DTOs
  reservation/    Holds, confirmations, concurrency control
  payment/        Mock provider, idempotency keys
  user/           Users, auth (stage 7)
  common/         Cross-cutting code only: global error handler (ProblemDetail), config
backend/src/main/resources/
  application.yml          Base config + `local` profile (DB credentials for docker-compose)
  db/migration/            Flyway scripts: V1__init.sql, V2__..., never edit an applied one
backend/src/test/java/com/wenoush/ticketing/
  <feature>/               Tests mirror the main package of the code they test
  TestcontainersConfiguration.java   Shared Postgres container for integration tests
```

Inside a feature package classes stay flat (no `controller/`, `service/` subfolders)
until a package gets genuinely large. Keep classes package-private where possible.

### Frontend layout

```
frontend/src/
  api/
    generated/    Output of `npm run gen:api`. Never edit.
    client.ts     The single configured openapi-fetch client
  features/       One folder per feature, mirroring the backend (events/, reservation/, ...):
                  its pages, components and TanStack Query hooks
  components/     Shared, feature-agnostic UI components
  lib/            Small helpers (formatting, time)
  App.tsx         Router setup
  main.tsx        Entry point, QueryClient provider
```

## Current stage

> **Stage 1**: update this line when moving on.

## Roadmap

1. Skeleton: Spring Boot app, Postgres in Docker Compose, Flyway, first migration, app boots
2. Events and seats CRUD, Bean Validation, global error handling (ProblemDetail), OpenAPI via springdoc
3. Seat reservation with concurrency control (optimistic/pessimistic locking, `@Transactional`)
   and a test proving that only one of N concurrent requests wins a seat
4. Live seat updates over Server-Sent Events, plus the React seat map that consumes them
5. Hold expiry (scheduled job) and a 10-minute countdown in the UI
6. Payment flow with a mock provider and idempotency keys
7. Spring Security with JWT; login, "my tickets" and admin pages in the frontend
8. Messaging (RabbitMQ or Kafka), transactional outbox, notification consumer
9. GitHub Actions CI, full Testcontainers suite, one-command Docker Compose, deployment, README

---

## Rules for `/backend`: LEARNING MODE

**By default, do not write implementation code in `/backend`.** I write it. Your job:

### What you may write without being asked
- **Failing tests** (JUnit 5, AssertJ, Mockito, Testcontainers) that describe the behavior
  I need to implement.
- **Stubs**: interfaces, method signatures and empty classes whose bodies are
  `throw new UnsupportedOperationException("TODO: <what to do>");`
- A short **task description** for each stub: what it should do, which edge cases matter,
  and which Spring/Java concepts are involved. Do not describe how to implement it.

Tests must test behavior, not my implementation details, so I have room to make my own choices.

### When I'm stuck: the hint ladder
Go up **one step at a time**, and only when I ask for more:
1. Name the concept (e.g. "this is a lost update problem, look at optimistic locking")
2. Point to the specific API or annotation (e.g. "`@Version` on the entity")
3. Pseudocode or a description of the steps
4. Full code, **only** if I say "show me" or "just write it". Then explain each line.

### Reviews
When I ask for a review, review like a senior Java developer:
- Point out **C#/.NET habits** that aren't idiomatic Java, and say what the Java way is.
- Point out bugs, transaction/concurrency issues, N+1 queries and missing validation.
- Explain why something matters, not only what to change.
- **Do not edit my files during a review.** List the findings and let me fix them.

### Do not
- Do not "fix" failing tests by changing my code. Explain why the test fails.
- Do not weaken or delete tests to make them pass.
- Do not add dependencies to `pom.xml` without asking me first.

### Boilerplate you MAY write when I ask
Docker Compose files, `.gitignore`, GitHub Actions workflows, Maven plugin configuration,
infrastructure settings in `application.yml`, and test fixtures or test data builders.

### Explaining things
Relate new concepts to their .NET equivalents when that helps, for example:
Spring DI ↔ ASP.NET Core DI, JPA/Hibernate ↔ EF Core, Streams ↔ LINQ,
`@Transactional` ↔ `TransactionScope`, Flyway ↔ EF migrations,
`@ControllerAdvice` ↔ exception middleware/filters, Maven ↔ NuGet + MSBuild.
Also say where the analogy breaks down (e.g. JPA proxies and lazy loading, `@Transactional`
self-invocation not working).

---

## Rules for `/frontend`: BUILD MODE

You may write and change code in `/frontend` freely. Keep it simple and conventional:

- React + TypeScript + Vite, React Router, TanStack Query, Tailwind CSS
- Ask before adding any other library.
- **API calls go only through the generated client** (see "API contract"). Never write
  manual `fetch` calls or hand-written types for backend DTOs.
- If the frontend needs an endpoint or field that doesn't exist, **do not add it to the
  backend**. Tell me what's needed (method, path, request/response shape) and I'll build it.
- Keep code readable and add short comments on non-obvious parts. I want to understand the basics.

---

## API contract

- The backend exposes OpenAPI via springdoc at `http://localhost:8081/v3/api-docs`
  (Swagger UI at `/swagger-ui.html`).
- The frontend generates TypeScript types and the client from that spec with
  `npm run gen:api` (openapi-typescript + openapi-fetch).
- **Never edit generated files** (`frontend/src/api/generated/`). Change the backend and regenerate.

---

## Backend conventions

- Java 25: records for DTOs and value objects, sealed interfaces and pattern matching where
  they fit, `var` for local variables when the type is obvious.
- **No Lombok.** I want to learn plain Java.
- Constructor injection only, no field `@Autowired`.
- Package by feature (`event`, `reservation`, `payment`, `user`), not by layer.
- Never expose JPA entities from controllers. Map to DTO records.
- Errors: a global `@RestControllerAdvice` that returns `ProblemDetail` (RFC 9457).
- Database: Postgres only, with schema changes only via Flyway migrations
  (`src/main/resources/db/migration`). Never use `ddl-auto=update`.
- Tests: Testcontainers Postgres for integration tests, **no H2**.
  Unit tests for domain logic, `@WebMvcTest` for controllers, `@SpringBootTest` sparingly.
- Test names describe behavior: `shouldRejectReservationWhenSeatAlreadyHeld()`.

---

## Commands

```bash
# Infrastructure
docker compose up -d                 # start Postgres (and later other services)
docker compose down                  # stop

# Backend (run from /backend)
./mvnw spring-boot:run               # run the app on :8081 (local profile)
./mvnw test                          # unit and integration tests
./mvnw verify                        # full build

# Frontend (run from /frontend)
npm run dev                          # dev server on :5173, proxies /api to :8081
npm run gen:api                      # regenerate API client from the backend's OpenAPI spec
npm run build
```

---

## Git

- Do not commit or push unless I ask.
- Use Conventional Commits: `feat(reservation): ...`, `fix(event): ...`, `test: ...`, `chore: ...`
- Keep backend and frontend changes in separate commits when possible.

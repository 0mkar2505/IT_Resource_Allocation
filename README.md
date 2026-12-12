# IT Resource Allocation (Transparency)

An Oracle SQL and PL/SQL project that manages employee requests for IT equipment, software, and services in a pharmaceutical organization. It records who reviewed each request, how IT scored it, why it was approved, rejected, or escalated, and how much of the annual budget was committed.

## How it works

1. **Submit.** An employee submits a request with its cost, urgency, and justification. The system identifies the employee's department and routes the request to its head (HOD). A request from the HOD goes directly to IT evaluation.
2. **Review.** The HOD approves or rejects the request and records the reason. An approval sends it to IT for evaluation. A rejection closes it.
3. **Evaluate.** An authorized IT administrator rates each criterion from 1 to 5. Each rating earns its proportion of the criterion's weight. Scores of 70 or more are classified as good.

   | Criterion | Weight |
   |---|---:|
   | Business value | 25 |
   | Urgency | 20 |
   | Productivity improvement | 20 |
   | Compliance and risk | 20 |
   | Cost effectiveness | 15 |

4. **Finalize.** A good score with sufficient funds is approved and creates a budget commitment. A good score with insufficient funds is escalated for VP consideration. A poor score is escalated for a senior employee and rejected for other employees. IT can also save the score and finalize the request later. The VP decision after escalation is outside the project scope.

The Vice President determines the annual budget and IT records it. Available funds equal the annual allocation minus earmarked funds and recorded commitments. The sample 2026 budget allocates INR 9,000,000 and earmarks INR 3,000,000, leaving INR 6,000,000 initially available.

The main procedures are `submit_request`, `review_request`, and `evaluate_request`. The `resource_request_pkg` package groups these operations and provides functions to retrieve available funds and evaluation scores. A status trigger checks request transitions. Reporting objects expose pending requests, scores, decisions, and commitments.

## Concurrent approvals

Before finalizing a request, `evaluate_request` locks its annual budget row with `SELECT ... FOR UPDATE`. It calculates the available balance after acquiring the lock. If two sessions finalize requests against the same budget, the second waits. Under Oracle's default READ COMMITTED isolation level, the second session accounts for the first session's commitment once it commits. A rollback releases the lock and discards the pending commitment. Requests against different budget rows can be finalized independently.

The status update, budget commitment, and decision history are written in the same transaction. The caller decides when to commit or roll back.

## Run in SQL*Plus

Use Oracle Database and SQL*Plus. Open SQL*Plus from the repository root and connect to a fresh application schema with permission to create tables, sequences, procedures, triggers, views, and synonyms, plus tablespace quota.

```powershell
sqlplus /nolog
```

At the SQL*Plus prompt, replace the placeholders with your schema and database service. Enter your password when prompted.

```sql
CONNECT your_schema@//your_host:1521/your_pdb_service
@run_all.sql
```

| Root script | When to use it |
|---|---|
| `install.sql` | Creates the database objects and loads the seed data. Use it for a fresh schema with no sample requests. |
| `demo.sql` | Processes and commits four sample requests, then displays reports. It requires an installed schema with an empty request table. |
| `run_all.sql` | Runs installation and the demo in sequence and writes the SQL*Plus output to `logs/run_all.log`. |

For a staged walkthrough, run `@install.sql` and then `@demo.sql`. To view the reports again, run `@demo/11_report_queries.sql`.

## Sample walkthrough

| Request | Score | Status after the demo |
|---|---:|---|
| Five computers | 85 | APPROVED |
| Security Software | 93 | EVALUATED |
| Office Laptops | 80 | EVALUATED |
| Network Switches | 72 | EVALUATED |

The computers commit INR 250,000, leaving INR 5,750,000 available. The other three requests stay in the priority queue in descending score order.

## Project files

- `database/` contains the schema, seed data, workflow procedures, evaluation engine, status trigger, and reporting objects.
- `demo/` contains the sample workflow and read-only reporting queries.
- `logs/` holds SQL*Plus output from `run_all.sql`.

# IT Resource Allocation (Transparency)

An Oracle SQL and PL/SQL project that manages employee requests for IT equipment, software, and services in a pharmaceutical organization. It records who reviewed each request, how IT scored it, why it was approved, rejected, or escalated, and how much of the annual budget was committed.

## System context

The Level 0 data flow diagram (DFD) shows what each participant exchanges with the system. Employees submit requests and justifications and receive decisions with explanations. Department heads receive requests for review and return their decisions with remarks. IT supplies budget and evaluation inputs and receives reports. The Vice President receives escalated requests with their scores and justifications.

![Level 0 data flow diagram showing exchanges between employees, department heads, IT, and the Vice President](docs/diagrams/dfd-level-0.png)

## How it works

The Level 1 swimlane traces a request from submission through review, scoring, budget verification, and decision recording. It shows when the workflow uses employee records, request records, evaluation rules, and the decision log. In the Oracle workflow below, an authorized IT administrator performs the evaluation described in step 3.

![Level 1 swimlane diagram showing request submission, review, evaluation, budget verification, and decision recording](docs/diagrams/dfd-level-1-swimlane.png)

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

The Vice President determines the annual budget and IT records it. The sample 2026 budget allocates INR 9,000,000 and earmarks INR 3,000,000, leaving INR 6,000,000 initially available.

The main procedures are `submit_request`, `review_request`, and `evaluate_request`. The `resource_request_pkg` package groups these operations and provides functions to retrieve available funds and evaluation scores. A status trigger checks request transitions. Reporting objects expose pending requests, scores, decisions, and commitments.

## How the data is stored

The entity relationship diagram connects employees and departments to their resource requests. A request can have one HOD review and one evaluation. The evaluation stores a separate result for each criterion. Approved requests create budget transactions, escalated requests create escalation records, and the decision log records how a request moved through the workflow.

![Entity relationship diagram linking requests to employees, departments, reviews, evaluations, budget transactions, and decisions](docs/diagrams/entity-relationship-diagram.png)

The diagram shows the conceptual model. In Oracle, the available budget is calculated from the annual allocation, earmarked funds, and recorded commitments. The implementation also includes a resource category lookup. For exact columns, data types, and constraints, see the [Oracle schema script](database/01_schema.sql).

## Concurrent approvals

Before finalizing a request, `evaluate_request` locks its annual budget row with `SELECT ... FOR UPDATE`. It calculates the available balance after acquiring the lock. If two sessions finalize requests against the same budget, the second waits. Under Oracle's default READ COMMITTED isolation level, the second session accounts for the first session's commitment once it commits. A rollback releases the lock and discards the pending commitment. Requests against different budget rows can be finalized independently.

The status update, budget commitment, and decision history are written in the same transaction. The caller decides when to commit or roll back.

## Run in SQL*Plus

Open SQL*Plus from the project folder containing `setup.sql` and the `database/` folder. Connect to your dedicated project schema and use an empty schema for a fresh setup. At the `SQL>` prompt, check your login and folder and set up the output for the walkthrough.

```sql
SHOW USER
HOST CD
SET SERVEROUTPUT ON SIZE UNLIMITED
SET AUTOCOMMIT OFF
SET LINESIZE 180
SET PAGESIZE 50
```

### 1. Build the database

To run the six database modules together, enter:

```sql
@setup.sql
```

For a step-by-step presentation, run the same modules one at a time in this order:

```sql
@database/01_schema.sql
@database/02_scoring.sql
@database/03_requests.sql
@database/04_evaluation.sql
@database/05_controls.sql
@database/06_reporting.sql
```

### 2. Verify the database

After setup, run:

```sql
@verify.sql
```

It checks the 36 project objects, compilation errors, the status trigger, sequence settings, and sample data. It also reconciles the available budget and checks any stored evaluation scores. You can run it again after the demo.

### 3. Run the three-request walkthrough

On a fresh setup, run this once to create and save the three sample requests.

```sql
@demo.sql
```

To view the saved requests, decision history, and budget breakdown, run:

```sql
@report.sql
```

## Clean up a previous or partial install

If you dropped only the tables or an earlier install stopped halfway, old sequences and other objects can still block a fresh setup. Connect directly to the schema and pluggable database where those objects were created, then run:

```sql
@cleanup.sql
```

Review the object list and enter `1` to remove them. Press Enter to cancel. The script drops the project's named tables, sequences, and other database objects that exist and skips Oracle-maintained objects. It can clean a previous project install in `SYSTEM` and is disabled in `SYS`. Cleanup deletes the project data. Oracle commits DDL automatically, so a rollback cannot undo a completed drop.

After cleaning up, connect to a dedicated project schema and run the database files in the order above. Module 01 creates new sequences with their original starting values.

## Sample walkthrough

| Request | Score | Status | Reason |
|---|---:|---|---|
| Five computers | 85 | APPROVED | Good score and sufficient funds. |
| Enterprise Data Centre | 100 | ESCALATED | The request exceeds available funds, so it is referred to the VP. |
| Premium Monitor | 69 | REJECTED | A non-senior requester scored below 70. |

Only the computers commit funds. The INR 250,000 commitment leaves INR 5,750,000 of the sample budget available.

## SQL files

| File | What it does |
|---|---|
| [setup.sql](setup.sql) | Runs modules 01 through 06 in order. |
| [verify.sql](verify.sql) | Checks the installed objects, sample data, budget, and stored scores. |
| [cleanup.sql](cleanup.sql) | Previews and removes the project objects after confirmation. |
| [01_schema.sql](database/01_schema.sql) | Creates the tables and sequences, then loads the sample data. |
| [02_scoring.sql](database/02_scoring.sql) | Adds the weighted scoring and available-budget functions. |
| [03_requests.sql](database/03_requests.sql) | Adds request submission and department-head review. |
| [04_evaluation.sql](database/04_evaluation.sql) | Adds IT evaluation, final decisions, and budget commitments. |
| [05_controls.sql](database/05_controls.sql) | Adds the status transition trigger and the request package. |
| [06_reporting.sql](database/06_reporting.sql) | Creates the reporting view, synonym, employee index, and priority cursor. |
| [demo.sql](demo.sql) | Runs and saves one approved, one escalated, and one rejected request. |
| [report.sql](report.sql) | Shows requests, decision history, scores, and budget totals. |

Use `logs/` for output saved manually with SQL*Plus `SPOOL`.

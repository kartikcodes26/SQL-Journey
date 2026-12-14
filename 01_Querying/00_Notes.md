# SQLite Querying: Complete Notes

## Contents
1. Setup and sample data
2. SELECT basics
3. Filtering with WHERE
4. Sorting and limiting
5. Expressions, CASE and NULL
6. Built-in functions
7. Aggregation and grouping
8. Joins
9. Subqueries
10. Set operations
11. Common table expressions (CTEs)
12. Window functions
13. Date and time
14. JSON
15. Full-text search
16. Changing data
17. Views, indexes and performance
18. CLI commands
19. Common pitfalls

---

## 1. Setup and sample data

Start the shell with `sqlite3 company.db`, then run:

```sql
CREATE TABLE departments (
    id       INTEGER PRIMARY KEY,
    name     TEXT NOT NULL UNIQUE,
    location TEXT
);

CREATE TABLE employees (
    id         INTEGER PRIMARY KEY,
    name       TEXT NOT NULL,
    email      TEXT UNIQUE,
    salary     REAL NOT NULL,
    hired_on   TEXT NOT NULL,          -- ISO format: YYYY-MM-DD
    dept_id    INTEGER REFERENCES departments(id),
    manager_id INTEGER REFERENCES employees(id)
);

INSERT INTO departments VALUES
    (1, 'Engineering', 'Mumbai'),
    (2, 'Sales', 'Delhi'),
    (3, 'HR', 'Pune'),
    (4, 'Research', NULL);

INSERT INTO employees VALUES
    (1, 'Asha',  'asha@co.in',  180000, '2019-03-12', 1, NULL),
    (2, 'Ravi',  'ravi@co.in',  120000, '2021-07-01', 1, 1),
    (3, 'Meera', 'meera@co.in', 120000, '2022-01-15', 1, 1),
    (4, 'John',  'john@co.in',   90000, '2020-11-23', 2, 1),
    (5, 'Fatima', NULL,          95000, '2023-05-09', 2, 4),
    (6, 'Kiran', 'kiran@co.in',  70000, '2024-02-19', NULL, 1);
```

SQLite enforces foreign keys only after `PRAGMA foreign_keys = ON;` (set it on each connection).

---

## 2. SELECT basics

### Full syntax order

```text
WITH ...
SELECT [DISTINCT] columns
FROM table
JOIN other ON condition
WHERE row_condition
GROUP BY columns
HAVING group_condition
WINDOW name AS (...)
ORDER BY columns
LIMIT n OFFSET m;
```

### Logical evaluation order

`FROM/JOIN → WHERE → GROUP BY → HAVING → window functions → SELECT → DISTINCT → ORDER BY → LIMIT`

This is why window functions cannot be used in `WHERE`.

### Examples

```sql
SELECT * FROM employees;                          -- all columns
SELECT name, salary FROM employees;               -- chosen columns
SELECT name AS employee, salary / 12 AS monthly
FROM employees;                                   -- aliases and expressions
SELECT DISTINCT dept_id FROM employees;           -- unique values
SELECT 2 + 3, 'hello';                            -- no table needed
```

- Use single quotes for text: `'Asha'`.
- Use double quotes for identifiers: `"order"`.

---

## 3. Filtering with WHERE

| Operator | Meaning |
|---|---|
| `=` `==` | equal |
| `!=` `<>` | not equal |
| `<` `>` `<=` `>=` | comparison |
| `AND` `OR` `NOT` | logic (`NOT`, then `AND`, then `OR`) |
| `BETWEEN a AND b` | inclusive range |
| `IN (...)` | matches any in a list |
| `LIKE` | pattern, case-insensitive for ASCII |
| `GLOB` | Unix-style pattern, case-sensitive |
| `IS NULL` / `IS NOT NULL` | NULL checks |

```sql
SELECT * FROM employees WHERE salary > 100000;
SELECT * FROM employees WHERE dept_id = 1 AND salary >= 120000;
SELECT * FROM employees WHERE (dept_id = 1 OR dept_id = 2) AND salary < 100000;
SELECT * FROM employees WHERE salary BETWEEN 90000 AND 120000;
SELECT * FROM employees WHERE dept_id IN (1, 3);
SELECT * FROM employees WHERE name LIKE 'a%';     -- starts with a or A
SELECT * FROM employees WHERE name LIKE '_avi';   -- _ is exactly one character
SELECT * FROM employees WHERE name GLOB 'A*';     -- starts with capital A
SELECT * FROM employees WHERE email IS NULL;
SELECT * FROM employees WHERE name LIKE '%\_%' ESCAPE '\';  -- literal underscore
```

---

## 4. Sorting and limiting

```sql
SELECT * FROM employees ORDER BY salary DESC;
SELECT * FROM employees ORDER BY dept_id ASC, salary DESC;
SELECT * FROM employees ORDER BY dept_id NULLS LAST;       -- 3.30+
SELECT * FROM employees ORDER BY name COLLATE NOCASE;
SELECT * FROM employees ORDER BY salary DESC LIMIT 3;          -- top 3
SELECT * FROM employees ORDER BY id LIMIT 3 OFFSET 3;          -- page 2
SELECT * FROM employees ORDER BY random() LIMIT 1;             -- random row
```

- Without `ORDER BY`, row order is not guaranteed.
- By default, NULLs sort first in ascending order.
- For large tables, keyset pagination is faster than `OFFSET`:

```sql
SELECT * FROM employees WHERE id > 3 ORDER BY id LIMIT 3;
```

---

## 5. Expressions, CASE and NULL

### CASE

```sql
SELECT name,
       CASE
           WHEN salary >= 150000 THEN 'High'
           WHEN salary >= 100000 THEN 'Medium'
           ELSE 'Low'
       END AS band
FROM employees;

SELECT name, iif(salary > 100000, 'yes', 'no') AS above_1L FROM employees;
```

### NULL handling

NULL means "unknown". `NULL = NULL` gives NULL, not true.

```sql
SELECT coalesce(email, 'no email') FROM employees;   -- first non-NULL value
SELECT ifnull(dept_id, 0) FROM employees;            -- two-argument version
SELECT nullif(10, 10);                               -- NULL if both are equal
SELECT * FROM employees WHERE dept_id IS NOT 1;      -- includes NULL rows
```

### Concatenation and type casting

```sql
SELECT name || ' <' || coalesce(email, '-') || '>' FROM employees;
SELECT CAST('42' AS INTEGER), CAST(salary AS INTEGER) FROM employees;
SELECT 7 / 2, 7 / 2.0, 7 % 2;                        -- 3, 3.5, 1
SELECT typeof(1), typeof(1.5), typeof('a'), typeof(NULL);
```

---

## 6. Built-in functions

### String

| Function | Result |
|---|---|
| `length(s)` | number of characters |
| `lower(s)`, `upper(s)` | change case (ASCII by default) |
| `substr(s, start, len)` | part of a string (starts at 1) |
| `instr(s, sub)` | position of `sub`, or 0 |
| `replace(s, a, b)` | replace all `a` with `b` |
| `trim(s)`, `ltrim(s)`, `rtrim(s)` | remove surrounding spaces |
| `printf(fmt, ...)` | formatted text |

```sql
SELECT upper(name), length(name), substr(name, 1, 3) FROM employees;
SELECT substr(email, instr(email, '@') + 1) AS domain FROM employees;
SELECT printf('%s earns %.2f', name, salary) FROM employees;
```

### Numeric

```sql
SELECT abs(-5), round(3.14159, 2), max(3, 9, 1), min(3, 9, 1);
```

`max()` and `min()` are scalar with two or more arguments, and aggregate with one. Functions such as `sqrt`, `pow`, `ceil` and `floor` need SQLite 3.35+ built with math functions enabled.

---

## 7. Aggregation and grouping

| Function | Meaning |
|---|---|
| `count(*)` | number of rows |
| `count(col)` | number of non-NULL values |
| `count(DISTINCT col)` | number of unique values |
| `sum(col)` | total (NULL if there are no values) |
| `total(col)` | total as a float (0.0 if there are no values) |
| `avg(col)` | average |
| `min(col)`, `max(col)` | smallest, largest |
| `group_concat(col, sep)` | join values into one string |

```sql
SELECT count(*), count(email), avg(salary), max(salary) FROM employees;

SELECT dept_id, count(*) AS headcount, sum(salary) AS payroll
FROM employees
GROUP BY dept_id;

SELECT dept_id, avg(salary) AS avg_salary
FROM employees
WHERE hired_on >= '2020-01-01'     -- filters rows before grouping
GROUP BY dept_id
HAVING count(*) >= 2               -- filters groups after grouping
ORDER BY avg_salary DESC;

SELECT dept_id, group_concat(name, ', ') FROM employees GROUP BY dept_id;

-- Conditional aggregation
SELECT count(*) FILTER (WHERE salary > 100000) AS high,
       sum(CASE WHEN salary <= 100000 THEN 1 ELSE 0 END) AS rest
FROM employees;
```

---

## 8. Joins

| Join | Returns |
|---|---|
| `INNER JOIN` | only matching rows |
| `LEFT JOIN` | all left rows, plus matches |
| `RIGHT JOIN` | all right rows, plus matches (3.39+) |
| `FULL OUTER JOIN` | all rows from both sides (3.39+) |
| `CROSS JOIN` | every combination |
| Self join | a table joined to itself |

```sql
-- Inner
SELECT e.name, d.name AS department
FROM employees e
JOIN departments d ON d.id = e.dept_id;

-- Left: keeps employees without a department
SELECT e.name, d.name AS department
FROM employees e
LEFT JOIN departments d ON d.id = e.dept_id;

-- Anti-join: departments with no employees
SELECT d.name
FROM departments d
LEFT JOIN employees e ON e.dept_id = d.id
WHERE e.id IS NULL;

-- Right and full
SELECT e.name, d.name FROM employees e RIGHT JOIN departments d ON d.id = e.dept_id;
SELECT e.name, d.name FROM employees e FULL OUTER JOIN departments d ON d.id = e.dept_id;

-- Cross
SELECT e.name, d.name FROM employees e CROSS JOIN departments d;

-- Self join: employee and manager
SELECT e.name AS employee, m.name AS manager
FROM employees e
LEFT JOIN employees m ON m.id = e.manager_id;
```

`USING (col)` can replace `ON` when both tables have a column with the same name.

In a `LEFT JOIN`, a condition on the right table in `WHERE` removes unmatched rows. Put it in `ON` to keep them.

---

## 9. Subqueries

```sql
-- Scalar: returns one value
SELECT name, salary FROM employees
WHERE salary > (SELECT avg(salary) FROM employees);

-- List
SELECT name FROM employees
WHERE dept_id IN (SELECT id FROM departments WHERE location = 'Mumbai');

-- Derived table
SELECT d.name, s.payroll
FROM (SELECT dept_id, sum(salary) AS payroll
      FROM employees GROUP BY dept_id) AS s
JOIN departments d ON d.id = s.dept_id;

-- Correlated: runs with reference to each outer row
SELECT name, salary FROM employees e
WHERE salary = (SELECT max(salary) FROM employees WHERE dept_id = e.dept_id);

-- EXISTS / NOT EXISTS
SELECT name FROM departments d
WHERE NOT EXISTS (SELECT 1 FROM employees e WHERE e.dept_id = d.id);
```

`NOT IN` returns no rows if the list contains a NULL. Prefer `NOT EXISTS`.

---

## 10. Set operations

Both queries must return the same number of columns.

```sql
SELECT name FROM employees UNION     SELECT name FROM departments;  -- unique
SELECT name FROM employees UNION ALL SELECT name FROM departments;  -- keeps duplicates
SELECT id FROM departments INTERSECT SELECT dept_id FROM employees;
SELECT id FROM departments EXCEPT    SELECT dept_id FROM employees;
```

`ORDER BY` and `LIMIT` go at the end and apply to the combined result.

---

## 11. Common table expressions (CTEs)

A CTE is a named temporary result that lasts for one statement.

```sql
WITH dept_avg AS (
    SELECT dept_id, avg(salary) AS avg_salary
    FROM employees
    GROUP BY dept_id
)
SELECT e.name, e.salary, a.avg_salary
FROM employees e
JOIN dept_avg a ON a.dept_id = e.dept_id
WHERE e.salary > a.avg_salary;
```

### Recursive CTEs

```sql
-- Number series
WITH RECURSIVE nums(n) AS (
    SELECT 1
    UNION ALL
    SELECT n + 1 FROM nums WHERE n < 10
)
SELECT n FROM nums;

-- Organisation hierarchy
WITH RECURSIVE org(id, name, level, path) AS (
    SELECT id, name, 0, name FROM employees WHERE manager_id IS NULL
    UNION ALL
    SELECT e.id, e.name, o.level + 1, o.path || ' > ' || e.name
    FROM employees e
    JOIN org o ON e.manager_id = o.id
)
SELECT * FROM org ORDER BY path;
```

---

## 12. Window functions (3.25+)

Window functions calculate across related rows without collapsing them.

```text
function() OVER (PARTITION BY ... ORDER BY ... frame)
```

| Function | Purpose |
|---|---|
| `row_number()` | unique sequence |
| `rank()` | ties share a rank, with gaps |
| `dense_rank()` | ties share a rank, no gaps |
| `ntile(n)` | split into n buckets |
| `lag(col)`, `lead(col)` | previous or next row |
| `first_value`, `last_value`, `nth_value` | value from the frame |
| `sum`, `avg`, `count`... | running or grouped totals |

```sql
SELECT name, dept_id, salary,
       row_number() OVER w AS row_num,
       rank()       OVER w AS rnk,
       dense_rank() OVER w AS dense
FROM employees
WINDOW w AS (PARTITION BY dept_id ORDER BY salary DESC);

-- Running total
SELECT name, hired_on,
       sum(salary) OVER (ORDER BY hired_on
                         ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running
FROM employees;

-- Moving average over 3 rows
SELECT name,
       avg(salary) OVER (ORDER BY hired_on
                         ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS moving_avg
FROM employees;

-- Difference from previous hire
SELECT name, salary - lag(salary) OVER (ORDER BY hired_on) AS diff
FROM employees;

-- Top earner per department
SELECT * FROM (
    SELECT *, row_number() OVER (PARTITION BY dept_id ORDER BY salary DESC) AS rn
    FROM employees
) WHERE rn = 1;
```

---

## 13. Date and time

SQLite has no dedicated date type. Store dates as ISO text, Unix seconds or Julian day numbers.

```sql
SELECT date('now'), time('now'), datetime('now');          -- UTC
SELECT datetime('now', 'localtime');
SELECT date('now', '+7 days'), date('now', '-1 month');
SELECT date('now', 'start of month', '+1 month', '-1 day'); -- month end
SELECT strftime('%Y', hired_on) AS year, count(*) FROM employees GROUP BY year;
SELECT strftime('%d/%m/%Y', hired_on) FROM employees;
SELECT name, julianday('now') - julianday(hired_on) AS days_employed FROM employees;
SELECT strftime('%s', 'now');                              -- Unix time
SELECT datetime(1700000000, 'unixepoch');
```

Format codes: `%Y` year, `%m` month, `%d` day, `%H` hour, `%M` minute, `%S` second, `%w` weekday (0 = Sunday), `%j` day of year.

---

## 14. JSON

Built in by default from 3.38.

```sql
CREATE TABLE events (id INTEGER PRIMARY KEY, data TEXT);
INSERT INTO events (data) VALUES ('{"user":"asha","tags":["a","b"],"score":7}');

SELECT json_extract(data, '$.user') FROM events;
SELECT data ->> '$.score' FROM events;        -- SQL value (3.38+)
SELECT data -> '$.tags' FROM events;          -- JSON text (3.38+)
SELECT e.id, j.value FROM events e, json_each(e.data, '$.tags') j;
SELECT json_set(data, '$.score', 10) FROM events;
SELECT json_object('name', name, 'salary', salary) FROM employees;
SELECT json_group_array(name) FROM employees;
```

---

## 15. Full-text search (FTS5)

Available when SQLite is built with FTS5, which most distributions include.

```sql
CREATE VIRTUAL TABLE docs USING fts5(title, body);
INSERT INTO docs VALUES ('SQLite intro', 'A small fast database engine');

SELECT * FROM docs WHERE docs MATCH 'database';
SELECT * FROM docs WHERE docs MATCH 'fast AND engine';
SELECT * FROM docs WHERE docs MATCH 'data*';               -- prefix
SELECT highlight(docs, 1, '[', ']') FROM docs
WHERE docs MATCH 'fast' ORDER BY rank;
```

---

## 16. Changing data

```sql
INSERT INTO departments (name, location) VALUES ('Legal', 'Chennai');

UPDATE employees SET salary = salary * 1.10 WHERE dept_id = 1;

DELETE FROM departments WHERE name = 'Legal';

-- Upsert (3.24+)
INSERT INTO departments (id, name, location) VALUES (3, 'HR', 'Nagpur')
ON CONFLICT(id) DO UPDATE SET location = excluded.location;

-- Return affected rows (3.35+)
UPDATE employees SET salary = salary + 1000 WHERE id = 6 RETURNING *;

-- Transactions
BEGIN;
UPDATE employees SET salary = salary - 5000 WHERE id = 1;
ROLLBACK;   -- or COMMIT;
```

Run the matching `SELECT` before an `UPDATE` or `DELETE`. Without `WHERE`, every row is affected.

---

## 17. Views, indexes and performance

```sql
CREATE VIEW employee_details AS
SELECT e.id, e.name, e.salary, d.name AS department
FROM employees e LEFT JOIN departments d ON d.id = e.dept_id;

SELECT * FROM employee_details WHERE salary > 100000;

CREATE INDEX idx_emp_dept_salary ON employees(dept_id, salary);
CREATE INDEX idx_emp_lower_name  ON employees(lower(name));          -- expression
CREATE INDEX idx_emp_high ON employees(salary) WHERE salary > 100000; -- partial

EXPLAIN QUERY PLAN SELECT * FROM employees WHERE dept_id = 1;

ANALYZE;            -- gather statistics for the planner
```

### Performance tips

- In a query plan, `SEARCH ... USING INDEX` reads part of an index. `SCAN` visits every row.
- A composite index `(a, b)` helps filters on `a`, or on `a` and `b`, but usually not on `b` alone.
- Wrapping a column in a function prevents use of a plain index on it.
- A leading wildcard (`LIKE '%abc'`) cannot use a normal index.
- Select only the columns you need.
- Group many inserts inside one transaction.
- Indexes speed up reads but slow down writes.

### Parameterised queries

Never build SQL by joining user input into a string.

```python
import sqlite3

con = sqlite3.connect("company.db")
cur = con.execute("SELECT name FROM employees WHERE salary > ?", (100000,))
print(cur.fetchall())
con.close()
```

---

## 18. CLI commands

| Command | Action |
|---|---|
| `.open file.db` | open a database |
| `.tables` | list tables and views |
| `.schema employees` | show the CREATE statement |
| `.headers on` | show column names |
| `.mode box` | formatted table output |
| `.mode csv` | CSV output |
| `.import --csv --skip 1 data.csv employees` | import CSV into an existing table |
| `.output result.csv` | send output to a file |
| `.read script.sql` | run a SQL file |
| `.timer on` | show query time |
| `.quit` | exit |

Table information in SQL:

```sql
PRAGMA table_info(employees);
SELECT type, name FROM sqlite_schema;   -- use sqlite_master before 3.33
SELECT sqlite_version();
```

---

## 19. Common pitfalls

1. **Comparing with NULL:** use `IS NULL`, not `= NULL`.
2. **Integer division:** `5 / 2` is `2`. Use `5 / 2.0`.
3. **Flexible typing:** a `REAL` or `INTEGER` column can hold non-numeric text. Use `STRICT` tables (3.37+) to prevent this.
4. **Bare columns:** SQLite allows non-grouped columns in a grouped query, and their values may come from an arbitrary row.
5. **Double-quoted strings:** an unknown `"name"` may be silently treated as text. Use single quotes for text.
6. **Case sensitivity:** `=` is case-sensitive by default, while `LIKE` is not for ASCII.
7. **`last_value()` surprises:** the default frame ends at the current row and its ties. Specify `ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING`.
8. **Time zones:** `'now'` is UTC unless you add `'localtime'`.

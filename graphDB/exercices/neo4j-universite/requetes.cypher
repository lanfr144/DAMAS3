// 10.1 List the faculties (3 Rows)

MATCH (f:Faculty)
RETURN f;
// 10.2 Faculty codes + names, alphabetical by name (3 Rows)

MATCH (f:Faculty)
RETURN f.code AS code, f.name AS name
ORDER BY f.name ASC;
// 10.3 Heavy early-year courses: $\ge$ 6 credits AND level $\le$ 2 (14 Rows)

MATCH (c:Course)
WHERE c.credits >= 6 AND c.level <= 2
RETURN c;
// 10.4 One course by key: CS202 (1 Row)

MATCH (c:Course {code: 'CS202'})
RETURN c;
// 10.5 Students 11–15 alphabetically (5 Rows)

MATCH (s:Student)
RETURN s
ORDER BY s.lastName ASC, s.firstName ASC
SKIP 10
LIMIT 5;
// 10.6 How many students (60)

MATCH (s:Student)
RETURN count(s) AS totalStudents;

//10.7a What degree kinds we award (2 Rows)

MATCH (p:Program)
RETURN DISTINCT p.degree AS degreeKind;

//10.7b Three named courses (3 Rows)

MATCH (c:Course)
WHERE c.code IN ['CS101', 'CS102', 'CS201']
RETURN c;

//10.8 Attendances with no grade yet (2 Rows)

MATCH ()-[a:ATTENDS]->()
WHERE a.grade IS NULL
RETURN a;

//10.9 Courses with "Data" in the title (4 Rows)

MATCH (c:Course)
WHERE c.title CONTAINS 'Data'
RETURN c;

//10.10a What's actually in the store (8 Rows)Returns the counts per node label present across the database:
CALL db.labels() YIELD label
CALL apoc.run('MATCH (n:`' + label + '`) RETURN count(n) AS count', {}) YIELD value
RETURN label, value.count AS count;


Native 
 alternative (without APOC plugin):
 

MATCH (n)
RETURN labels(n)[0] AS label, count(n) AS count
ORDER BY count DESC;

MATCH (n)
UNWIND labels(n) AS label
RETURN label, count(n) AS count
ORDER BY label ASC;

//
10.10b Do all sections carry the same properties (1 Row)Checks if any section deviates from the standard set of keys (['capacity', 'mode', 'sectionCode', 'term']):
MATCH (s:Section)
RETURN count(DISTINCT keys(s)) = 1 AS allSectionsHaveSameProperties;